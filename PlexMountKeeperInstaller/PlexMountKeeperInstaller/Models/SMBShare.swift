import Foundation

struct SMBShare: Identifiable, Hashable {
    let id: UUID
    let name: String
    let type: String
    let comment: String?

    var suggestedMountPoint: String {
        "/Volumes/\(name)"
    }

    init(id: UUID = UUID(), name: String, type: String = "Disk", comment: String? = nil) {
        self.id = id
        self.name = name
        self.type = type
        self.comment = comment
    }
}
