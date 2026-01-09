import Foundation

enum WizardStep: Int, CaseIterable, Identifiable {
    case welcome = 0
    case nasDiscovery = 1
    case shareSelection = 2
    case credentials = 3
    case configuration = 4
    case installation = 5
    case completion = 6

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .welcome: return "Welcome"
        case .nasDiscovery: return "Find NAS"
        case .shareSelection: return "Select Share"
        case .credentials: return "Credentials"
        case .configuration: return "Review"
        case .installation: return "Install"
        case .completion: return "Done"
        }
    }

    var systemImage: String {
        switch self {
        case .welcome: return "hand.wave"
        case .nasDiscovery: return "network"
        case .shareSelection: return "folder"
        case .credentials: return "key"
        case .configuration: return "doc.text"
        case .installation: return "arrow.down.circle"
        case .completion: return "checkmark.circle"
        }
    }
}
