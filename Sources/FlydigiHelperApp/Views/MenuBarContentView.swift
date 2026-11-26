import FlydigiCoolerProtocol
import SwiftUI

struct MenuBarContentView: View {
    @Bindable var viewModel: CoolerViewModel
    @Environment(\.openWindow) private var openWindow

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var model: CoolerModel { viewModel.state.model }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                if let img = BundledAsset.swiftUIImage(named: viewModel.activeSkin.deviceImageName) {
                    img
                        .resizable()
                        .scaledToFit()
                        .frame(width: 34, height: 34)
                } else {
                    Image(systemName: "snowflake")
                        .font(.title2)
                        .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(viewModel.activeSkin.displayName)
                        .font(.headline)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(viewModel.bluetooth.isConnected ? Color.green : Color.gray)
                            .frame(width: 7, height: 7)
                        Text(statusLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if viewModel.isDeviceActive && model != .b3 {
                    Text(viewModel.state.powerTier.label)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(accent.opacity(0.16), in: Capsule())
                        .foregroundStyle(accent)
                }
            }

            Divider()

            if viewModel.isDeviceActive {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("冷面温度")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("\(viewModel.state.formattedTemperature)°C")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.supportsFanRPM ? "风扇转速" : "风速档位")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(model.supportsFanRPM ? "\(viewModel.state.fanRPM) RPM" : "\(viewModel.state.windLevel) / 255")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }

                if model.supportedRunModes.count > 1 {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("散热模式 · 强度「\(viewModel.state.coolingStrength.rawValue)」")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Picker("", selection: Binding(
                            get: { viewModel.state.runMode },
                            set: { viewModel.selectRunMode($0) }
                        )) {
                            ForEach(model.supportedRunModes) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .disabled(viewModel.state.freezeModeEnabled)
                    }
                }

                Toggle("RGB 氛围灯光", isOn: Binding(
                    get: { viewModel.state.lightState },
                    set: { viewModel.setLight(on: $0) }
                ))

                if model.supportsFreezeMode {
                    Toggle("超频结冰体验", isOn: Binding(
                        get: { viewModel.state.freezeModeEnabled },
                        set: { viewModel.toggleFreezeMode($0) }
                    ))
                    .disabled(!viewModel.state.powerTier.supportsMaxAndFreeze && !viewModel.state.freezeModeEnabled)
                }

                if let countdown = viewModel.state.formattedCountdown {
                    Label("定时关机倒计时：\(countdown)", systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            } else {
                Text("未连接飞智散热器。打开散热器电源后点击下方扫描即可直连。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack {
                Button("打开主控台") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)

                Spacer()

                if viewModel.bluetooth.isConnected {
                    Button("断开") {
                        viewModel.bluetooth.disconnect()
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("扫描连接") {
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: "main")
                        viewModel.isScannerPresented = true
                        viewModel.bluetooth.startScan()
                    }
                    .buttonStyle(.bordered)
                }

                Button("退出") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
            }
            .controlSize(.small)
        }
        .padding(14)
        .frame(width: 310)
    }

    private var statusLabel: String {
        if viewModel.bluetooth.isConnected { return "已连接 · \(viewModel.state.runMode.title)" }
        if case .scanning = viewModel.bluetooth.phase { return "正在扫描..." }
        return "未连接"
    }
}
