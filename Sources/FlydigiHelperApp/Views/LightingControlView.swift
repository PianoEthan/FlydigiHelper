import FlydigiCoolerProtocol
import SwiftUI

struct LightingControlView: View {
    @Bindable var viewModel: CoolerViewModel
    @State private var selectedSwatchIndex: Int = 0
    @State private var pickerColor: Color = CoolerTheme.reiIceBlue

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var model: CoolerModel { viewModel.state.model }
    private var ledData: CoolerLedData {
        viewModel.state.ledData ?? CoolerLedData()
    }

    private var isPreviewLit: Bool {
        guard viewModel.isDeviceActive && viewModel.state.lightState else { return false }
        return !model.supportsRGBEffects || viewModel.state.ledData != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                masterHeaderCard

                if viewModel.state.lightState && model.supportsRGBEffects {
                    ledModesCard

                    if ledData.ledType.speedPeriods(for: model) != nil || ledData.ledType.supportsBrightness || ledData.ledType.supportsRhythmColorfulToggle {
                        parametersCard
                    }

                    if ledData.ledType.supportsCustomColors {
                        colorEditorCard
                    } else {
                        nonEditableColorHint
                    }
                } else if !model.supportsRGBEffects {
                    HStack(spacing: 10) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.secondary)
                        Text("\(model.displayName) 仅支持开关机箱氛围灯，不支持多段 RGB 编程灯效。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(14)
                    .coolerCardSurface()
                }
            }
            .padding(20)
        }
        .navigationTitle("RGB 灯效")
        .onAppear {
            syncPickerColor()
        }
        .onChange(of: ledData.colors) { _, _ in
            syncPickerColor()
        }
    }

    private var masterHeaderCard: some View {
        HStack(spacing: 20) {
            CoolerAmbientPreview(
                skin: viewModel.activeSkin,
                ledData: viewModel.state.ledData,
                isLit: isPreviewLit,
                size: 106
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("RGB 氛围灯光")
                        .font(.title3.bold())
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { viewModel.state.lightState },
                        set: { viewModel.setLight(on: $0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .disabled(!viewModel.isDeviceActive)
                }

                Text("当前灯效：\(lightingStatusText)")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Text("*部分机型快速连按 2 次实体电源开关，也可直接循环切换灯光模式。")
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                if viewModel.state.timedShutdownRunning && model.supportsTimedShutdown {
                    Label("打开定时关机时设备可能会自动切换到定时提示灯效", systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var ledModesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("灯效模式 (\(model.shortName))")
                .font(.headline)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 118), spacing: 10)],
                spacing: 10
            ) {
                ForEach(viewModel.availableLedTypes) { type in
                    let isSelected = ledData.ledType == type
                    Button {
                        selectedSwatchIndex = 0
                        viewModel.selectLedType(type)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: iconForLedType(type))
                                .foregroundStyle(isSelected ? accent : .secondary)
                            Text(type.title)
                                .font(.callout.weight(isSelected ? .semibold : .regular))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            (isSelected ? accent.opacity(0.16) : Color.secondary.opacity(0.08)),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? accent : Color.clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.isDeviceActive)
                }
            }

            if ledData.ledType == .smartCircle {
                Text("变频旋转：根据散热器实际功率自动切换灯效与流速，让智能变频状态一目了然。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var parametersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("光效参数")
                .font(.headline)

            if let periods = ledData.ledType.speedPeriods(for: model) {
                HStack(spacing: 14) {
                    Text("变化速度")
                        .font(.callout)
                        .frame(width: 72, alignment: .leading)

                    let currentIdx = periods.firstIndex(of: ledData.period) ?? 1
                    Picker("变化速度", selection: Binding(
                        get: { currentIdx },
                        set: { idx in
                            var updated = ledData
                            updated.period = periods[idx]
                            viewModel.updateLedData(updated, immediate: true)
                        }
                    )) {
                        Text("慢速").tag(0)
                        Text("中速").tag(1)
                        Text("快速").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .disabled(!viewModel.isDeviceActive)
                }
            }

            if ledData.ledType.supportsBrightness {
                HStack(spacing: 14) {
                    Text("灯光亮度")
                        .font(.callout)
                        .frame(width: 72, alignment: .leading)

                    Slider(
                        value: Binding(
                            get: { Double(max(20, min(100, Int(ledData.brightness)))) },
                            set: { val in
                                var updated = ledData
                                updated.brightness = UInt8(clamping: Int(val.rounded()))
                                viewModel.updateLedData(updated, immediate: false)
                            }
                        ),
                        in: 20...100,
                        step: 1
                    )
                    .tint(accent)
                    .disabled(!viewModel.isDeviceActive)

                    Text("\(max(20, min(100, Int(ledData.brightness))))%")
                        .font(.callout.monospacedDigit())
                        .frame(width: 46, alignment: .trailing)
                }
            }

            if ledData.ledType.supportsRhythmColorfulToggle {
                HStack(spacing: 14) {
                    Text("律动色彩")
                        .font(.callout)
                        .frame(width: 72, alignment: .leading)

                    Picker("律动色彩", selection: Binding(
                        get: { ledData.isColorful },
                        set: { colorful in
                            var updated = ledData
                            updated.isColorful = colorful
                            viewModel.updateLedData(updated, immediate: true)
                        }
                    )) {
                        Text("单色").tag(false)
                        Text("炫彩").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .disabled(!viewModel.isDeviceActive)
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var evaPaletteButtonTitle: String? {
        switch (viewModel.activeSkin.model, viewModel.activeSkin.ipType) {
        case (.b9x, 11): return "EVA 零号机配色"
        case (.b8x, 3): return "EVA 明日香配色"
        case (.b7x, 3): return "EVA 初号机配色"
        default: return nil
        }
    }

    private var colorEditorCard: some View {
        let isRhythmColorful = (ledData.ledType == .rhythm && ledData.isColorful)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("自定义配色")
                    .font(.headline)
                Spacer()
                if let evaTitle = evaPaletteButtonTitle {
                    Button(evaTitle) {
                        selectedSwatchIndex = 0
                        viewModel.applyEvaSkinLedPalette()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!viewModel.isDeviceActive || isRhythmColorful)
                }
                Button("恢复默认") {
                    selectedSwatchIndex = 0
                    viewModel.resetLedColorsToDefault()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(!viewModel.isDeviceActive || isRhythmColorful)
            }

            if isRhythmColorful {
                Text("当前律动模式已开启「炫彩」，自动循环色彩；切换为「单色」后可自定义颜色。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 10) {
                    ForEach(Array(ledData.colors.enumerated()), id: \.offset) { idx, rgb in
                        let isSelected = idx == selectedSwatchIndex
                        Button {
                            selectedSwatchIndex = idx
                            pickerColor = rgb.swiftUIColor
                        } label: {
                            Circle()
                                .fill(rgb.swiftUIColor)
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle()
                                        .strokeBorder(isSelected ? Color.primary : Color.primary.opacity(0.2), lineWidth: isSelected ? 2.5 : 1)
                                )
                                .shadow(color: isSelected ? rgb.swiftUIColor.opacity(0.55) : .clear, radius: 5)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if !ledData.ledType.isSingleColorOnly && ledData.colors.count > ledData.ledType.minColorCount {
                                Button("删除此颜色", role: .destructive) {
                                    removeColor(at: idx)
                                }
                            }
                        }
                    }

                    if !ledData.ledType.isSingleColorOnly && ledData.colors.count < ledData.ledType.maxColorCount {
                        Button {
                            var updated = ledData
                            updated.colors.append(CoolerRGBColor(color: pickerColor))
                            selectedSwatchIndex = updated.colors.count - 1
                            viewModel.updateLedData(updated, immediate: true)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(accent)
                        }
                        .buttonStyle(.plain)
                        .disabled(!viewModel.isDeviceActive)
                    }

                    Spacer()

                    if !ledData.ledType.isSingleColorOnly && ledData.colors.count > ledData.ledType.minColorCount {
                        Button(role: .destructive) {
                            removeColor(at: selectedSwatchIndex)
                        } label: {
                            Label("删除选中色", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }

                HStack(spacing: 14) {
                    ColorPicker("修改选中色块颜色", selection: $pickerColor, supportsOpacity: false)
                        .onChange(of: pickerColor) { _, newValue in
                            var updated = ledData
                            if updated.colors.isEmpty {
                                updated.colors = [CoolerRGBColor(color: newValue)]
                                selectedSwatchIndex = 0
                            } else {
                                let safeIdx = min(selectedSwatchIndex, updated.colors.count - 1)
                                updated.colors[safeIdx] = CoolerRGBColor(color: newValue)
                            }
                            viewModel.updateLedData(updated, immediate: false)
                        }
                        .disabled(!viewModel.isDeviceActive)

                    Spacer()

                    if ledData.colors.indices.contains(selectedSwatchIndex) {
                        Text(ledData.colors[selectedSwatchIndex].hexString)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }

    private var nonEditableColorHint: some View {
        HStack(spacing: 10) {
            Image(systemName: ledData.ledType == .theme ? "sparkles" : "info.circle")
                .foregroundStyle(ledData.ledType == .theme ? accent : .secondary)
            Text(nonEditableDescription)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(14)
        .coolerCardSurface()
    }

    private var nonEditableDescription: String {
        if ledData.ledType == .theme {
            return "主题灯效不支持自定义"
        }
        return "\(ledData.ledType.title)模式使用预设动态光效，不支持单独改色。"
    }

    private var lightingStatusText: String {
        guard viewModel.isDeviceActive else { return "未连接设备" }
        guard viewModel.state.lightState else { return "已关闭" }
        if !model.supportsRGBEffects { return "已开启" }
        return viewModel.state.ledData?.ledType.title ?? "正在同步真实灯效..."
    }

    private func syncPickerColor() {
        if ledData.colors.indices.contains(selectedSwatchIndex) {
            pickerColor = ledData.colors[selectedSwatchIndex].swiftUIColor
        } else if let first = ledData.colors.first {
            selectedSwatchIndex = 0
            pickerColor = first.swiftUIColor
        }
    }

    private func removeColor(at index: Int) {
        var updated = ledData
        guard updated.colors.count > ledData.ledType.minColorCount,
              updated.colors.indices.contains(index) else { return }
        updated.colors.remove(at: index)
        selectedSwatchIndex = max(0, min(selectedSwatchIndex, updated.colors.count - 1))
        viewModel.updateLedData(updated, immediate: true)
    }

    private func iconForLedType(_ type: CoolerLedType) -> String {
        switch type {
        case .smartCircle: return "arrow.triangle.2.circlepath"
        case .rainbow: return "rainbow"
        case .breath: return "aqi.medium"
        case .gradient: return "circle.lefthalf.filled"
        case .change: return "arrow.left.arrow.right"
        case .multiColorRotation: return "fanblades"
        case .throb: return "waveform.path.ecg"
        case .alwaysOn: return "lightbulb.fill"
        case .rhythm: return "music.note"
        case .cyberpunk: return "cpu"
        case .collision: return "sparkles"
        case .theme: return "star.circle.fill"
        }
    }
}
