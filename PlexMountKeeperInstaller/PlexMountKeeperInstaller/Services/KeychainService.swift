import Foundation
import Security

class KeychainService {

    enum KeychainError: LocalizedError {
        case duplicateItem
        case itemNotFound
        case unexpectedStatus(OSStatus)
        case dataConversionError

        var errorDescription: String? {
            switch self {
            case .duplicateItem:
                return "Credential already exists in Keychain"
            case .itemNotFound:
                return "Credential not found in Keychain"
            case .unexpectedStatus(let status):
                if let message = SecCopyErrorMessageString(status, nil) {
                    return "Keychain error: \(message)"
                }
                return "Keychain error: Unknown (status \(status))"
            case .dataConversionError:
                return "Failed to convert data"
            }
        }
    }

    /// Stores SMB credentials in macOS Keychain as an Internet Password
    /// This matches the format expected by: security find-internet-password -s hostname
    func storeCredentials(
        server: String,
        share: String,
        username: String,
        password: String,
        domain: String? = nil
    ) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.dataConversionError
        }

        // Build the path (share name)
        let path = "/\(share)"

        // Account name may include domain: DOMAIN\username or just username
        let accountName: String
        if let domain = domain, !domain.isEmpty {
            accountName = "\(domain)\\\(username)"
        } else {
            accountName = username
        }

        // Query for existing item
        let query: [String: Any] = [
            kSecClass as String: kSecClassInternetPassword,
            kSecAttrServer as String: server,
            kSecAttrPath as String: path,
            kSecAttrProtocol as String: kSecAttrProtocolSMB,
            kSecAttrAuthenticationType as String: kSecAttrAuthenticationTypeDefault
        ]

        // First try to delete any existing entry
        SecItemDelete(query as CFDictionary)

        // Add new entry
        var addQuery = query
        addQuery[kSecAttrAccount as String] = accountName
        addQuery[kSecValueData as String] = passwordData
        addQuery[kSecAttrLabel as String] = "SMB: \(server)/\(share)"
        addQuery[kSecAttrComment as String] = "Mount Keeper credentials"

        let status = SecItemAdd(addQuery as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    /// Retrieves stored credentials for a server
    func retrieveCredentials(server: String, share: String? = nil) throws -> (username: String, password: String)? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassInternetPassword,
            kSecAttrServer as String: server,
            kSecAttrProtocol as String: kSecAttrProtocolSMB,
            kSecReturnAttributes as String: true,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        if let share = share {
            query[kSecAttrPath as String] = "/\(share)"
        }

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess,
              let dict = result as? [String: Any],
              let account = dict[kSecAttrAccount as String] as? String,
              let passwordData = dict[kSecValueData as String] as? Data,
              let password = String(data: passwordData, encoding: .utf8) else {
            throw KeychainError.unexpectedStatus(status)
        }

        return (account, password)
    }

    /// Checks if credentials exist for a server
    func hasCredentials(server: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassInternetPassword,
            kSecAttrServer as String: server,
            kSecAttrProtocol as String: kSecAttrProtocolSMB,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        let status = SecItemCopyMatching(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    /// Deletes credentials for a server
    func deleteCredentials(server: String, share: String? = nil) throws {
        var query: [String: Any] = [
            kSecClass as String: kSecClassInternetPassword,
            kSecAttrServer as String: server,
            kSecAttrProtocol as String: kSecAttrProtocolSMB
        ]

        if let share = share {
            query[kSecAttrPath as String] = "/\(share)"
        }

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
}
