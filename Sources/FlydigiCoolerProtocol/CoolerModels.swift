import Foundation

public enum CoolerConstants {
    public static let serviceUUIDString = "0000FFE0-0000-1000-8000-00805F9B34FB"
    public static let writeCharacteristicUUIDString = "0000FFE1-0000-1000-8000-00805F9B34FB"
    public static let readCharacteristicUUIDString = "0000FFE4-0000-1000-8000-00805F9B34FB"
    public static let writeThrottleInterval: TimeInterval = 0.035

    public static let customCurveTemperatures: [Int] = [-12, -9, -6, -3, 0, 3, 6, 9, 12]
    public static let defaultCustomCurveLevels: [Int] = [2, 2, 2, 2, 8, 8, 8, 8, 9]

    public static let knownBluetoothNames: [String] = [
        "Flydigi B9X",
        "Flydigi B8X",
        "Flydigi B7X",
        "Flydigi B7",
        "Flydigi B6X",
        "Flydigi B6",
        "Flydigi B5X",
        "Flydigi B5Pro",
        "Flydigi B5",
        "Flydigi Waspwing2 Pro"
    ]
}

public enum CoolerProtocolFamily: String, Sendable {
    /// B7, B7X, B8X, B9X: 20-byte 0x13 packet with packed runMode/ocLevel nibble and 0x20 commands.
    case modern
    /// B6, B6X: dedicated 0x13 layout and 0x21/0x22/0x23 commands with 100-based RPM.
    case b6Series
    /// B5, B5X (B5Pro): signed temperature byte, 16-bit big-endian RPM, 6-byte 0x21 / 3-byte 0x22/0x23.
    case b5Series
    /// B3 (Wasp Wing 2 Pro): fan speed slider 120..255 and basic light switch.
    case b3
}

public enum CoolerModel: String, CaseIterable, Codable, Sendable, Identifiable {
    case b9x
    case b8x
    case b7x
    case b7
    case b6x
    case b6
    case b5x
    case b5
    case b3

    public var id: String { rawValue }

    public static func fromBluetoothName(_ name: String?) -> CoolerModel? {
        guard let raw = name?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        let upper = raw.uppercased()
        if upper.contains("B9X") { return .b9x }
        if upper.contains("B8X") { return .b8x }
        if upper.contains("B7X") { return .b7x }
        if upper.contains("B7") { return .b7 }
        if upper.contains("B6X") { return .b6x }
        if upper.contains("B6") { return .b6 }
        if upper.contains("B5X") || upper.contains("B5PRO") || upper.contains("B5P") { return .b5x }
        if upper.contains("B5") { return .b5 }
        if upper.contains("WASPWING") || upper.contains("B3") { return .b3 }
        return nil
    }

    public var shortName: String {
        switch self {
        case .b9x: return "B9X"
        case .b8x: return "B8X"
        case .b7x: return "B7X"
        case .b7: return "B7"
        case .b6x: return "B6X"
        case .b6: return "B6"
        case .b5x: return "B5X"
        case .b5: return "B5"
        case .b3: return "B3"
        }
    }

    public var displayName: String {
        switch self {
        case .b9x: return "Flydigi B9X"
        case .b8x: return "Flydigi B8X"
        case .b7x: return "Flydigi B7X"
        case .b7: return "Flydigi B7"
        case .b6x: return "Flydigi B6X"
        case .b6: return "Flydigi B6"
        case .b5x: return "Flydigi B5X"
        case .b5: return "Flydigi B5"
        case .b3: return "Wasp Wing 2 Pro"
        }
    }

    public var defaultSubtitle: String {
        switch self {
        case .b9x: return "吸风强散热，智能稳控温"
        case .b8x: return "智控骤冷，革新吸风"
        case .b7x, .b7, .b6x, .b6: return "Flyoc™变频制冷技术"
        case .b5x, .b5: return "超频制冷，冰力再加50%"
        case .b3: return "悬浮散热，无级制冷"
        }
    }

    public var nonOverclockColdLevel: Int {
        switch self {
        case .b9x, .b8x: return 92
        case .b7x, .b7: return 104
        case .b6x, .b6: return 125
        case .b5x, .b5: return 115
        case .b3: return 0
        }
    }

    public var protocolFamily: CoolerProtocolFamily {
        switch self {
        case .b9x, .b8x, .b7x, .b7: return .modern
        case .b6x, .b6: return .b6Series
        case .b5x, .b5: return .b5Series
        case .b3: return .b3
        }
    }

    public var supportedRunModes: [CoolerRunMode] {
        switch self {
        case .b9x: return [.smart, .manual, .custom]
        case .b8x, .b7x, .b7: return [.smart, .manual, .experimental]
        case .b6x, .b6, .b5x, .b5: return [.smart, .manual]
        case .b3: return [.manual]
        }
    }

    public var supportsFreezeMode: Bool {
        self == .b9x || self == .b8x
    }

    public var supportsTimedShutdown: Bool {
        self == .b9x || self == .b8x
    }

    public var supportsQuickSwitch: Bool {
        self == .b9x || self == .b8x || self == .b7x || self == .b7
    }

    public var supportsColdProtection: Bool {
        self == .b9x || self == .b8x || self == .b7x || self == .b7 || self == .b6x || self == .b6
    }

    public var supportsHotSurfaceTemperature: Bool {
        supportsColdProtection
    }

    public var supportsFanRPM: Bool {
        self != .b3
    }

    public var supportsRGBEffects: Bool {
        self != .b3
    }

    public var usesModernLedProtocol: Bool {
        self == .b9x || self == .b8x || self == .b7x || self == .b6x
    }

    public var supportsExperimentalMode: Bool {
        self == .b8x || self == .b7x || self == .b7
    }

    public var experimentalTempRange: ClosedRange<Int> {
        switch self {
        case .b8x: return 1...20
        case .b7x, .b7: return 6...16
        default: return 1...20
        }
    }

    public var experimentalWindRange: ClosedRange<Int> {
        switch self {
        case .b8x: return 4000...5500
        case .b7x, .b7: return 4500...5500
        default: return 4000...5500
        }
    }

    public var experimentalColdOptions: [Int] {
        switch self {
        case .b8x: return [145, 155, 175]
        case .b7x, .b7: return [104, 149, 155, 199]
        default: return [145, 155, 175]
        }
    }

    public var smartPresets: [CoolerSmartPreset] {
        switch self {
        case .b9x:
            return [
                CoolerSmartPreset(id: "quiet", title: "静音", subtitle: "噪音控制优先 · 目标 6℃", targetTemperature: 6, windLevel: 4000, coldLevel: 92, windLevelOverclock: 4000, coldLevelOverclock: 145, requiresOverclock: false),
                CoolerSmartPreset(id: "extreme", title: "极寒", subtitle: "散热效果优先 · 目标 0℃ (需≥20W)", targetTemperature: 0, windLevel: 4000, coldLevel: 92, windLevelOverclock: 5500, coldLevelOverclock: 175, requiresOverclock: true)
            ]
        case .b8x:
            return [
                CoolerSmartPreset(id: "quiet", title: "静音", subtitle: "噪音控制优先 · 目标 6℃", targetTemperature: 6, windLevel: 4000, coldLevel: 92, windLevelOverclock: 4000, coldLevelOverclock: 145, requiresOverclock: false),
                CoolerSmartPreset(id: "extreme", title: "极寒", subtitle: "散热效果优先 · 目标 2℃ (需≥20W)", targetTemperature: 2, windLevel: 4000, coldLevel: 92, windLevelOverclock: 4500, coldLevelOverclock: 155, requiresOverclock: true)
            ]
        case .b7x, .b7:
            return [
                CoolerSmartPreset(id: "quiet", title: "静音", subtitle: "低噪均衡控温 · 目标 10℃", targetTemperature: 10, windLevel: 4500, coldLevel: 104, windLevelOverclock: 4500, coldLevelOverclock: 155, requiresOverclock: false),
                CoolerSmartPreset(id: "extreme", title: "极寒", subtitle: "高效强冷输出 · 目标 6℃", targetTemperature: 6, windLevel: 5500, coldLevel: 104, windLevelOverclock: 5500, coldLevelOverclock: 155, requiresOverclock: false)
            ]
        case .b6x, .b6:
            return [
                CoolerSmartPreset(id: "quiet", title: "静音", subtitle: "舒适低噪 · 目标 12℃", targetTemperature: 12, windLevel: 4500, coldLevel: 125, windLevelOverclock: 5000, coldLevelOverclock: 178, requiresOverclock: false),
                CoolerSmartPreset(id: "extreme", title: "强劲", subtitle: "Flyoc™ 强冷 · 目标 8℃", targetTemperature: 8, windLevel: 4500, coldLevel: 125, windLevelOverclock: 5500, coldLevelOverclock: 178, requiresOverclock: false)
            ]
        case .b5x, .b5:
            return [
                CoolerSmartPreset(id: "quiet", title: "静音", subtitle: "噪音控制优先 · 目标 18℃", targetTemperature: 18, windLevel: 77, coldLevel: 115, windLevelOverclock: 77, coldLevelOverclock: 134, requiresOverclock: false),
                CoolerSmartPreset(id: "standard", title: "标准", subtitle: "智能控温 · 目标 16℃", targetTemperature: 16, windLevel: 95, coldLevel: 115, windLevelOverclock: 95, coldLevelOverclock: 153, requiresOverclock: false),
                CoolerSmartPreset(id: "extreme", title: "极寒", subtitle: "超频智能控温 · 目标 16℃", targetTemperature: 16, windLevel: 115, coldLevel: 115, windLevelOverclock: 134, coldLevelOverclock: 173, requiresOverclock: true)
            ]
        case .b3:
            return []
        }
    }

    public var manualPresets: [CoolerManualPreset] {
        switch self {
        case .b9x, .b8x:
            return [
                CoolerManualPreset(id: "energySaving", title: "节能", subtitle: "低噪长效降温 (<20W 可用)", coldLevel: 92, windLevel: 4000, coldLevelOverclock: 145, windLevelOverclock: 4000, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "strong", title: "强劲", subtitle: "增强制冷输出 (需 ≥20W PD)", coldLevel: 92, windLevel: 4000, coldLevelOverclock: 155, windLevelOverclock: 4500, requiredPowerTier: .pd20W, requiresConfirmation: true),
                CoolerManualPreset(id: "max", title: "极强", subtitle: "满载性能释放 (需 ≥30W PD)", coldLevel: 92, windLevel: 4000, coldLevelOverclock: 175, windLevelOverclock: 5700, requiredPowerTier: .pd30WOrAbove, requiresConfirmation: true)
            ]
        case .b7x, .b7:
            return [
                CoolerManualPreset(id: "quiet", title: "标准节能", subtitle: "基础制冷 (<20W 可用)", coldLevel: 104, windLevel: 4500, coldLevelOverclock: 104, windLevelOverclock: 4500, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "standard", title: "标准", subtitle: "均衡输出 (需超频供电)", coldLevel: 104, windLevel: 5000, coldLevelOverclock: 149, windLevelOverclock: 5000, requiredPowerTier: .pd20W, requiresConfirmation: false),
                CoolerManualPreset(id: "strong", title: "强劲", subtitle: "高功率制冷 (需超频供电)", coldLevel: 104, windLevel: 5200, coldLevelOverclock: 155, windLevelOverclock: 5200, requiredPowerTier: .pd20W, requiresConfirmation: true),
                CoolerManualPreset(id: "max", title: "极强", subtitle: "满载超频输出 (需 ≥27W/30W)", coldLevel: 104, windLevel: 5500, coldLevelOverclock: 199, windLevelOverclock: 5500, requiredPowerTier: .pd30WOrAbove, requiresConfirmation: true)
            ]
        case .b6x, .b6:
            return [
                CoolerManualPreset(id: "energySaving", title: "标准固定", subtitle: "日常持续降温 (4500 RPM)", coldLevel: 178, windLevel: 4500, coldLevelOverclock: 178, windLevelOverclock: 4500, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "strong", title: "强劲固定", subtitle: "高转速散热 (5200 RPM)", coldLevel: 178, windLevel: 5200, coldLevelOverclock: 178, windLevelOverclock: 5200, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "max", title: "超频满载", subtitle: "超频最高制冷 (需解锁超频)", coldLevel: 178, windLevel: 5500, coldLevelOverclock: 200, windLevelOverclock: 5500, requiredPowerTier: .pd20W, requiresConfirmation: true)
            ]
        case .b5x, .b5:
            return [
                CoolerManualPreset(id: "energySaving", title: "低风速", subtitle: "基础静音散热", coldLevel: 115, windLevel: 57, coldLevelOverclock: 115, windLevelOverclock: 57, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "strong", title: "全速", subtitle: "标准全速散热", coldLevel: 115, windLevel: 115, coldLevelOverclock: 115, windLevelOverclock: 115, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "max", title: "超频模式", subtitle: "超频全力制冷 (需高功率供电)", coldLevel: 115, windLevel: 115, coldLevelOverclock: 173, windLevelOverclock: 134, requiredPowerTier: .pd20W, requiresConfirmation: true)
            ]
        case .b3:
            return [
                CoolerManualPreset(id: "low", title: "低风速", subtitle: "安静低转速", coldLevel: 120, windLevel: 140, coldLevelOverclock: 120, windLevelOverclock: 140, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "medium", title: "中风速", subtitle: "均衡风道冷却", coldLevel: 180, windLevel: 195, coldLevelOverclock: 180, windLevelOverclock: 195, requiredPowerTier: .under20W, requiresConfirmation: false),
                CoolerManualPreset(id: "max", title: "全速", subtitle: "255 满速散热", coldLevel: 255, windLevel: 255, coldLevelOverclock: 255, windLevelOverclock: 255, requiredPowerTier: .under20W, requiresConfirmation: false)
            ]
        }
    }

    public func availableLedTypes(for runMode: CoolerRunMode, firmwareVersion: String?) -> [CoolerLedType] {
        var types: [CoolerLedType] = []
        if supportsRGBEffects && (runMode == .smart || runMode == .experimental) {
            types.append(.smartCircle)
        }
        switch self {
        case .b9x:
            types.append(contentsOf: [
                .rainbow, .breath, .gradient, .change, .multiColorRotation,
                .throb, .alwaysOn, .rhythm, .cyberpunk, .collision, .theme
            ])
        case .b8x:
            types.append(contentsOf: [
                .rainbow, .breath, .gradient, .change, .multiColorRotation, .throb
            ])
            if let fw = firmwareVersion, !fw.isEmpty {
                if Self.compareVersion(fw, atLeast: "0.5.0") {
                    types.append(.alwaysOn)
                }
            } else {
                types.append(.alwaysOn)
            }
        case .b7x, .b6x:
            types.append(contentsOf: [.rainbow, .breath, .gradient, .change])
        case .b7, .b6, .b5x, .b5:
            types.append(contentsOf: [.rainbow, .breath, .alwaysOn])
        case .b3:
            return []
        }
        return types
    }

    public static func compareVersion(_ version: String, atLeast minimum: String) -> Bool {
        let lhs = version.split(separator: ".").compactMap { Int($0) }
        let rhs = minimum.split(separator: ".").compactMap { Int($0) }
        let count = max(lhs.count, rhs.count)
        for i in 0..<count {
            let l = i < lhs.count ? lhs[i] : 0
            let r = i < rhs.count ? rhs[i] : 0
            if l != r { return l > r }
        }
        return true
    }
}

public struct CoolerSkin: Equatable, Hashable, Sendable {
    public let model: CoolerModel
    public let ipType: Int

    public init(model: CoolerModel, ipType: Int) {
        self.model = model
        self.ipType = ipType
    }

    public var displayName: String {
        switch (model, ipType) {
        case (.b9x, 10): return "B9X 昔涟定制款"
        case (.b9x, 11): return "B9X EVA 联名款"
        case (.b8x, 3): return "B8X EVA 明日香联名款"
        case (.b8x, 4): return "B8X 丹恒·饮月定制款"
        case (.b8x, 6): return "B8X PANDAER 联名款"
        case (.b7x, 2): return "B7X 崩坏3 联名款"
        case (.b7x, 3): return "B7X EVA 初号机联名款"
        case (.b7x, 4): return "B7X 镜流定制款"
        case (.b7x, 5): return "B7X 甘雨定制款"
        case (.b6x, 1): return "B6X 航海王联名款"
        case (.b6x, 2): return "B6X 崩坏3 联名款"
        case (.b6, 9): return "B6 冰白版"
        default: return model.displayName
        }
    }

    public var subtitle: String {
        model.defaultSubtitle
    }

    public var badgeText: String {
        switch (model, ipType) {
        case (.b9x, 10): return "B9X · CYRENE"
        case (.b9x, 11): return "B9X · EVA-00"
        case (.b8x, 3): return "B8X · EVA-02"
        case (.b8x, 4): return "B8X · 饮月"
        case (.b8x, 6): return "B8X · PANDAER"
        case (.b7x, 2): return "B7X · HI3"
        case (.b7x, 3): return "B7X · EVA-01"
        case (.b7x, 4): return "B7X · 镜流"
        case (.b7x, 5): return "B7X · 甘雨"
        case (.b6x, 1): return "B6X · OP"
        case (.b6x, 2): return "B6X · HI3"
        case (.b6, 9): return "B6 · 冰白"
        default: return model.shortName
        }
    }

    public var deviceImageName: String {
        switch (model, ipType) {
        case (.b9x, 10): return "device_ic_b9x_10"
        case (.b9x, 11): return "device_ic_b9x_11"
        case (.b9x, _): return "device_ic_b9x"
        case (.b8x, 3): return "device_ic_b8x_3"
        case (.b8x, 4): return "device_ic_b8x_4"
        case (.b8x, 6): return "device_ic_b8x_6"
        case (.b8x, _): return "device_ic_b8x"
        case (.b7x, 2): return "device_ic_b7x_2"
        case (.b7x, 3): return "device_ic_b7x_3"
        case (.b7x, 4): return "device_ic_b7x_4"
        case (.b7x, 5): return "device_ic_b7x_5"
        case (.b7x, _): return "device_ic_b7x"
        case (.b7, _): return "device_ic_b7"
        case (.b6x, 1): return "device_ic_b6x_1"
        case (.b6x, 2): return "device_ic_b6x_2"
        case (.b6x, _): return "device_ic_b6x"
        case (.b6, 9): return "device_ic_b6_9"
        case (.b6, _): return "device_ic_b6"
        case (.b5x, _): return "device_ic_b5p"
        case (.b5, _): return "device_ic_b5"
        case (.b3, _): return "device_ic_b3"
        }
    }

    public var artworkImageName: String? {
        switch (model, ipType) {
        case (.b9x, 10): return "device_bg_b9x_10"
        case (.b9x, 11): return "device_bg_b9x_11_alpha"
        case (.b8x, 3): return "device_bg_b8x_3"
        case (.b8x, 4): return "device_bg_b8x_4"
        case (.b8x, 6): return "device_bg_b8x_6"
        case (.b7x, 2): return "device_bg_b7x_2"
        case (.b7x, 3): return "device_bg_b7x_3"
        case (.b7x, 4): return "device_bg_b7x_4"
        case (.b7x, 5): return "device_bg_b7x_5"
        case (.b6x, 1): return "device_bg_b6x_1"
        case (.b6x, 2): return "device_bg_b6x_2"
        default: return nil
        }
    }

    public var turnOnGuideImageNames: (String, String) {
        switch model {
        case .b8x:
            return ("device_situation_turn_on_b8x_1", "device_situation_turn_on_b8x_2")
        case .b7x, .b7:
            return ("device_situation_turn_on_b7x_1", "device_situation_turn_on_b7x_2")
        case .b6x, .b6:
            return ("device_situation_turn_on_b6x_1", "device_situation_turn_on_b6x_2")
        default:
            return ("device_situation_turn_on_b9x_1", "device_situation_turn_on_b9x_2")
        }
    }
}

public enum CoolerPowerTier: Int, Codable, Sendable {
    case under20W = 0
    case pd20W = 1
    case pd30WOrAbove = 2

    public var label: String {
        switch self {
        case .under20W: return "<20W 供电"
        case .pd20W: return "20W PD"
        case .pd30WOrAbove: return "≥30W PD"
        }
    }

    public var maxCustomCurveLevel: Int {
        switch self {
        case .under20W: return 3
        case .pd20W: return 6
        case .pd30WOrAbove: return 9
        }
    }

    public var supportsOverclock: Bool {
        self != .under20W
    }

    public var supportsMaxAndFreeze: Bool {
        self == .pd30WOrAbove
    }
}

public enum CoolerRunMode: Int, CaseIterable, Codable, Sendable, Identifiable {
    case smart = 0
    case manual = 1
    case experimental = 3
    case custom = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .smart: return "智能变频"
        case .manual: return "固定功率"
        case .experimental: return "专家模式"
        case .custom: return "自由变频"
        }
    }

    public var description: String {
        switch self {
        case .smart: return "自动超频或低频工作，智能控温防冷凝"
        case .manual: return "无论设备是否发热，都以固定功率持续降温"
        case .experimental: return "自定义目标温度与风扇转速上限"
        case .custom: return "根据冷面温度自定义 9 段温控功率曲线"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .smart: return "sparkles"
        case .manual: return "bolt.fill"
        case .experimental: return "slider.horizontal.3"
        case .custom: return "chart.xyaxis.line"
        }
    }
}

public struct CoolerSmartPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let targetTemperature: Int
    public let windLevel: Int
    public let coldLevel: Int
    public let windLevelOverclock: Int
    public let coldLevelOverclock: Int
    public let requiresOverclock: Bool
}

public struct CoolerManualPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let coldLevel: Int
    public let windLevel: Int
    public let coldLevelOverclock: Int
    public let windLevelOverclock: Int
    public let requiredPowerTier: CoolerPowerTier
    public let requiresConfirmation: Bool
}

public enum CoolerCoolingStrength: String, Sendable {
    case low = "弱"
    case medium = "中"
    case strong = "强"
    case extreme = "极强"

    public static func from(coldRunLevel: Int) -> CoolerCoolingStrength {
        if coldRunLevel < 145 { return .low }
        if coldRunLevel < 155 { return .medium }
        if coldRunLevel < 175 { return .strong }
        return .extreme
    }
}

public enum CoolerLedType: Int, CaseIterable, Codable, Sendable, Identifiable {
    case smartCircle = 12
    case rainbow = 3
    case breath = 5
    case gradient = 6
    case change = 4
    case multiColorRotation = 16
    case throb = 17
    case alwaysOn = 11
    case rhythm = 19
    case cyberpunk = 20
    case collision = 21
    case theme = 22

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .smartCircle: return "变频旋转"
        case .rainbow: return "流光"
        case .breath: return "呼吸"
        case .gradient: return "渐变"
        case .change: return "切换"
        case .multiColorRotation: return "多色旋转"
        case .throb: return "跳动"
        case .alwaysOn: return "常亮"
        case .rhythm: return "律动"
        case .cyberpunk: return "赛博朋克"
        case .collision: return "碰撞"
        case .theme: return "主题灯效"
        }
    }

    /// Official period values mapped to [Slow, Medium, Fast] slider indices (0, 1, 2).
    public func speedPeriods(for model: CoolerModel) -> [UInt8]? {
        if model.usesModernLedProtocol {
            switch self {
            case .change, .breath, .multiColorRotation: return [3, 5, 8]
            case .rainbow: return [6, 4, 2]
            case .gradient: return [6, 8, 10]
            case .collision: return [8, 5, 3]
            default: return nil
            }
        } else {
            switch self {
            case .rainbow: return [10, 7, 4]
            case .breath: return [2, 3, 4]
            default: return nil
            }
        }
    }

    public var speedPeriods: [UInt8]? {
        speedPeriods(for: .b9x)
    }

    public var supportsSpeed: Bool {
        speedPeriods != nil
    }

    public var supportsCustomColors: Bool {
        switch self {
        case .rainbow, .smartCircle, .cyberpunk, .theme:
            return false
        default:
            return true
        }
    }

    public var isSingleColorOnly: Bool {
        switch self {
        case .throb, .alwaysOn, .rhythm:
            return true
        default:
            return false
        }
    }

    public var maxColorCount: Int {
        switch self {
        case .throb, .alwaysOn, .rhythm: return 1
        case .multiColorRotation: return 3
        case .breath, .gradient, .change, .collision: return 8
        default: return 0
        }
    }

    public var minColorCount: Int {
        isSingleColorOnly ? 1 : (supportsCustomColors ? 2 : 0)
    }

    public var supportsBrightness: Bool {
        self != .smartCircle && self != .cyberpunk && self != .theme
    }

    public var supportsRhythmColorfulToggle: Bool {
        self == .rhythm
    }
}

public struct CoolerRGBColor: Codable, Equatable, Hashable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }

    public init(hex: UInt32) {
        self.r = UInt8((hex >> 16) & 0xFF)
        self.g = UInt8((hex >> 8) & 0xFF)
        self.b = UInt8(hex & 0xFF)
    }

    public var hexString: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }
}

public struct CoolerLedData: Codable, Equatable, Sendable {
    public var ledType: CoolerLedType
    public var period: UInt8
    public var colors: [CoolerRGBColor]
    public var brightness: UInt8
    public var isColorful: Bool

    public init(
        ledType: CoolerLedType = .alwaysOn,
        period: UInt8 = 5,
        colors: [CoolerRGBColor] = CoolerRGBColor.defaultPalette,
        brightness: UInt8 = 80,
        isColorful: Bool = false
    ) {
        self.ledType = ledType
        self.period = period
        self.colors = colors
        self.brightness = brightness
        self.isColorful = isColorful
    }
}

public extension CoolerRGBColor {
    static let defaultPalette: [CoolerRGBColor] = [
        CoolerRGBColor(hex: 0xFF0000),
        CoolerRGBColor(hex: 0xFF6A00),
        CoolerRGBColor(hex: 0xFFFF00),
        CoolerRGBColor(hex: 0x00FF00),
        CoolerRGBColor(hex: 0x00FFFF),
        CoolerRGBColor(hex: 0x0000FF),
        CoolerRGBColor(hex: 0x9A00FF),
        CoolerRGBColor(hex: 0xFF0080)
    ]

    static let defaultRotationPalette: [CoolerRGBColor] = [
        CoolerRGBColor(hex: 0xFF0000),
        CoolerRGBColor(hex: 0xFF6A00),
        CoolerRGBColor(hex: 0xFFFF00)
    ]

    static let evaReiPalette: [CoolerRGBColor] = [
        CoolerRGBColor(hex: 0x4FC3F7),
        CoolerRGBColor(hex: 0xFFFFFF),
        CoolerRGBColor(hex: 0xFF6D00)
    ]

    static let evaAsukaPalette: [CoolerRGBColor] = [
        CoolerRGBColor(hex: 0xFF3B1F),
        CoolerRGBColor(hex: 0xFFE01C),
        CoolerRGBColor(hex: 0xFF7A00)
    ]

    static let evaUnit01Palette: [CoolerRGBColor] = [
        CoolerRGBColor(hex: 0x9C27B0),
        CoolerRGBColor(hex: 0x39E65B),
        CoolerRGBColor(hex: 0xC084FC)
    ]
}

public enum CoolerTimedShutdownMode: Int, CaseIterable, Codable, Sendable, Identifiable {
    case once = 0
    case repeatEveryTime = 1

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .once: return "仅本次"
        case .repeatEveryTime: return "重复"
        }
    }
}

public struct CoolerDeviceState: Equatable, Sendable {
    public var model: CoolerModel
    public var deviceName: String
    public var peripheralIdentifier: String?
    public var macAddress: String?
    public var uuidString: String?
    public var firmwareVersion: String?
    public var rssi: Int?

    public var ipTypeRaw: Int
    public var runMode: CoolerRunMode
    public var quickSwitchRunMode: CoolerRunMode?
    public var overClockUsableLevel: Int
    public var overClockUsable: Bool
    public var modeCustomFlag: Bool

    public var coldLevel: Int
    public var windLevel: Int
    public var coldLevelOverclock: Int
    public var windLevelOverclock: Int
    public var targetTemperature: Int

    public var temperatureInteger: Int
    public var temperatureDecimal: Int
    public var hotSurfaceTemperature: Int
    public var coldRunLevel: Int
    public var windRunLevel: Int
    public var fanRPM: Int

    public var lightState: Bool
    public var ledTypeRaw: Int
    public var ledData: CoolerLedData?

    public var coldProtectionSettingEnabled: Bool
    public var hotProtectionTriggered: Bool
    public var coldProtectionTriggered: Bool

    public var runningInMaxLevel: Bool
    public var freezeModeEnabled: Bool

    public var timedShutdownMode: CoolerTimedShutdownMode
    public var timedShutdownRunning: Bool
    public var timedCountdownInSeconds: Bool
    public var timedShutdownMinutes: Int
    public var timeCountdown: Int

    public var runModeCustomLevels: [Int]
    public var isExperimentalRunModeOn: Bool
    public var experimentalRunModeValue: Int?
    public var tempHistoryBytes: [Int8]

    public init(
        model: CoolerModel = .b9x,
        deviceName: String = "Flydigi B9X",
        peripheralIdentifier: String? = nil,
        macAddress: String? = nil,
        uuidString: String? = nil,
        firmwareVersion: String? = nil,
        rssi: Int? = nil,
        ipTypeRaw: Int = 11,
        runMode: CoolerRunMode = .smart,
        quickSwitchRunMode: CoolerRunMode? = .manual,
        overClockUsableLevel: Int = 2,
        overClockUsable: Bool = true,
        modeCustomFlag: Bool = false,
        coldLevel: Int = 92,
        windLevel: Int = 4000,
        coldLevelOverclock: Int = 145,
        windLevelOverclock: Int = 4000,
        targetTemperature: Int = 0,
        temperatureInteger: Int = 0,
        temperatureDecimal: Int = 0,
        hotSurfaceTemperature: Int = 0,
        coldRunLevel: Int = 0,
        windRunLevel: Int = 0,
        fanRPM: Int = 0,
        lightState: Bool = false,
        ledTypeRaw: Int = CoolerLedType.rainbow.rawValue,
        ledData: CoolerLedData? = nil,
        coldProtectionSettingEnabled: Bool = true,
        hotProtectionTriggered: Bool = false,
        coldProtectionTriggered: Bool = false,
        runningInMaxLevel: Bool = false,
        freezeModeEnabled: Bool = false,
        timedShutdownMode: CoolerTimedShutdownMode = .once,
        timedShutdownRunning: Bool = false,
        timedCountdownInSeconds: Bool = false,
        timedShutdownMinutes: Int = 60,
        timeCountdown: Int = 0,
        runModeCustomLevels: [Int] = CoolerConstants.defaultCustomCurveLevels,
        isExperimentalRunModeOn: Bool = false,
        experimentalRunModeValue: Int? = nil,
        tempHistoryBytes: [Int8] = []
    ) {
        self.model = model
        self.deviceName = deviceName
        self.peripheralIdentifier = peripheralIdentifier
        self.macAddress = macAddress
        self.uuidString = uuidString
        self.firmwareVersion = firmwareVersion
        self.rssi = rssi
        self.ipTypeRaw = ipTypeRaw
        self.runMode = runMode
        self.quickSwitchRunMode = quickSwitchRunMode
        self.overClockUsableLevel = overClockUsableLevel
        self.overClockUsable = overClockUsable
        self.modeCustomFlag = modeCustomFlag
        self.coldLevel = coldLevel
        self.windLevel = windLevel
        self.coldLevelOverclock = coldLevelOverclock
        self.windLevelOverclock = windLevelOverclock
        self.targetTemperature = targetTemperature
        self.temperatureInteger = temperatureInteger
        self.temperatureDecimal = temperatureDecimal
        self.hotSurfaceTemperature = hotSurfaceTemperature
        self.coldRunLevel = coldRunLevel
        self.windRunLevel = windRunLevel
        self.fanRPM = fanRPM
        self.lightState = lightState
        self.ledTypeRaw = ledTypeRaw
        self.ledData = ledData
        self.coldProtectionSettingEnabled = coldProtectionSettingEnabled
        self.hotProtectionTriggered = hotProtectionTriggered
        self.coldProtectionTriggered = coldProtectionTriggered
        self.runningInMaxLevel = runningInMaxLevel
        self.freezeModeEnabled = freezeModeEnabled
        self.timedShutdownMode = timedShutdownMode
        self.timedShutdownRunning = timedShutdownRunning
        self.timedCountdownInSeconds = timedCountdownInSeconds
        self.timedShutdownMinutes = timedShutdownMinutes
        self.timeCountdown = timeCountdown
        self.runModeCustomLevels = runModeCustomLevels
        self.isExperimentalRunModeOn = isExperimentalRunModeOn
        self.experimentalRunModeValue = experimentalRunModeValue
        self.tempHistoryBytes = tempHistoryBytes
    }

    public var temperatureCelsius: Double {
        if temperatureInteger < 0 {
            return Double(temperatureInteger) - Double(temperatureDecimal) / 10.0
        }
        return Double(temperatureInteger) + Double(temperatureDecimal) / 10.0
    }

    public var formattedTemperature: String {
        if model == .b3 {
            return "\(temperatureInteger)"
        }
        return "\(temperatureInteger).\(temperatureDecimal)"
    }

    public var skin: CoolerSkin {
        CoolerSkin(model: model, ipType: ipTypeRaw)
    }

    public var powerTier: CoolerPowerTier {
        if model.protocolFamily == .modern {
            return CoolerPowerTier(rawValue: overClockUsableLevel) ?? (overClockUsable ? .pd20W : .under20W)
        }
        return overClockUsable ? .pd20W : .under20W
    }

    public var coolingStrength: CoolerCoolingStrength {
        CoolerCoolingStrength.from(coldRunLevel: coldRunLevel)
    }

    public var ledType: CoolerLedType? {
        CoolerLedType(rawValue: ledTypeRaw)
    }

    public var activeSmartPreset: CoolerSmartPreset? {
        guard runMode == .smart else { return nil }
        let presets = model.smartPresets
        if let exact = presets.first(where: {
            $0.targetTemperature == targetTemperature &&
                ($0.windLevel == windLevel || $0.windLevelOverclock == windLevelOverclock)
        }) {
            return exact
        }
        if let tempMatch = presets.first(where: { $0.targetTemperature == targetTemperature }) {
            return tempMatch
        }
        return presets.first
    }

    public var activeManualPreset: CoolerManualPreset? {
        guard runMode == .manual else { return nil }
        let presets = model.manualPresets
        if model.protocolFamily == .b6Series {
            if coldLevelOverclock >= 200 {
                return presets.last
            }
            return presets.min(by: { abs($0.windLevelOverclock - windLevel) < abs($1.windLevelOverclock - windLevel) })
        }
        if model.protocolFamily == .b5Series {
            if coldLevelOverclock >= 170 { return presets.last }
            return windLevel <= 80 ? presets.first : presets.dropFirst().first
        }
        if model == .b3 {
            if windLevel >= 220 { return presets.last }
            if windLevel >= 165 { return presets.dropFirst().first }
            return presets.first
        }
        if let exact = presets.first(where: { $0.coldLevelOverclock == coldLevelOverclock }) {
            return exact
        }
        return presets.first
    }

    public var formattedCountdown: String? {
        guard model.supportsTimedShutdown, timedShutdownRunning else { return nil }
        if timedCountdownInSeconds {
            return "\(timeCountdown % 60)秒"
        }
        let hours = timeCountdown / 60
        let minutes = timeCountdown % 60
        if hours > 0 {
            return "\(hours)小时\(minutes)分钟"
        }
        return "\(minutes)分钟"
    }
}
