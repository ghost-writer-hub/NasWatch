import Foundation
import Combine

class BonjourDiscoveryService: NSObject, ObservableObject {
    @Published var discoveredDevices: [NASDevice] = []
    @Published var isSearching = false
    @Published var error: String?

    private var browser: NetServiceBrowser?
    private var services: [NetService] = []
    private var resolvingServices: Set<NetService> = []

    override init() {
        super.init()
    }

    func startDiscovery() {
        stopDiscovery()
        isSearching = true
        discoveredDevices = []
        error = nil

        browser = NetServiceBrowser()
        browser?.delegate = self
        browser?.searchForServices(ofType: "_smb._tcp.", inDomain: "local.")
    }

    func stopDiscovery() {
        browser?.stop()
        browser = nil
        services.removeAll()
        resolvingServices.removeAll()
        isSearching = false
    }

    /// Test connectivity to a specific host
    func testConnectivity(host: String, port: Int = 445, timeout: TimeInterval = 5) async -> Bool {
        await withCheckedContinuation { continuation in
            let queue = DispatchQueue(label: "connectivity-test")
            queue.async {
                // Try to connect to SMB port
                var hints = addrinfo()
                hints.ai_socktype = SOCK_STREAM
                hints.ai_family = AF_UNSPEC

                var infoPointer: UnsafeMutablePointer<addrinfo>?
                let status = getaddrinfo(host, String(port), &hints, &infoPointer)

                guard status == 0, let info = infoPointer else {
                    continuation.resume(returning: false)
                    return
                }

                defer { freeaddrinfo(info) }

                let socket = Darwin.socket(info.pointee.ai_family, info.pointee.ai_socktype, info.pointee.ai_protocol)
                guard socket >= 0 else {
                    continuation.resume(returning: false)
                    return
                }

                defer { close(socket) }

                // Set non-blocking
                var flags = fcntl(socket, F_GETFL, 0)
                fcntl(socket, F_SETFL, flags | O_NONBLOCK)

                let connectResult = connect(socket, info.pointee.ai_addr, info.pointee.ai_addrlen)

                if connectResult == 0 {
                    continuation.resume(returning: true)
                    return
                }

                if errno == EINPROGRESS {
                    var writeSet = fd_set()
                    __darwin_fd_zero(&writeSet)
                    withUnsafeMutablePointer(to: &writeSet) { ptr in
                        let rawPtr = UnsafeMutableRawPointer(ptr)
                        let fdSetPtr = rawPtr.assumingMemoryBound(to: Int32.self)
                        fdSetPtr[Int(socket) / 32] |= Int32(1 << (Int(socket) % 32))
                    }

                    var tv = timeval(tv_sec: Int(timeout), tv_usec: 0)
                    let selectResult = select(socket + 1, nil, &writeSet, nil, &tv)

                    if selectResult > 0 {
                        var optVal: Int32 = 0
                        var optLen = socklen_t(MemoryLayout<Int32>.size)
                        getsockopt(socket, SOL_SOCKET, SO_ERROR, &optVal, &optLen)
                        continuation.resume(returning: optVal == 0)
                        return
                    }
                }

                continuation.resume(returning: false)
            }
        }
    }
}

extension BonjourDiscoveryService: NetServiceBrowserDelegate {
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        services.append(service)
        service.delegate = self
        service.resolve(withTimeout: 10.0)
        resolvingServices.insert(service)
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        services.removeAll { $0 == service }
        DispatchQueue.main.async {
            self.discoveredDevices.removeAll { $0.serviceName == service.name }
        }
    }

    func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {
        DispatchQueue.main.async {
            self.isSearching = false
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {
        DispatchQueue.main.async {
            self.isSearching = false
            if let errorCode = errorDict[NetService.errorCode]?.intValue {
                self.error = "Discovery failed with error code: \(errorCode)"
            }
        }
    }
}

extension BonjourDiscoveryService: NetServiceDelegate {
    func netServiceDidResolveAddress(_ sender: NetService) {
        resolvingServices.remove(sender)

        guard let addresses = sender.addresses, !addresses.isEmpty else { return }

        // Extract hostname
        var hostname = sender.hostName ?? "\(sender.name).local"
        if hostname.hasSuffix(".") {
            hostname = String(hostname.dropLast())
        }

        // Extract IP address from sockaddr data
        var ipAddress: String?

        for addressData in addresses {
            addressData.withUnsafeBytes { pointer in
                guard pointer.count >= MemoryLayout<sockaddr>.size else { return }
                let sockaddr = pointer.baseAddress!.assumingMemoryBound(to: Darwin.sockaddr.self)

                if sockaddr.pointee.sa_family == UInt8(AF_INET) {
                    let sockaddrIn = pointer.baseAddress!.assumingMemoryBound(to: sockaddr_in.self)
                    var addr = sockaddrIn.pointee.sin_addr
                    var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                    if let cString = inet_ntop(AF_INET, &addr, &buffer, socklen_t(INET_ADDRSTRLEN)) {
                        ipAddress = String(cString: cString)
                    }
                }
            }
        }

        let device = NASDevice(
            serviceName: sender.name,
            hostname: hostname,
            ipAddress: ipAddress,
            port: sender.port > 0 ? sender.port : 445
        )

        DispatchQueue.main.async {
            // Avoid duplicates
            if !self.discoveredDevices.contains(where: { $0.hostname == device.hostname }) {
                self.discoveredDevices.append(device)
            }
        }

        // Check if all services resolved
        if resolvingServices.isEmpty {
            DispatchQueue.main.async {
                self.isSearching = false
            }
        }
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        resolvingServices.remove(sender)

        if resolvingServices.isEmpty {
            DispatchQueue.main.async {
                self.isSearching = false
            }
        }
    }
}
