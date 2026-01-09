import Foundation

struct InstallationConfig {
    var nasHost: String
    var shareName: String
    var mountPoint: String
    var username: String
    var domain: String?

    // Timing configuration (with defaults from original script)
    var checkInterval: Int = 60
    var connectTimeout: Int = 5
    var ioTimeout: Int = 10
    var maxRetryBackoff: Int = 300

    // Derived paths
    var scriptInstallPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/.local/bin/\(scriptFileName)"
    }

    var plistInstallPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/LaunchAgents/\(launchAgentLabel).plist"
    }

    var logDirectoryPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/Logs"
    }

    var launchAgentLabel: String {
        let safeName = shareName.lowercased().replacingOccurrences(of: " ", with: "-")
        return "com.user.\(safeName)-mount-keeper"
    }

    var scriptFileName: String {
        let safeName = shareName.lowercased().replacingOccurrences(of: " ", with: "-")
        return "\(safeName)-mount-keeper.sh"
    }

    var logFileName: String {
        let safeName = shareName.lowercased().replacingOccurrences(of: " ", with: "-")
        return "\(safeName)-mount-keeper"
    }

    init(nasHost: String = "", shareName: String = "", mountPoint: String = "", username: String = "", domain: String? = nil) {
        self.nasHost = nasHost
        self.shareName = shareName
        self.mountPoint = mountPoint
        self.username = username
        self.domain = domain
    }
}
