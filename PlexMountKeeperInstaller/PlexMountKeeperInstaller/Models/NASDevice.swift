import Foundation

struct NASDevice: Identifiable, Hashable {
    let id: UUID
    let serviceName: String
    let hostname: String
    let ipAddress: String?
    let port: Int

    var displayName: String {
        if serviceName != hostname && !serviceName.isEmpty {
            return "\(serviceName) (\(hostname))"
        }
        return hostname
    }

    var connectionString: String {
        hostname
    }

    init(id: UUID = UUID(), serviceName: String, hostname: String, ipAddress: String? = nil, port: Int = 445) {
        self.id = id
        self.serviceName = serviceName
        self.hostname = hostname
        self.ipAddress = ipAddress
        self.port = port
    }
}
