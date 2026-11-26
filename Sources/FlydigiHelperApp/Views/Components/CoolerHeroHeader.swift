import FlydigiCoolerProtocol
import SwiftUI

struct CoolerHeroHeader: View {
    let viewModel: CoolerViewModel

    private var skin: CoolerSkin { viewModel.activeSkin }
    private var accent: Color { CoolerTheme.primaryAccent(for: skin) }
    private var secondary: Color { CoolerTheme.secondaryAccent(for: skin) }

    private var shouldShowAmbientGlow: Bool {
        guard viewModel.isDeviceActive && viewModel.state.lightState else { return false }
        return !viewModel.state.model.supportsRGBEffects || viewModel.state.ledData != nil
    }

    var body: some View {
        HStack(spacing: 20) {
            CoolerAmbientPreview(
                skin: skin,
                ledData: viewModel.state.ledData,
                isLit: shouldShowAmbientGlow,
                size: 126
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(skin.badgeText)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accent.opacity(0.18), in: Capsule())
                        .foregroundStyle(accent)

                    connectionBadge
                }

                Text(skin.displayName)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(skin.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if viewModel.isDeviceActive {
                    HStack(spacing: 16) {
                        Label(viewModel.state.runMode.title, systemImage: viewModel.state.runMode.sfSymbol)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(accent)

                        if viewModel.state.freezeModeEnabled {
                            Label("结冰体验中", systemImage: "snowflake")
                                .font(.callout.weight(.semibold))
                                .foregroundStyle(.cyan)
                        }

                        if let countdown = viewModel.state.formattedCountdown {
                            Label("定时关机 \(countdown)", systemImage: "timer")
                                .font(.callout)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.top, 2)
                } else {
                    Button {
                        viewModel.isScannerPresented = true
                        viewModel.bluetooth.startScan()
                    } label: {
                        Label("搜索并连接飞智散热器", systemImage: "dot.radiowaves.left.and.right")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                    .padding(.top, 4)
                }
            }

            Spacer(minLength: skin.artworkImageName != nil ? 96 : 16)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, minHeight: 176, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            if let artworkName = skin.artworkImageName,
               let artwork = BundledAsset.swiftUIImage(named: artworkName) {
                artwork
                    .resizable()
                    .scaledToFit()
                    .frame(height: 176)
                    .opacity(skin.model == .b9x && skin.ipType == 11 ? 0.94 : 0.80)
                    .padding(.trailing, 24)
                    .allowsHitTesting(false)
            }
        }
        .background {
            ZStack {
                Color(nsColor: .controlBackgroundColor).opacity(0.76)
                LinearGradient(
                    colors: [
                        accent.opacity(0.14),
                        Color.clear,
                        secondary.opacity(0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(accent.opacity(0.24), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var connectionBadge: some View {
        if viewModel.bluetooth.isConnected {
            Label("已连接", systemImage: "checkmark.circle.fill")
                .font(.caption.weight(.medium))
                .foregroundStyle(.green)
        } else if case .connecting = viewModel.bluetooth.phase {
            Label("连接中...", systemImage: "arrow.triangle.2.circlepath")
                .font(.caption.weight(.medium))
                .foregroundStyle(.blue)
        } else {
            Label("未连接", systemImage: "circle.dotted")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}
