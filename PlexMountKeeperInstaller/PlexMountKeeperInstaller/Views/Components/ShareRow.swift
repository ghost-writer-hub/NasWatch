import SwiftUI

struct ShareRow: View {
    let share: SMBShare
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder.fill")
                .font(.title2)
                .foregroundColor(isSelected ? .accentColor : .orange)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(share.name)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                if let comment = share.comment, !comment.isEmpty {
                    Text(comment)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Text(share.type)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(4)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.accentColor)
                    .font(.title3)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(8)
        .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 8) {
        ShareRow(
            share: SMBShare(name: "Plex", type: "Disk", comment: "Media files"),
            isSelected: false
        )
        ShareRow(
            share: SMBShare(name: "Documents", type: "Disk"),
            isSelected: true
        )
    }
    .padding()
    .frame(width: 400)
}
