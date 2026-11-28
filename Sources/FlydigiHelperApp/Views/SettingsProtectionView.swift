import AppKit
import FlydigiCoolerProtocol
import SwiftUI

struct SettingsProtectionView: View {
    @Bindable var viewModel: CoolerViewModel
    @State private var shutdownEnabled: Bool = false
    @State private var shutdownMode: CoolerTimedShutdownMode = .once
    @State private var shutdownHour: Int = 1
    @State private var shutdownMinute: Int = 0
    @State private var isInitialSynced: Bool = false

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var model: CoolerModel { viewModel.state.model }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                timedShutdownCard

                protectionCard

                preferencesCard

                deviceInfoCard

                PacketLogView(logs: viewModel.bluetooth.packetLogs) {
                    viewModel.bluetooth.clearLogs()
                }
            }
            .padding(20)
        }
        .navigationTitle("定时与保护")
        .onAppear {
            syncFromDevice()
            viewModel.refreshLaunchAtLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            viewModel.refreshLaunchAtLoginStatus()
        }
        .onChange(of: viewModel.state.timedShutdownRunning) { _, _ in syncFromDevice() }
        .onChange(of: viewModel.state.timedShutdownMinutes) { _, _ in syncFromDevice() }
    }

    private func syncFromDevice() {
        shutdownEnabled = viewModel.state.timedShutdownRunning
        shutdownMode = viewModel.state.timedShutdownMode
        let mins = max(1, viewModel.state.timedShutdownMinutes)
        shutdownHour = mins / 60
        shutdownMinute = mins % 60
        isInitialSynced = true
    }

    private var timedShutdownCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("定时关机", systemImage: "timer")
                    .font(.headline)
                Spacer()
                if model.supportsTimedShutdown, let countdown = viewModel.state.formattedCountdown {
                    Text("剩余 \(countdown)")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                Toggle("", isOn: $shutdownEnabled)
                    .labelsHidden()
                    .disabled(!viewModel.isDeviceActive || !model.supportsTimedShutdown)
                    .onChange(of: shutdownEnabled) { _, newValue in
                        guard isInitialSynced, model.supportsTimedShutdown else { return }
                        if !newValue {
                            viewModel.updateTimedShutdown(enabled: false, mode: shutdownMode, hour: shutdownHour, minute: shutdownMinute)
                        }
                    }
            }

            if !model.supportsTimedShutdown {
                Text("当前设备（\(model.displayName)）硬件不支持定时关机，此功能适用于 B8X / B9X。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if shutdownEnabled {
                HStack(spacing: 16) {
                    Picker("定时周期", selection: $shutdownMode) {
                        ForEach(CoolerTimedShutdownMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)

                    HStack(spacing: 6) {
                        Stepper(value: $shutdownHour, in: 0...23) {
                            Text("\(shutdownHour) 小时")
                                .monospacedDigit()
                        }
                        Stepper(value: $shutdownMinute, in: 0...59) {
                            Text("\(shutdownMinute) 分钟")
                                .monospacedDigit()
                        }
                    }

                    Spacer()

                    Button("应用定时设置") {
                        viewModel.updateTimedShutdown(
                            enabled: true,
                            mode: shutdownMode,
                            hour: shutdownHour,
                            minute: shutdownMinute
                        )
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                    .disabled(!viewModel.isDeviceActive || (shutdownHour == 0 && shutdownMinute == 0))
                }
            } else {
                Text("开启后可设置倒计时自动停机，支持「仅本次」或「重复」周期。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var protectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("自动保护机制", systemImage: "shield.lefthalf.filled")
                .font(.headline)

            Toggle(isOn: Binding(
                get: { viewModel.state.coldProtectionSettingEnabled },
                set: { viewModel.setColdProtection($0) }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("过冷保护（防冷凝水）")
                        .font(.body.weight(.medium))
                    Text(model.supportsColdProtection
                         ? "当散热器以固定功率空载运行导致冷面长时间处于极低温时，自动停机断电以防止内部冷凝水。"
                         : "当前设备（\(model.displayName)）不支持软件开关过冷保护。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(!viewModel.isDeviceActive || !model.supportsColdProtection)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("过热保护")
                            .font(.body.weight(.medium))
                        Text(viewModel.state.hotProtectionTriggered ? "已触发告警" : "正常监控中")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background((viewModel.state.hotProtectionTriggered ? Color.red : Color.green).opacity(0.16), in: Capsule())
                            .foregroundStyle(viewModel.state.hotProtectionTriggered ? .red : .green)
                    }
                    Text("进/出风口堵塞导致温度异常升高时，散热器会自动停机并闪灯示警。硬件强制开启，不支持关闭。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("硬件强制开启")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("外观与 macOS 菜单栏设置", systemImage: "macwindow")
                .font(.headline)

            HStack {
                Text("设备外观 / 联名皮肤")
                Spacer()
                Picker("", selection: $viewModel.appearanceOverride) {
                    ForEach(AppearanceOverride.allCases) { opt in
                        Text(opt.title).tag(opt)
                    }
                }
                .labelsHidden()
                .frame(width: 240)
            }

            HStack {
                Text("顶部菜单栏 (Finder 栏) 图标显示")
                Spacer()
                Picker("", selection: $viewModel.menuBarStyle) {
                    ForEach(MenuBarDisplayStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .labelsHidden()
                .frame(width: 240)
            }

            Toggle("开机自动启动 FlydigiHelper", isOn: Binding(
                get: { viewModel.launchAtLogin },
                set: { viewModel.setLaunchAtLogin($0) }
            ))
            if let launchMessage = viewModel.launchAtLoginStatusMessage {
                Text(launchMessage)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Toggle("自动重连上次的散热器设备（含启动与断电重启）", isOn: $viewModel.autoReconnectLastDevice)
            Toggle("开启超频结冰体验时跳过 7 秒安全倒计时", isOn: $viewModel.skipFreezeSafetyCountdown)
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var deviceInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("设备信息", systemImage: "cpu")
                    .font(.headline)
                Spacer()
                Button("立即同步信息") {
                    viewModel.refreshDeviceInfo()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(!viewModel.bluetooth.isConnected)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                infoRow("设备型号", "\(model.displayName) (\(model.shortName))")
                infoRow("版本标识 (ipType)", "\(viewModel.state.skin.displayName) (\(viewModel.state.ipTypeRaw))")
                infoRow("固件版本", viewModel.state.firmwareVersion ?? "--")
                infoRow("MAC 地址", viewModel.state.macAddress ?? "--")
                infoRow("硬件 UUID", viewModel.state.uuidString ?? "--")
                infoRow("信号强度 (RSSI)", viewModel.state.rssi.map { "\($0) dBm" } ?? "--")
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}
