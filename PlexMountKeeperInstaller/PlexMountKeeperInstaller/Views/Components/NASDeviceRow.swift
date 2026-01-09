import SwiftUI

struct NASDeviceRow: View {
    let device: NASDevice
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "externaldrive.connected.to.line.below")
                .font(.title2)
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(device.serviceName)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                Text(device.hostname)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if let ip = device.ipAddress {
                Text(ip)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(4)
            }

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
        NASDeviceRow(
            device: NASDevice(serviceName: "Synology NAS", hostname: "syn2.local", ipAddress: "192.168.1.100"),
            isSelected: false
        )
        NASDeviceRow(
            device: NASDevice(serviceName: "My NAS", hostname: "nas.local", ipAddress: "192.168.1.50"),
            isSelected: true
        )
    }
    .padding()
    .frame(width: 400)
}
