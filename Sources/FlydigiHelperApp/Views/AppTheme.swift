import AppKit
import FlydigiCoolerProtocol
import SwiftUI

public enum CoolerTheme {
    public static let reiIceBlue = Color(red: 0.31, green: 0.76, blue: 0.97)
    public static let reiCobalt = Color(red: 0.15, green: 0.45, blue: 0.92)
    public static let evaAmber = Color(red: 1.00, green: 0.45, blue: 0.12)
    public static let cryoMint = Color(red: 0.18, green: 0.84, blue: 0.72)

    public static func primaryAccent(for skin: CoolerSkin) -> Color {
        switch (skin.model, skin.ipType) {
        case (.b9x, 11): return reiIceBlue
        case (.b9x, 10): return Color(red: 0.72, green: 0.52, blue: 0.96)
        case (.b8x, 3): return Color(red: 0.96, green: 0.34, blue: 0.24)
        case (.b7x, 3): return Color(red: 0.66, green: 0.38, blue: 0.98)
        case (.b8x, 4): return Color(red: 0.24, green: 0.82, blue: 0.78)
        case (.b8x, 6): return Color(red: 0.36, green: 0.68, blue: 1.00)
        case (.b7x, 4), (.b7x, 5): return reiIceBlue
        case (.b6x, 1): return Color(red: 0.95, green: 0.55, blue: 0.20)
        case (.b6x, 2), (.b7x, 2): return Color(red: 0.74, green: 0.48, blue: 0.98)
        default: return Color.accentColor
        }
    }

    public static func secondaryAccent(for skin: CoolerSkin) -> Color {
        switch (skin.model, skin.ipType) {
        case (.b9x, 11): return evaAmber
        case (.b9x, 10): return Color(red: 0.95, green: 0.56, blue: 0.80)
        case (.b8x, 3): return Color(red: 1.00, green: 0.64, blue: 0.18)
        case (.b7x, 3): return Color(red: 0.30, green: 0.90, blue: 0.45)
        case (.b8x, 4): return Color(red: 0.94, green: 0.78, blue: 0.36)
        case (.b6x, 1): return Color(red: 0.25, green: 0.72, blue: 0.98)
        default: return cryoMint
        }
    }

    /// Official preview colors per LED mode & cooler skin.
    public static func effectiveLedColors(for ledData: CoolerLedData?, skin: CoolerSkin) -> [Color] {
        guard let ledData else {
            return [primaryAccent(for: skin), secondaryAccent(for: skin), primaryAccent(for: skin)]
        }

        switch ledData.ledType {
        case .theme:
            switch (skin.model, skin.ipType) {
            case (.b9x, 11):
                let iceLight = Color(red: 0.72, green: 0.91, blue: 1.00)
                let reiHair = Color(red: 0.53, green: 0.82, blue: 1.00)
                let iceDeep = Color(red: 0.36, green: 0.70, blue: 0.98)
                return [reiHair, iceLight, iceDeep, reiHair]
            case (.b9x, 10):
                let lavender = Color(red: 0.78, green: 0.62, blue: 0.98)
                let rose = Color(red: 0.96, green: 0.64, blue: 0.85)
                return [lavender, rose, Color(red: 0.64, green: 0.50, blue: 0.94), lavender]
            default:
                let p = primaryAccent(for: skin)
                let s = secondaryAccent(for: skin)
                return [p, s, p]
            }
        case .rainbow, .smartCircle:
            return [.cyan, .blue, .purple, .pink, .orange, .yellow, .mint, .cyan]
        case .cyberpunk:
            let neonCyan = Color(red: 0.00, green: 0.92, blue: 1.00)
            let neonViolet = Color(red: 0.62, green: 0.24, blue: 1.00)
            let neonMagenta = Color(red: 1.00, green: 0.18, blue: 0.66)
            return [neonCyan, neonViolet, neonMagenta, neonCyan]
        case .rhythm where ledData.isColorful:
            return [.cyan, .purple, .pink, .orange, .mint, .cyan]
        default:
            if ledData.ledType.isSingleColorOnly, let first = ledData.colors.first {
                let c = first.swiftUIColor
                return [c, c.opacity(0.72), c]
            } else if ledData.colors.count >= 2 {
                return ledData.colors.map(\.swiftUIColor) + [ledData.colors[0].swiftUIColor]
            } else if let first = ledData.colors.first {
                let c = first.swiftUIColor
                return [c, c.opacity(0.72), c]
            }
            return [primaryAccent(for: skin), cryoMint, primaryAccent(for: skin)]
        }
    }
}

/// Hardware-accelerated soft diffused RGB backlight behind the cooler unit.
struct CoolerAmbientPreview: View {
    let skin: CoolerSkin
    let ledData: CoolerLedData?
    let isLit: Bool
    let size: CGFloat

    fileprivate enum GlowMotion: Equatable {
        case steady
        case rotate(duration: Double)
        case pulse(duration: Double, minOpacity: Double)
    }

    private var colors: [Color] {
        CoolerTheme.effectiveLedColors(for: ledData, skin: skin)
    }

    private var brightnessFactor: Double {
        guard isLit else { return 0 }
        let b = Double(ledData?.brightness ?? 80)
        return max(0.35, min(1.0, b / 100.0))
    }

    private var motion: GlowMotion {
        guard isLit else { return .steady }
        guard let type = ledData?.ledType else {
            // B3 / basic LED models have steady on/off state without 0x51 packet
            return skin.model.supportsRGBEffects ? .steady : .steady
        }
        switch type {
        case .theme:
            return .pulse(duration: 1.55, minOpacity: 0.22)
        case .throb, .rhythm:
            return .pulse(duration: 0.85, minOpacity: 0.24)
        case .breath:
            return .pulse(duration: 1.85, minOpacity: 0.24)
        case .smartCircle, .rainbow, .multiColorRotation, .gradient, .cyberpunk, .change, .collision:
            return .rotate(duration: 6.5)
        case .alwaysOn:
            return .steady
        }
    }

    var body: some View {
        ZStack {
            if isLit {
                AnimatedBacklightGlow(
                    colors: colors,
                    size: size,
                    maxOpacity: 0.85 * brightnessFactor,
                    motion: motion
                )
                .id(ledData?.ledType.rawValue ?? -1)
            }

            if let deviceImage = BundledAsset.swiftUIImage(named: skin.deviceImageName) {
                deviceImage
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.86, height: size * 0.86)
                    .shadow(color: .black.opacity(0.24), radius: 6, y: 2)
            } else {
                Image(systemName: "fan.blades.fill")
                    .font(.system(size: size * 0.45))
                    .foregroundStyle(CoolerTheme.primaryAccent(for: skin))
            }
        }
        .frame(width: size, height: size)
    }
}

/// Pre-rendered soft blurred aura disc cached via `.drawingGroup()`, driven purely by CoreAnimation transforms.
private struct AnimatedBacklightGlow: View {
    let colors: [Color]
    let size: CGFloat
    let maxOpacity: Double
    let motion: CoolerAmbientPreview.GlowMotion

    @State private var spun = false
    @State private var dimmed = false

    private var staticBlurredGlow: some View {
        let box = size * 1.16
        return ZStack {
            Circle()
                .fill(AngularGradient(colors: colors, center: .center))
                .mask(
                    RadialGradient(
                        colors: [.white, .white.opacity(0.68), .white.opacity(0.18), .clear],
                        center: .center,
                        startRadius: size * 0.28,
                        endRadius: size * 0.56
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            (colors.first ?? .cyan).opacity(0.65),
                            (colors.dropFirst().first ?? colors.first ?? .cyan).opacity(0.25),
                            .clear
                        ],
                        center: .center,
                        startRadius: size * 0.24,
                        endRadius: size * 0.54
                    )
                )
        }
        .frame(width: box, height: box)
        .clipShape(Circle())
        .drawingGroup()
    }

    var body: some View {
        let currentOpacity: Double = {
            if case .pulse(_, let minOpacity) = motion, dimmed {
                return minOpacity * maxOpacity
            }
            return maxOpacity
        }()

        let currentScale: CGFloat = {
            if case .pulse = motion {
                return dimmed ? 0.86 : 1.06
            }
            return 1.0
        }()

        staticBlurredGlow
            .opacity(currentOpacity)
            .scaleEffect(currentScale)
            .rotationEffect(.degrees(spun ? 360 : 0))
            .allowsHitTesting(false)
            .onAppear {
                spun = false
                dimmed = false
                switch motion {
                case .steady:
                    break
                case .rotate(let duration):
                    withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                        spun = true
                    }
                case .pulse(let duration, _):
                    withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                        dimmed = true
                    }
                }
            }
    }
}

private final class BundleFinderToken {}

@MainActor
public enum BundledAsset {
    private static var cache: [String: NSImage] = [:]

    private static let resourceBundles: [Bundle] = {
        let bundleName = "FlydigiHelper_FlydigiHelperApp.bundle"
        let candidates: [URL?] = [
            // Packaged macOS .app (Contents/Resources/<bundle>)
            Bundle.main.resourceURL?.appendingPathComponent(bundleName),
            // SwiftPM executable binary directory (.build/.../<bundle>)
            Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent(bundleName),
            Bundle.main.bundleURL.appendingPathComponent(bundleName),
            Bundle(for: BundleFinderToken.self).resourceURL?.appendingPathComponent(bundleName),
            Bundle(for: BundleFinderToken.self).bundleURL.deletingLastPathComponent().appendingPathComponent(bundleName)
        ]

        var resolved = candidates.compactMap { $0 }.compactMap { Bundle(url: $0) }
        resolved.append(Bundle.main)
        return resolved
    }()

    public static func nsImage(named name: String) -> NSImage? {
        if let cached = cache[name] {
            return cached
        }
        for bundle in resourceBundles {
            if let url = bundle.url(forResource: name, withExtension: "png"),
               let img = NSImage(contentsOf: url) {
                cache[name] = img
                return img
            }
        }
        return nil
    }

    public static func swiftUIImage(named name: String) -> Image? {
        guard let img = nsImage(named: name) else { return nil }
        return Image(nsImage: img)
    }
}

extension View {
    /// Lightweight macOS Sequoia card surface avoiding live NSVisualEffectView backdrop blur overhead.
    func coolerCardSurface(cornerRadius: CGFloat = 14, borderColor: Color = Color.primary.opacity(0.08), lineWidth: CGFloat = 1) -> some View {
        self
            .background(
                Color(nsColor: .controlBackgroundColor).opacity(0.72),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: lineWidth)
            )
    }
}

public extension CoolerRGBColor {
    var swiftUIColor: Color {
        Color(
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0
        )
    }

    init(color: Color) {
        let nsColor = NSColor(color).usingColorSpace(.sRGB) ?? .white
        self.init(
            r: UInt8(clamping: Int((nsColor.redComponent * 255).rounded())),
            g: UInt8(clamping: Int((nsColor.greenComponent * 255).rounded())),
            b: UInt8(clamping: Int((nsColor.blueComponent * 255).rounded()))
        )
    }
}
