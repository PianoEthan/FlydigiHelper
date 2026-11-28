import FlydigiCoolerProtocol
import SwiftUI

struct DeviceScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: CoolerViewModel

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }

    var body: some View {
        let guideImages = viewModel.activeSkin.turnOnGuideImageNames
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("连接飞智散热器")
                        .font(.title3.bold())
                    Text("支持 B9X / B8X / B7X / B7 / B6X / B6 / B5X / B5 / Wasp Wing 2 Pro")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("关闭") {
                    viewModel.bluetooth.stopScan()
                    dismiss()
                }
            }

            HStack(spacing: 12) {
                guideStep(
                    imageName: guideImages.0,
                    title: "1. 连接电源",
                    subtitle: "使用 Type-C 供电线接入散热器（20W/30W PD 可解锁更高档位或超频）"
                )
                guideStep(
                    imageName: guideImages.1,
                    title: "2. 轻按开机",
                    subtitle: "轻按电源键或供电启动亮灯后，散热器将开始低功耗蓝牙广播"
                )
            }

            HStack {
                if viewModel.bluetooth.isScanning {
                    ProgressView()
                        .controlSize(.small)
                    Text("正在扫描蓝牙外设...")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    Text(statusText)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle("显示全部 BLE 设备", isOn: Binding(
                    get: { viewModel.bluetooth.showAllBLEDevices },
                    set: { viewModel.bluetooth.showAllBLEDevices = $0 }
                ))
                .toggleStyle(.checkbox)
                .font(.caption)

                Button(viewModel.bluetooth.isScanning ? "停止扫描" : "重新扫描") {
                    if viewModel.bluetooth.isScanning {
                        viewModel.bluetooth.stopScan()
                    } else {
                        viewModel.startScanWithAutoReconnectIfEnabled()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
            }

            GroupBox {
                if case let .bluetoothUnavailable(reason) = viewModel.bluetooth.phase {
                    ContentUnavailableView(
                        "蓝牙不可用",
                        systemImage: "bolt.horizontal.circle",
                        description: Text(reason)
                    )
                    .frame(height: 170)
                } else if viewModel.bluetooth.discoveredDevices.isEmpty {
                    ContentUnavailableView(
                        "未发现飞智散热器",
                        systemImage: "dot.radiowaves.left.and.right",
                        description: Text("请确认散热器已通电开机，且未同时被手机端「飞智游戏厅」抢占连接。")
                    )
                    .frame(height: 170)
                } else {
                    List(viewModel.bluetooth.discoveredDevices) { device in
                        HStack(spacing: 12) {
                            Image(systemName: device.isFlydigiHardware ? "snowflake.circle.fill" : "dot.radiowaves.left.and.right")
                                .font(.title2)
                                .foregroundStyle(device.isFlydigiHardware ? accent : .secondary)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(device.name)
                                        .font(.headline)
                                    if let model = device.detectedModel {
                                        Text(model.shortName)
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(accent.opacity(0.18), in: Capsule())
                                            .foregroundStyle(accent)
                                    } else if device.isFlydigiHardware {
                                        Text("Flydigi")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(Color.secondary.opacity(0.18), in: Capsule())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Text(device.id.uuidString)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.tertiary)
                            }

                            Spacer()

                            Text("\(device.rssi) dBm")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)

                            Button("连接") {
                                viewModel.bluetooth.connect(to: device.id)
                                dismiss()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(accent)
                            .controlSize(.small)
                        }
                        .padding(.vertical, 4)
                    }
                    .frame(height: 170)
                }
            }
        }
        .padding(20)
        .frame(width: 560)
        .onChange(of: viewModel.bluetooth.isConnected) { _, connected in
            if connected {
                dismiss()
            }
        }
    }

    private var statusText: String {
        switch viewModel.bluetooth.phase {
        case .connected: return "已连接"
        case let .connecting(name): return "正在连接 \(name)..."
        case .discoveringServices: return "正在发现服务..."
        case let .bluetoothUnavailable(msg): return msg
        default: return "就绪"
        }
    }

    private func guideStep(imageName: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 10) {
            if let img = BundledAsset.swiftUIImage(named: imageName) {
                img
                    .resizable()
                    .scaledToFit()
                    .frame(width: 84, height: 50)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.bold())
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}
