import Charts
import FlydigiCoolerProtocol
import SwiftUI

struct DashboardView: View {
    @Bindable var viewModel: CoolerViewModel
    let onNavigate: (SidebarTab) -> Void

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var model: CoolerModel { viewModel.state.model }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                CoolerHeroHeader(viewModel: viewModel)

                if viewModel.state.hotProtectionTriggered {
                    protectionBanner(
                        title: "已进入过热保护状态",
                        message: "请保持正面金属进/出风口通畅，勿将散热器正面朝下放置；轻按散热器电源键即可恢复。",
                        tint: .red,
                        icon: "flame.fill"
                    )
                }

                if viewModel.state.coldProtectionTriggered {
                    protectionBanner(
                        title: "已进入过冷保护状态",
                        message: "冷面长时间处于低温状态触发保护已自动停机，轻按散热器电源键即可恢复运行。",
                        tint: .cyan,
                        icon: "snowflake.circle.fill"
                    )
                }

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4),
                    spacing: 14
                ) {
                    TelemetryCard(
                        title: "冷面温度",
                        value: viewModel.isDeviceActive ? viewModel.state.formattedTemperature : "--",
                        unit: "°C",
                        subtitle: viewModel.isDeviceActive
                            ? (viewModel.state.temperatureCelsius <= 0 ? "已达零下结冰区间" : "接触面实时温度")
                            : "等待连接设备",
                        systemImage: "thermometer.snowflake",
                        tint: accent
                    )

                    TelemetryCard(
                        title: model.supportsFanRPM ? "风扇转速" : "风速档位",
                        value: viewModel.isDeviceActive
                            ? (model.supportsFanRPM ? "\(viewModel.state.fanRPM)" : "\(viewModel.state.windLevel)")
                            : "--",
                        unit: model.supportsFanRPM ? "RPM" : "/255",
                        subtitle: viewModel.isDeviceActive
                            ? (model.supportsFanRPM ? "当前运行档位 \(viewModel.state.windRunLevel)" : "无级风速控制")
                            : "无转速数据",
                        systemImage: "fan.fill",
                        tint: .blue
                    )

                    TelemetryCard(
                        title: "制冷强度",
                        value: viewModel.isDeviceActive ? viewModel.state.coolingStrength.rawValue : "--",
                        unit: "",
                        subtitle: viewModel.isDeviceActive ? "输出等级 \(viewModel.state.coldRunLevel)" : "制冷未启动",
                        systemImage: "snowflake",
                        tint: CoolerTheme.cryoMint
                    )

                    TelemetryCard(
                        title: model == .b3 ? "连接协议" : "保护与供电",
                        value: viewModel.isDeviceActive
                            ? (model == .b3 ? "BLE" : viewModel.state.powerTier.label)
                            : "--",
                        unit: "",
                        subtitle: viewModel.state.hotProtectionTriggered ? "过热保护触发" : "温度运行正常",
                        systemImage: "bolt.shield.fill",
                        tint: viewModel.state.hotProtectionTriggered ? .red : .green
                    )
                }

                HStack(alignment: .top, spacing: 16) {
                    TemperatureTrendCard(
                        samples: viewModel.temperatureHistory,
                        accent: accent,
                        supportsFanRPM: model.supportsFanRPM
                    )
                    .frame(minWidth: 340, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                    quickControlsCard
                        .frame(width: 276)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .navigationTitle("概览监控")
    }

    private func protectionBanner(title: String, message: String, tint: Color, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(tint)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(tint.opacity(0.35), lineWidth: 1)
        )
    }

    private var quickControlsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("快捷控制", systemImage: "bolt.horizontal.circle")
                .font(.headline)

            if model.supportedRunModes.count > 1 {
                VStack(alignment: .leading, spacing: 6) {
                    Text("散热模式")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("散热模式", selection: Binding(
                        get: { viewModel.state.runMode },
                        set: { viewModel.selectRunMode($0) }
                    )) {
                        ForEach(model.supportedRunModes) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)
                }

                Divider()
            }

            Toggle(isOn: Binding(
                get: { viewModel.state.lightState },
                set: { viewModel.setLight(on: $0) }
            )) {
                Label("RGB 氛围灯效", systemImage: viewModel.state.lightState ? "lightbulb.max.fill" : "lightbulb")
            }
            .disabled(!viewModel.isDeviceActive)

            if model.supportsFreezeMode {
                Toggle(isOn: Binding(
                    get: { viewModel.state.freezeModeEnabled },
                    set: { viewModel.toggleFreezeMode($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("超频体验 (结冰模式)", systemImage: "snowflake")
                        if !viewModel.state.powerTier.supportsMaxAndFreeze {
                            Text("需 ≥30W PD 供电解锁")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .disabled(!viewModel.isDeviceActive || (!viewModel.state.powerTier.supportsMaxAndFreeze && !viewModel.state.freezeModeEnabled))
            }

            if model.supportsColdProtection {
                Toggle(isOn: Binding(
                    get: { viewModel.state.coldProtectionSettingEnabled },
                    set: { viewModel.setColdProtection($0) }
                )) {
                    Label("过冷防凝露保护", systemImage: "drop.triangle")
                }
                .disabled(!viewModel.isDeviceActive)
            }

            Divider()

            HStack {
                Button {
                    onNavigate(.cooling)
                } label: {
                    Text("详细调节")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    onNavigate(.lighting)
                } label: {
                    Text("灯效设置")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .coolerCardSurface()
    }
}

/// Isolated chart card so pointer hover only invalidates the chart, keeping the rest of DashboardView idle.
private struct TemperatureTrendCard: View {
    let samples: [TemperatureSample]
    let accent: Color
    let supportsFanRPM: Bool
    @State private var hoveredSampleID: UUID?

    var body: some View {
        let temps = samples.map(\.temperature)
        let minTemp = temps.min() ?? 0
        let maxTemp = temps.max() ?? 25
        let avgTemp = temps.isEmpty ? 0 : temps.reduce(0, +) / Double(temps.count)
        let span = max(4.0, maxTemp - minTemp)
        let yLower = (minTemp - span * 0.25).rounded(.down)
        let yUpper = (maxTemp + span * 0.25).rounded(.up)
        let xLower = samples.first?.timestamp ?? Date()
        let xUpperRaw = samples.last?.timestamp ?? xLower
        let xUpper = xUpperRaw > xLower ? xUpperRaw : xLower.addingTimeInterval(2)
        let selectedSample = hoveredSampleID.flatMap { id in samples.first { $0.id == id } }

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Label("实时温度走势", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)

                Spacer()

                if let active = selectedSample {
                    HStack(spacing: 6) {
                        Text(active.timestamp, format: .dateTime.hour().minute().second())
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(String(format: "%.1f°C", active.temperature))
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(active.temperature <= 0 ? Color.cyan : accent)
                        if supportsFanRPM {
                            Text("\(active.fanRPM) RPM")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accent.opacity(0.12), in: Capsule())
                } else if !samples.isEmpty {
                    HStack(spacing: 8) {
                        trendBadge(title: "最低", value: String(format: "%.1f°", minTemp), tint: .cyan)
                        trendBadge(title: "均值", value: String(format: "%.1f°", avgTemp), tint: .secondary)
                        trendBadge(title: "峰值", value: String(format: "%.1f°", maxTemp), tint: CoolerTheme.evaAmber)
                    }
                }
            }

            if samples.isEmpty {
                ContentUnavailableView(
                    "暂无温度曲线",
                    systemImage: "waveform.path.ecg",
                    description: Text("连接飞智散热器后将实时绘制冷面温度变化。")
                )
                .frame(minHeight: 152, maxHeight: .infinity)
            } else {
                Chart {
                    ForEach(samples) { sample in
                        AreaMark(
                            x: .value("时间", sample.timestamp),
                            yStart: .value("基线", yLower),
                            yEnd: .value("温度", sample.temperature)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [accent.opacity(0.30), accent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("时间", sample.timestamp),
                            y: .value("温度", sample.temperature)
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [accent, minTemp <= 0 ? .cyan : accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    }

                    if let latest = samples.last, selectedSample == nil {
                        PointMark(
                            x: .value("时间", latest.timestamp),
                            y: .value("温度", latest.temperature)
                        )
                        .symbolSize(38)
                        .foregroundStyle(latest.temperature <= 0 ? Color.cyan : accent)
                    }

                    if let focus = selectedSample {
                        RuleMark(x: .value("时间", focus.timestamp))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                            .foregroundStyle(.secondary.opacity(0.65))

                        PointMark(
                            x: .value("时间", focus.timestamp),
                            y: .value("温度", focus.temperature)
                        )
                        .symbolSize(64)
                        .foregroundStyle(focus.temperature <= 0 ? Color.cyan : accent)
                        .annotation(
                            position: .top,
                            alignment: .center,
                            spacing: 6,
                            overflowResolution: AnnotationOverflowResolution(x: .fit(to: .plot), y: .fit(to: .plot))
                        ) {
                            VStack(spacing: 1) {
                                Text(String(format: "%.1f°C", focus.temperature))
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                if supportsFanRPM {
                                    Text("\(focus.fanRPM) RPM")
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(accent.opacity(0.35), lineWidth: 0.75)
                            )
                        }
                    }
                }
                .chartXScale(domain: xLower...xUpper)
                .chartYScale(domain: yLower...yUpper)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                            .foregroundStyle(Color.primary.opacity(0.1))
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text("\(Int(v.rounded()))°")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .chartXAxis(.hidden)
                .chartOverlay { proxy in
                    GeometryReader { geometry in
                        Color.clear
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let location):
                                    guard let plotAnchor = proxy.plotFrame else {
                                        if hoveredSampleID != nil { hoveredSampleID = nil }
                                        return
                                    }
                                    let plotFrame = geometry[plotAnchor]
                                    let relativeX = location.x - plotFrame.origin.x
                                    if relativeX >= 0, relativeX <= plotFrame.width,
                                       let date: Date = proxy.value(atX: relativeX),
                                       let nearest = nearestSample(to: date, in: samples) {
                                        if hoveredSampleID != nearest.id {
                                            hoveredSampleID = nearest.id
                                        }
                                    } else if hoveredSampleID != nil {
                                        hoveredSampleID = nil
                                    }
                                case .ended:
                                    if hoveredSampleID != nil {
                                        hoveredSampleID = nil
                                    }
                                }
                            }
                    }
                }
                .frame(minHeight: 152, maxHeight: .infinity)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .coolerCardSurface()
    }

    private func trendBadge(title: String, value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.primary.opacity(0.05), in: Capsule())
    }

    private func nearestSample(to date: Date, in samples: [TemperatureSample]) -> TemperatureSample? {
        samples.min {
            abs($0.timestamp.timeIntervalSince(date)) < abs($1.timestamp.timeIntervalSince(date))
        }
    }
}
