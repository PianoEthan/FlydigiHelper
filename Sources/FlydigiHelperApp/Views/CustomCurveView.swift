import Charts
import FlydigiCoolerProtocol
import SwiftUI

struct CustomCurveView: View {
    @Bindable var viewModel: CoolerViewModel
    @State private var showCurveHelp = false

    private var accent: Color { CoolerTheme.primaryAccent(for: viewModel.activeSkin) }
    private var levels: [Int] {
        CoolerProtocolCodec.normalizeCustomCurve(viewModel.state.runModeCustomLevels)
    }

    private struct CurvePoint: Identifiable {
        let index: Int
        let temp: Int
        let level: Int
        var id: Int { index }
        var tempLabel: String { "\(temp)℃" }
    }

    private var points: [CurvePoint] {
        zip(CoolerConstants.customCurveTemperatures, levels).enumerated().map { idx, pair in
            CurvePoint(index: idx, temp: pair.0, level: pair.1)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("自由变频 · 温控功率曲线")
                            .font(.headline)
                        Button {
                            showCurveHelp.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showCurveHelp) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("自由变频强度说明")
                                    .font(.headline)
                                Text("• 可开启的制冷强度随输入功率提升。")
                                Text("• 输入功率 <20W / 20W / ≥30W 时，分别最高支持开启 3档 / 6档 / 9档 强度。")
                                Text("• 为保证温控平滑，高温度节点档位不可低于低温度节点（单调递增）。")
                            }
                            .font(.caption)
                            .padding(14)
                            .frame(width: 280)
                        }
                    }
                    Text("根据冷面温度 (-12°C ~ +12°C) 精确设置 1~9 档制冷功率输出 · 当前供电上限 \(viewModel.state.powerTier.maxCustomCurveLevel) 档")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button("恢复默认曲线") {
                    viewModel.resetCustomCurve()
                }
                .buttonStyle(.bordered)
                .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)
            }

            Chart(points) { pt in
                AreaMark(
                    x: .value("温度", pt.tempLabel),
                    y: .value("档位", pt.level)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [accent.opacity(0.28), accent.opacity(0.03)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("温度", pt.tempLabel),
                    y: .value("档位", pt.level)
                )
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .foregroundStyle(accent)

                PointMark(
                    x: .value("温度", pt.tempLabel),
                    y: .value("档位", pt.level)
                )
                .symbolSize(64)
                .foregroundStyle(pt.level > viewModel.state.powerTier.maxCustomCurveLevel ? .orange : accent)
                .annotation(position: .top) {
                    Text("\(pt.level)档")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .chartYScale(domain: 0...10)
            .chartYAxis {
                AxisMarks(values: [1, 3, 6, 9]) { value in
                    AxisGridLine()
                    if let v = value.as(Int.self) {
                        AxisValueLabel("\(v)档")
                    }
                }
            }
            .frame(height: 175)
            .padding(.top, 4)

            Divider()

            VStack(spacing: 8) {
                ForEach(points) { pt in
                    HStack(spacing: 12) {
                        Text(pt.tempLabel)
                            .font(.system(.callout, design: .monospaced, weight: .medium))
                            .frame(width: 52, alignment: .trailing)

                        Slider(
                            value: Binding(
                                get: { Double(levels[pt.index]) },
                                set: { viewModel.updateCustomCurvePoint(at: pt.index, to: Int($0.rounded())) }
                            ),
                            in: 1...9,
                            step: 1
                        )
                        .tint(levels[pt.index] > viewModel.state.powerTier.maxCustomCurveLevel ? .orange : accent)
                        .disabled(!viewModel.isDeviceActive || viewModel.state.freezeModeEnabled)

                        Text("\(levels[pt.index])档")
                            .font(.system(.callout, design: .rounded, weight: .semibold))
                            .monospacedDigit()
                            .frame(width: 40, alignment: .trailing)
                            .foregroundStyle(
                                levels[pt.index] > viewModel.state.powerTier.maxCustomCurveLevel ? .orange : .primary
                            )
                    }
                }
            }
        }
        .padding(16)
        .coolerCardSurface()
    }
}
