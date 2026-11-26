import SwiftUI

struct PacketLogView: View {
    let logs: [BLEPacketLogEntry]
    let onClear: () -> Void

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss.SSS"
        return df
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("BLE 数据报文日志 (0xFFE1 / 0xFFE4)", systemImage: "terminal")
                    .font(.headline)
                Spacer()
                Button("清空日志", role: .destructive, action: onClear)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            if logs.isEmpty {
                ContentUnavailableView(
                    "暂无报文记录",
                    systemImage: "waveform.path.ecg",
                    description: Text("连接飞智散热器后将记录下发指令与非周期通知报文（0x13 实时遥测已自动过滤以保持可读性）")
                )
                .frame(height: 180)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 6) {
                            ForEach(logs) { entry in
                                HStack(alignment: .top, spacing: 8) {
                                    Text(Self.timeFormatter.string(from: entry.timestamp))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(.tertiary)

                                    Text(entry.direction.rawValue)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(badgeColor(for: entry.direction).opacity(0.18), in: RoundedRectangle(cornerRadius: 4))
                                        .foregroundStyle(badgeColor(for: entry.direction))

                                    VStack(alignment: .leading, spacing: 2) {
                                        if !entry.note.isEmpty {
                                            Text(entry.note)
                                                .font(.caption)
                                        }
                                        if !entry.hex.isEmpty {
                                            Text(entry.hex)
                                                .font(.system(size: 11, design: .monospaced))
                                                .foregroundStyle(.secondary)
                                                .textSelection(.enabled)
                                        }
                                    }
                                    Spacer()
                                }
                                .id(entry.id)
                            }
                        }
                        .padding(8)
                    }
                    .frame(height: 210)
                    .background(Color(nsColor: .textBackgroundColor).opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                    .onChange(of: logs.count) { _, _ in
                        if let last = logs.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private func badgeColor(for dir: BLEPacketLogEntry.Direction) -> Color {
        switch dir {
        case .tx: return .blue
        case .rx: return .green
        case .info: return .orange
        }
    }
}
