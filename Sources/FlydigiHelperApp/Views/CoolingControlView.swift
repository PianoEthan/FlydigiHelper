import FlydigiCoolerProtocol
import SwiftUI

struct CoolingControlView: View {
    @Bindable var viewModel: CoolerViewModel

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var model: CoolerModel { viewModel.state.model }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if viewModel.state.freezeModeEnabled {
                    freezeActiveBanner
                }

                // 1. Run Mode Selection
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("散热模式")
                            .font(.headline)
                        Spacer()
                        Text("当前设备: \(model.displayName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        ForEach(model.supportedRunModes) { mode in
                            runModeCard(mode)
                        }
                    }
                }

                // 2. Mode-Specific Controls
                if viewModel.state.runMode == .smart && !model.smartPresets.isEmpty {
                    smartModeSection
                } else if viewModel.state.runMode == .manual {
                    manualModeSection
                } else if viewModel.state.runMode == .experimental && model.supportsExperimentalMode {
                    experimentalModeSection
                } else if viewModel.state.runMode == .custom && model == .b9x {
                    CustomCurveView(viewModel: viewModel)
                }

                // 3. OC Experience (Freeze Mode) & Quick Switch
                if model.supportsFreezeMode || model.supportsQuickSwitch {
                    HStack(alignment: .top, spacing: 16) {
                        if model.supportsFreezeMode {
                            freezeModeCard
                        }
                        if model.supportsQuickSwitch {
                            quickSwitchCard
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationTitle("散热调节")
    }

    private var freezeActiveBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "snowflake")
                .font(.title2)
                .foregroundStyle(.cyan)
            VStack(alignment: .leading, spacing: 2) {
                Text("正在体验「超频结冰模式」")
                    .font(.headline)
                    .foregroundStyle(.cyan)
                Text("常规散热模式调节已锁定。关闭超频体验后即可恢复常规模式调节。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("退出结冰体验") {
                viewModel.toggleFreezeMode(false)
            }
            .buttonStyle(.borderedProminent)
            .tint(.cyan)
        }
        .padding(14)
        .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.cyan.opacity(0.35), lineWidth: 1)
        )
    }

    private func runModeCard(_ mode: CoolerRunMode) -> some View {
        let isSelected = viewModel.state.runMode == mode
        let disabled = !viewModel.isDeviceActive || viewModel.state.freezeModeEnabled
        return Button {
            viewModel.selectRunMode(mode)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: mode.sfSymbol)
                        .font(.title3)
                        .foregroundStyle(isSelected ? accent : .secondary)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(accent)
                    }
                }
                Text(mode.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(mode.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
            .coolerCardSurface(borderColor: isSelected ? accent : Color.primary.opacity(0.08), lineWidth: isSelected ? 2 : 1)
            .opacity(disabled ? 0.55 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var smartModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("智能变频档位")
                .font(.headline)

            HStack(spacing: 14) {
                ForEach(model.smartPresets) { preset in
                    let isSelected = viewModel.state.activeSmartPreset?.id == preset.id
                    let unlocked = !preset.requiresOverclock || viewModel.state.powerTier.supportsOverclock
                    let disabled = !viewModel.isDeviceActive || viewModel.state.freezeModeEnabled || !unlocked

                    Button {
                        viewModel.selectSmartPreset(preset)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: preset.id == "quiet" ? "leaf.fill" : "snowflake")
                                .font(.title2)
                                .foregroundStyle(isSelected ? accent : .secondary)
                                .frame(width: 40, height: 40)
                                .background((isSelected ? accent : Color.secondary).opacity(0.14), in: Circle())

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(preset.title)
                                        .font(.headline)
                                    if !unlocked {
                                        Text("需 ≥20W 供电")
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.15), in: Capsule())
                                            .foregroundStyle(.orange)
                                    }
                                }
                                Text(preset.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(accent)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .coolerCardSurface(borderColor: isSelected ? accent : Color.primary.opacity(0.08), lineWidth: isSelected ? 2 : 1)
                        .opacity(disabled ? 0.55 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .disabled(disabled)
                }
            }
        }
    }

    private var manualModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("固定功率 · 制冷强度")
                    .font(.headline)
                Spacer()
                if model != .b3 {
                    Text("当前供电能力: \(viewModel.state.powerTier.label)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 14) {
                ForEach(model.manualPresets) { preset in
                    let isSelected = viewModel.state.activeManualPreset?.id == preset.id
                    let unlocked = viewModel.state.powerTier.rawValue >= preset.requiredPowerTier.rawValue
                    let disabled = !viewModel.isDeviceActive || viewModel.state.freezeModeEnabled || !unlocked

                    Button {
                        viewModel.requestManualPreset(preset)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: preset.id == "max" ? "flame.fill" : (preset.id == "strong" ? "bolt.fill" : "battery.75percent"))
                                    .font(.title3)
                                    .foregroundStyle(isSelected ? accent : .secondary)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(accent)
                                } else if !unlocked {
                                    Image(systemName: "lock.fill")
                                        .foregroundStyle(.orange)
                                }
                            }
                            Text(preset.title)
                                .font(.headline)
                            Text(preset.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if model.supportsFanRPM && model.protocolFamily != .b5Series {
                                Text("预设风扇 \(preset.windLevelOverclock) RPM")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .coolerCardSurface(borderColor: isSelected ? accent : Color.primary.opacity(0.08), lineWidth: isSelected ? 2 : 1)
                        .opacity(disabled ? 0.55 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .disabled(disabled)
                }
            }

            // Continuous wind slider for B6 / B6X / B7 / B7X / B5 / B5X / B3
            if model.protocolFamily == .b6Series || model.protocolFamily == .b5Series || model == .b7 || model == .b7x || model == .b3 {
                let minVal = Double(model == .b3 ? 120 : (model.protocolFamily == .b5Series ? 57 : 4500))
                let maxVal = Double(model == .b3 ? 255 : (model.protocolFamily == .b5Series ? 115 : 5500))
                let stepVal = Double(model == .b3 ? 5 : (model.protocolFamily == .b5Series ? 1 : 100))
                let currentVal = Double(min(Int(maxVal), max(Int(minVal), viewModel.state.windLevel)))
                let isB5OverclockLocked = model.protocolFamily == .b5Series && viewModel.state.runMode == .manual && viewModel.state.coldLevelOverclock >= 170

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(model == .b3 ? "无级风扇转速" : "精细风扇转速调节")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(model == .b3 ? "\(Int(currentVal)) / 255" : (model.protocolFamily == .b5Series ? "\(Int(currentVal)) / 115" : "\(Int(currentVal)) RPM"))
                            .font(.callout.bold().monospacedDigit())
                            .foregroundStyle(accent)
                    }

                    Slider(
                        value: Binding(
                            get: { currentVal },
                            set: { viewModel.updateManualWindSlider(Int($0.rounded())) }
                        ),
                        in: minVal...maxVal,
                        step: stepVal
                    )
                    .tint(accent)
                    .disabled(!viewModel.isDeviceActive || isB5OverclockLocked)
                }
                .padding(16)
                .coolerCardSurface()
            }
        }
    }

    private var experimentalModeSection: some View {
        let tRange = model.experimentalTempRange
        let wRange = model.experimentalWindRange
        let currentTemp = min(tRange.upperBound, max(tRange.lowerBound, viewModel.state.targetTemperature))
        let currentWind = min(wRange.upperBound, max(wRange.lowerBound, viewModel.state.windLevel))
        let coldOptions = model.experimentalColdOptions
        let currentCold = coldOptions.contains(viewModel.state.coldLevelOverclock)
            ? viewModel.state.coldLevelOverclock
            : (coldOptions.contains(viewModel.state.coldLevel) ? viewModel.state.coldLevel : (coldOptions.last ?? 175))

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("专家模式 · 自定义温控与转速上限", systemImage: "slider.horizontal.3")
                    .font(.headline)
                Spacer()
                Text("支持 \(tRange.lowerBound)~\(tRange.upperBound)°C")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 16) {
                Text("目标控制温度")
                    .frame(width: 96, alignment: .leading)
                Slider(
                    value: Binding(
                        get: { Double(currentTemp) },
                        set: { viewModel.updateExperimentalSettings(targetTemperature: Int($0.rounded()), windLevel: currentWind, coldLevel: currentCold) }
                    ),
                    in: Double(tRange.lowerBound)...Double(tRange.upperBound),
                    step: 1
                )
                .tint(accent)
                .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)

                Text("\(currentTemp) °C")
                    .font(.callout.bold().monospacedDigit())
                    .frame(width: 56, alignment: .trailing)
            }

            HStack(spacing: 16) {
                Text("风扇转速上限")
                    .frame(width: 96, alignment: .leading)
                Slider(
                    value: Binding(
                        get: { Double(currentWind) },
                        set: { viewModel.updateExperimentalSettings(targetTemperature: currentTemp, windLevel: Int($0.rounded()), coldLevel: currentCold) }
                    ),
                    in: Double(wRange.lowerBound)...Double(wRange.upperBound),
                    step: 100
                )
                .tint(accent)
                .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)

                Text("\(currentWind) RPM")
                    .font(.callout.bold().monospacedDigit())
                    .frame(width: 78, alignment: .trailing)
            }

            if coldOptions.count > 1 {
                HStack(spacing: 16) {
                    Text("制冷功率上限")
                        .frame(width: 96, alignment: .leading)
                    Picker("制冷功率上限", selection: Binding(
                        get: { currentCold },
                        set: { viewModel.updateExperimentalSettings(targetTemperature: currentTemp, windLevel: currentWind, coldLevel: $0, immediate: true) }
                    )) {
                        ForEach(coldOptions, id: \.self) { lvl in
                            Text(labelForColdLevel(lvl)).tag(lvl)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private func labelForColdLevel(_ lvl: Int) -> String {
        switch lvl {
        case ...110: return "节能 (\(lvl))"
        case 111...150: return "标准 (\(lvl))"
        case 151...170: return "强劲 (\(lvl))"
        default: return "极强 (\(lvl))"
        }
    }

    private var freezeModeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("超频体验 (结冰模式)", systemImage: "snowflake")
                    .font(.headline)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { viewModel.state.freezeModeEnabled },
                    set: { viewModel.toggleFreezeMode($0) }
                ))
                .labelsHidden()
                .disabled(!viewModel.isDeviceActive || (!viewModel.state.powerTier.supportsMaxAndFreeze && !viewModel.state.freezeModeEnabled))
            }

            Text("仅用于体验产品极寒结冰能力（需使用 ≥30W PD 12V/15V 供电，请勿长期空载开启）。空气干燥时可在制冷面滴少量水便于观察结冰。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !viewModel.state.powerTier.supportsMaxAndFreeze {
                Label("当前供电不足 30W PD，无法解锁", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .coolerCardSurface()
    }

    private var quickSwitchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("长按电源键 · 快捷切换*", systemImage: "button.programmable")
                .font(.headline)

            Text("*长按散热器实体开关按钮，可在「当前模式」与下方选定的「快捷切换目标模式」之间快速切换。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ForEach(model.supportedRunModes) { mode in
                    let isCurrent = viewModel.state.runMode == mode
                    let isQuickTarget = viewModel.state.quickSwitchRunMode == mode
                    Button {
                        viewModel.setQuickSwitchMode(mode)
                    } label: {
                        Text(mode.title)
                            .font(.callout.weight(isQuickTarget ? .semibold : .regular))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity)
                            .background(
                                (isQuickTarget ? accent.opacity(0.2) : Color.secondary.opacity(0.1)),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(isQuickTarget ? accent : Color.clear, lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.isDeviceActive || isCurrent)
                    .opacity(isCurrent ? 0.4 : 1.0)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .coolerCardSurface()
    }
}

struct FreezeModeSafetySheet: View {
    @Environment(\.dismiss) private var dismiss
    let onConfirm: () -> Void
    @State private var remainingSeconds = 7

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "snowflake.circle.fill")
                .font(.system(size: 46))
                .foregroundStyle(.cyan)

            Text("开启超频结冰体验")
                .font(.title3.bold())

            Text("• 超频体验仅用于感受产品极限结冰性能，请勿作日常长时间使用，使用前请关闭过冷保护。\n• 如空气较干燥，可在散热器制冷面滴少量水便于结冰。\n• 需要 ≥30W 支持 PD 12V/15V 的充电器供电。")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

            HStack(spacing: 12) {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(remainingSeconds > 0 ? "请仔细阅读 (\(remainingSeconds)s)" : "立即开启") {
                    onConfirm()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
                .disabled(remainingSeconds > 0)
            }
        }
        .padding(24)
        .frame(width: 420)
        .task {
            while remainingSeconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { break }
                remainingSeconds -= 1
            }
        }
    }
}
