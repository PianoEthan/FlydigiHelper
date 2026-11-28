import FlydigiCoolerProtocol
import Foundation
import ServiceManagement
import SwiftUI

public struct TemperatureSample: Identifiable, Equatable, Sendable {
    public let id = UUID()
    public let timestamp: Date
    public let temperature: Double
    public let fanRPM: Int
}

public enum MenuBarDisplayStyle: String, CaseIterable, Identifiable {
    case tempAndRPM = "temp_rpm"
    case tempOnly = "temp"
    case iconOnly = "icon"
    case hidden = "hidden"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .tempAndRPM: return "图标 + 温度 + 转速"
        case .tempOnly: return "图标 + 温度"
        case .iconOnly: return "仅显示图标"
        case .hidden: return "关闭显示"
        }
    }
}

public enum AppearanceOverride: String, CaseIterable, Identifiable {
    case auto = "auto"
    case b9xEva = "b9x_11"
    case b9xCyrene = "b9x_10"
    case b9xStandard = "b9x_0"
    case b8xStandard = "b8x_0"
    case b8xEva = "b8x_3"
    case b8xDanheng = "b8x_4"
    case b8xPandaer = "b8x_6"
    case b7xStandard = "b7x_0"
    case b7xHI3 = "b7x_2"
    case b7xEva = "b7x_3"
    case b7xJingliu = "b7x_4"
    case b7xGanyu = "b7x_5"
    case b7Standard = "b7_0"
    case b6xStandard = "b6x_0"
    case b6xOnePiece = "b6x_1"
    case b6xHI3 = "b6x_2"
    case b6Standard = "b6_0"
    case b6White = "b6_9"
    case b5xStandard = "b5x_0"
    case b5Standard = "b5_0"
    case b3Standard = "b3_0"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .auto: return "自动识别硬件"
        case .b9xEva: return "B9X · EVA 联名款 (零号机)"
        case .b9xCyrene: return "B9X · 昔涟定制款"
        case .b9xStandard: return "B9X · 标准版"
        case .b8xStandard: return "B8X · 标准版"
        case .b8xEva: return "B8X · EVA 联名款 (二号机)"
        case .b8xDanheng: return "B8X · 丹恒·饮月定制款"
        case .b8xPandaer: return "B8X · PANDAER 联名款"
        case .b7xStandard: return "B7X · 标准版"
        case .b7xHI3: return "B7X · 崩坏3定制款"
        case .b7xEva: return "B7X · EVA 联名款 (初号机)"
        case .b7xJingliu: return "B7X · 镜流定制款"
        case .b7xGanyu: return "B7X · 甘雨定制款"
        case .b7Standard: return "B7 · 标准版"
        case .b6xStandard: return "B6X · 标准版"
        case .b6xOnePiece: return "B6X · 航海王联名款"
        case .b6xHI3: return "B6X · 崩坏3定制款"
        case .b6Standard: return "B6 · 标准版"
        case .b6White: return "B6 · 冰白版"
        case .b5xStandard: return "B5X · 标准版"
        case .b5Standard: return "B5 · 标准版"
        case .b3Standard: return "Wasp Wing 2 Pro (B3)"
        }
    }

    public var resolvedSkin: CoolerSkin? {
        switch self {
        case .auto: return nil
        case .b9xEva: return CoolerSkin(model: .b9x, ipType: 11)
        case .b9xCyrene: return CoolerSkin(model: .b9x, ipType: 10)
        case .b9xStandard: return CoolerSkin(model: .b9x, ipType: 0)
        case .b8xStandard: return CoolerSkin(model: .b8x, ipType: 0)
        case .b8xEva: return CoolerSkin(model: .b8x, ipType: 3)
        case .b8xDanheng: return CoolerSkin(model: .b8x, ipType: 4)
        case .b8xPandaer: return CoolerSkin(model: .b8x, ipType: 6)
        case .b7xStandard: return CoolerSkin(model: .b7x, ipType: 0)
        case .b7xHI3: return CoolerSkin(model: .b7x, ipType: 2)
        case .b7xEva: return CoolerSkin(model: .b7x, ipType: 3)
        case .b7xJingliu: return CoolerSkin(model: .b7x, ipType: 4)
        case .b7xGanyu: return CoolerSkin(model: .b7x, ipType: 5)
        case .b7Standard: return CoolerSkin(model: .b7, ipType: 0)
        case .b6xStandard: return CoolerSkin(model: .b6x, ipType: 0)
        case .b6xOnePiece: return CoolerSkin(model: .b6x, ipType: 1)
        case .b6xHI3: return CoolerSkin(model: .b6x, ipType: 2)
        case .b6Standard: return CoolerSkin(model: .b6, ipType: 0)
        case .b6White: return CoolerSkin(model: .b6, ipType: 9)
        case .b5xStandard: return CoolerSkin(model: .b5x, ipType: 0)
        case .b5Standard: return CoolerSkin(model: .b5, ipType: 0)
        case .b3Standard: return CoolerSkin(model: .b3, ipType: 0)
        }
    }
}

@MainActor
@Observable
public final class CoolerViewModel {
    public let bluetooth = CoolerBluetoothManager()
    public var state = CoolerDeviceState()
    public private(set) var temperatureHistory: [TemperatureSample] = []

    public var isScannerPresented: Bool = false
    public var isFreezeCountdownPresented: Bool = false
    public var isOverclockWarningPresented: Bool = false
    public var pendingManualPreset: CoolerManualPreset?
    public private(set) var launchAtLogin: Bool = false
    public private(set) var launchAtLoginStatusMessage: String?

    public var appearanceOverride: AppearanceOverride {
        didSet { UserDefaults.standard.set(appearanceOverride.rawValue, forKey: Keys.appearanceOverride) }
    }

    public var menuBarStyle: MenuBarDisplayStyle {
        didSet { UserDefaults.standard.set(menuBarStyle.rawValue, forKey: Keys.menuBarStyle) }
    }

    public var autoReconnectLastDevice: Bool {
        didSet {
            UserDefaults.standard.set(autoReconnectLastDevice, forKey: Keys.autoReconnect)
            if autoReconnectLastDevice {
                if !bluetooth.isConnected, bluetooth.bluetoothState == .poweredOn {
                    scheduleAutoReconnect(delayNanoseconds: 200_000_000)
                }
            } else {
                autoReconnectTask?.cancel()
                if bluetooth.isScanning {
                    bluetooth.stopScan()
                }
            }
        }
    }

    public var skipFreezeSafetyCountdown: Bool {
        didSet { UserDefaults.standard.set(skipFreezeSafetyCountdown, forKey: Keys.skipFreezeCountdown) }
    }

    public var lastConnectedDeviceID: UUID? {
        didSet {
            UserDefaults.standard.set(lastConnectedDeviceID?.uuidString, forKey: Keys.lastDeviceID)
        }
    }

    private var ledDebounceTask: Task<Void, Never>?
    private var curveDebounceTask: Task<Void, Never>?
    private var windDebounceTask: Task<Void, Never>?
    private var autoReconnectTask: Task<Void, Never>?

    private struct CachedDeviceIdentity: Codable, Equatable {
        let modelRaw: String
        let ipTypeRaw: Int
        let deviceName: String

        var model: CoolerModel? {
            CoolerModel(rawValue: modelRaw)
        }
    }

    private enum Keys {
        static let appearanceOverride = "flydigi.appearanceOverride"
        static let menuBarStyle = "b9x.menuBarStyle"
        static let autoReconnect = "b9x.autoReconnect"
        static let skipFreezeCountdown = "b9x.skipFreezeCountdown"
        static let lastDeviceID = "b9x.lastDeviceID"
        static let cachedDeviceIdentities = "flydigi.cachedDeviceIdentities"
    }

    private var cachedIdentitiesByID: [String: CachedDeviceIdentity] = [:]

    public init() {
        let savedAppearance = UserDefaults.standard.string(forKey: Keys.appearanceOverride) ?? AppearanceOverride.auto.rawValue
        self.appearanceOverride = AppearanceOverride(rawValue: savedAppearance) ?? .auto

        let savedMenuBar = UserDefaults.standard.string(forKey: Keys.menuBarStyle) ?? MenuBarDisplayStyle.tempAndRPM.rawValue
        self.menuBarStyle = MenuBarDisplayStyle(rawValue: savedMenuBar) ?? .tempAndRPM

        self.autoReconnectLastDevice = UserDefaults.standard.object(forKey: Keys.autoReconnect) as? Bool ?? true
        self.skipFreezeSafetyCountdown = UserDefaults.standard.bool(forKey: Keys.skipFreezeCountdown)

        let lastID: UUID?
        if let idStr = UserDefaults.standard.string(forKey: Keys.lastDeviceID) {
            lastID = UUID(uuidString: idStr)
        } else {
            lastID = nil
        }
        self.lastConnectedDeviceID = lastID

        let cachedMap = Self.loadCachedIdentities()
        self.cachedIdentitiesByID = cachedMap

        // Restore last connected device model & ipTypeRaw immediately so launch/reconnect
        // never briefly shows a wrong or standard edition before the first 0x13 packet arrives.
        if let lastID,
           let cached = cachedMap[lastID.uuidString],
           let cachedModel = cached.model {
            self.state = CoolerDeviceState(
                model: cachedModel,
                deviceName: cached.deviceName,
                peripheralIdentifier: lastID.uuidString,
                ipTypeRaw: cached.ipTypeRaw,
                runMode: cachedModel.supportedRunModes.first ?? .smart,
                quickSwitchRunMode: cachedModel.supportsQuickSwitch ? .manual : nil,
                lightState: false,
                ledData: nil
            )
        }

        wireBluetoothCallbacks()
        refreshLaunchAtLoginStatus()

        if autoReconnectLastDevice, let lastID = lastConnectedDeviceID {
            bluetooth.startScan(autoConnectUUID: lastID)
        }
    }

    private static func loadCachedIdentities() -> [String: CachedDeviceIdentity] {
        guard let data = UserDefaults.standard.data(forKey: Keys.cachedDeviceIdentities),
              let decoded = try? JSONDecoder().decode([String: CachedDeviceIdentity].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func persistCachedIdentity(peripheralID: String?, model: CoolerModel, ipTypeRaw: Int, deviceName: String) {
        guard let peripheralID, !peripheralID.isEmpty else { return }
        let entry = CachedDeviceIdentity(modelRaw: model.rawValue, ipTypeRaw: ipTypeRaw, deviceName: deviceName)
        guard cachedIdentitiesByID[peripheralID] != entry else { return }
        cachedIdentitiesByID[peripheralID] = entry
        if let data = try? JSONEncoder().encode(cachedIdentitiesByID) {
            UserDefaults.standard.set(data, forKey: Keys.cachedDeviceIdentities)
        }
    }

    public var isDeviceActive: Bool {
        bluetooth.isConnected
    }

    public var activeSkin: CoolerSkin {
        appearanceOverride.resolvedSkin ?? state.skin
    }

    public var showMenuBarExtra: Bool {
        menuBarStyle != .hidden
    }

    public var menuBarTitle: String {
        guard isDeviceActive else {
            return (menuBarStyle == .iconOnly || menuBarStyle == .hidden) ? "" : "Flydigi"
        }
        switch menuBarStyle {
        case .tempAndRPM:
            if state.model.supportsFanRPM {
                return "\(state.formattedTemperature)°C · \(state.fanRPM)"
            }
            return "\(state.formattedTemperature)°C"
        case .tempOnly:
            return "\(state.formattedTemperature)°C"
        case .iconOnly, .hidden:
            return ""
        }
    }

    public var availableLedTypes: [CoolerLedType] {
        state.model.availableLedTypes(for: state.runMode, firmwareVersion: state.firmwareVersion)
    }

    // MARK: - Bluetooth Callbacks

    private func wireBluetoothCallbacks() {
        bluetooth.onPeripheralConnected = { [weak self] id, name in
            guard let self else { return }
            self.autoReconnectTask?.cancel()
            let cached = self.cachedIdentitiesByID[id.uuidString]
            let detectedModel = CoolerModel.fromBluetoothName(name) ?? cached?.model ?? .b9x
            let restoredName = (name == "Flydigi Cooler" ? cached?.deviceName : nil) ?? name
            let restoredIpType = (cached?.model == detectedModel ? cached?.ipTypeRaw : nil) ?? 0
            self.lastConnectedDeviceID = id
            self.state = CoolerDeviceState(
                model: detectedModel,
                deviceName: restoredName,
                peripheralIdentifier: id.uuidString,
                ipTypeRaw: restoredIpType,
                runMode: detectedModel.supportedRunModes.first ?? .smart,
                quickSwitchRunMode: detectedModel.supportsQuickSwitch ? .manual : nil,
                lightState: false,
                ledData: nil
            )
            self.temperatureHistory.removeAll()
        }

        bluetooth.onPeripheralDisconnected = { [weak self] userInitiated in
            guard let self else { return }
            self.state.fanRPM = 0
            self.state.lightState = false
            self.state.ledData = nil
            if userInitiated {
                self.autoReconnectTask?.cancel()
            } else if self.autoReconnectLastDevice {
                self.scheduleAutoReconnect(delayNanoseconds: 800_000_000)
            }
        }

        bluetooth.onBluetoothPoweredOn = { [weak self] in
            guard let self else { return }
            if !self.bluetooth.isConnected, self.autoReconnectLastDevice, self.lastConnectedDeviceID != nil {
                self.scheduleAutoReconnect(delayNanoseconds: 500_000_000)
            }
        }

        bluetooth.onRSSIUpdated = { [weak self] rssi in
            self?.state.rssi = rssi
        }

        bluetooth.onPacketReceived = { [weak self] data in
            guard let self else { return }
            var nextState = self.state
            guard let event = CoolerProtocolCodec.apply(packet: data, to: &nextState) else { return }
            self.state = nextState

            switch event {
            case let .telemetryUpdated(_, _, needsCustomCurveFetch, needsLedFetch):
                self.persistCachedIdentity(
                    peripheralID: nextState.peripheralIdentifier,
                    model: nextState.model,
                    ipTypeRaw: nextState.ipTypeRaw,
                    deviceName: nextState.deviceName
                )
                self.appendTemperatureSample(temp: nextState.temperatureCelsius, rpm: nextState.fanRPM)
                if needsCustomCurveFetch {
                    self.bluetooth.enqueueWrite(CoolerProtocolCodec.requestRunModeParams(mode: 4), note: "同步自定义曲线 (0x22 04)")
                }
                if needsLedFetch && nextState.model.supportsRGBEffects {
                    self.bluetooth.enqueueWrite(CoolerProtocolCodec.requestLedColor(ledType: 0), note: "同步当前灯效 (0x51)")
                }
            case .firmwareVersionUpdated:
                if nextState.model == .b9x {
                    Task { @MainActor [weak self] in
                        try? await Task.sleep(nanoseconds: 900_000_000)
                        guard let self, self.bluetooth.isConnected else { return }
                        self.bluetooth.enqueueWrite(CoolerProtocolCodec.requestExperimentalRunMode(), note: "查询实验模式 (0x52)")
                    }
                }
            case .uuidUpdated:
                if nextState.model.supportsRGBEffects {
                    self.bluetooth.enqueueWrite(CoolerProtocolCodec.requestLedColor(ledType: 0), note: "UUID 回执后读取灯效 (0x51)")
                }
            default:
                break
            }
        }
    }

    private func appendTemperatureSample(temp: Double, rpm: Int) {
        let now = Date()
        if let last = temperatureHistory.last, now.timeIntervalSince(last.timestamp) < 0.8 {
            return
        }
        temperatureHistory.append(TemperatureSample(timestamp: now, temperature: temp, fanRPM: rpm))
        if temperatureHistory.count > 120 {
            temperatureHistory.removeFirst(temperatureHistory.count - 120)
        }
    }

    // MARK: - Device Actions

    public func openScanner() {
        isScannerPresented = true
        startScanWithAutoReconnectIfEnabled()
    }

    public func startScanWithAutoReconnectIfEnabled() {
        autoReconnectTask?.cancel()
        bluetooth.startScan(autoConnectUUID: autoReconnectLastDevice ? lastConnectedDeviceID : nil)
    }

    private func scheduleAutoReconnect(delayNanoseconds: UInt64) {
        guard autoReconnectLastDevice, let targetID = lastConnectedDeviceID else { return }
        autoReconnectTask?.cancel()
        autoReconnectTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard let self, !Task.isCancelled else { return }
            guard self.autoReconnectLastDevice,
                  !self.bluetooth.isConnected,
                  self.bluetooth.bluetoothState == .poweredOn else { return }
            if case .connecting = self.bluetooth.phase { return }
            if case .discoveringServices = self.bluetooth.phase { return }
            self.bluetooth.startScan(autoConnectUUID: targetID)
        }
    }

    public func refreshDeviceInfo() {
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.openReadNotification(), note: "刷新状态 (0x13)")
        bluetooth.enqueueWrite(CoolerProtocolCodec.requestMacAddress(), note: "刷新 MAC (0x24)")
        if state.model.supportsTimedShutdown {
            bluetooth.enqueueWrite(CoolerProtocolCodec.readTimedShutdown(), note: "刷新定时关机 (0x61)")
        }
        if state.model.supportsRGBEffects {
            bluetooth.enqueueWrite(CoolerProtocolCodec.requestLedColor(ledType: 0), note: "刷新灯效 (0x51)")
        }
        if state.model == .b9x {
            bluetooth.enqueueWrite(CoolerProtocolCodec.requestRunModeParams(mode: 4), note: "刷新曲线 (0x22)")
        }
    }

    public func selectRunMode(_ mode: CoolerRunMode) {
        guard state.model.supportedRunModes.contains(mode) else { return }
        state.runMode = mode
        guard bluetooth.isConnected else { return }
        switch mode {
        case .smart:
            let presets = state.model.smartPresets
            let targetPreset = presets.last(where: { !$0.requiresOverclock || state.powerTier.supportsOverclock }) ?? presets.first
            if let preset = targetPreset {
                selectSmartPreset(preset)
            }
        case .manual:
            if let preset = state.model.manualPresets.first {
                applyManualPreset(preset)
            }
        case .experimental:
            let rangeT = state.model.experimentalTempRange
            let clampedTemp = min(rangeT.upperBound, max(rangeT.lowerBound, state.targetTemperature == 0 ? 10 : state.targetTemperature))
            let rangeW = state.model.experimentalWindRange
            let clampedWind = min(rangeW.upperBound, max(rangeW.lowerBound, state.windLevel))
            let cold = state.model.experimentalColdOptions.last ?? 175
            updateExperimentalSettings(targetTemperature: clampedTemp, windLevel: clampedWind, coldLevel: cold, immediate: true)
        case .custom:
            bluetooth.enqueueWrite(CoolerProtocolCodec.setCustomCurveLevels(state.runModeCustomLevels), note: "切换至自由变频 (0x20 04)")
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 250_000_000)
                self?.bluetooth.enqueueWrite(CoolerProtocolCodec.requestRunModeParams(mode: 4), note: "回读曲线参数")
            }
        }
    }

    public func selectSmartPreset(_ preset: CoolerSmartPreset) {
        if preset.requiresOverclock && !state.powerTier.supportsOverclock { return }
        state.runMode = .smart
        state.targetTemperature = preset.targetTemperature
        state.coldLevel = preset.coldLevel
        state.windLevel = preset.windLevel
        state.coldLevelOverclock = preset.coldLevelOverclock
        state.windLevelOverclock = preset.windLevelOverclock
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(
            CoolerProtocolCodec.setSmartMode(preset: preset, model: state.model),
            note: "设置智能变频-\(preset.title)"
        )
    }

    public func requestManualPreset(_ preset: CoolerManualPreset) {
        guard state.powerTier.rawValue >= preset.requiredPowerTier.rawValue else { return }
        if preset.requiresConfirmation {
            pendingManualPreset = preset
            isOverclockWarningPresented = true
        } else {
            applyManualPreset(preset)
        }
    }

    public func applyManualPreset(_ preset: CoolerManualPreset) {
        state.runMode = .manual
        state.coldLevel = preset.coldLevel
        state.windLevel = preset.windLevel
        state.coldLevelOverclock = preset.coldLevelOverclock
        state.windLevelOverclock = preset.windLevelOverclock
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(
            CoolerProtocolCodec.setManualMode(preset: preset, model: state.model),
            note: "设置固定功率-\(preset.title)"
        )
    }

    public func updateExperimentalSettings(targetTemperature: Int, windLevel: Int, coldLevel: Int, immediate: Bool = false) {
        guard state.model.supportsExperimentalMode else { return }
        let tRange = state.model.experimentalTempRange
        let wRange = state.model.experimentalWindRange
        let t = min(tRange.upperBound, max(tRange.lowerBound, targetTemperature))
        let w = min(wRange.upperBound, max(wRange.lowerBound, windLevel))

        let baseCold = state.model.nonOverclockColdLevel
        state.runMode = .experimental
        state.targetTemperature = t
        state.windLevel = w
        state.windLevelOverclock = w
        state.coldLevel = baseCold
        state.coldLevelOverclock = coldLevel

        guard bluetooth.isConnected else { return }
        let sendBlock = { [weak self] in
            guard let self else { return }
            self.bluetooth.enqueueWrite(
                CoolerProtocolCodec.setRunMode(
                    model: self.state.model,
                    runMode: .experimental,
                    targetTemperature: t,
                    windLevel: w,
                    coldLevel: baseCold,
                    windLevelOverclock: w,
                    coldLevelOverclock: coldLevel
                ),
                note: "更新专家模式 (目标 \(t)℃ · \(w) RPM)"
            )
        }

        windDebounceTask?.cancel()
        if immediate {
            sendBlock()
        } else {
            windDebounceTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard !Task.isCancelled else { return }
                sendBlock()
            }
        }
    }

    public func updateManualWindSlider(_ value: Int) {
        state.runMode = .manual
        if state.model == .b3 {
            let clamped = min(255, max(120, value))
            state.windLevel = clamped
            state.windLevelOverclock = clamped
        } else if state.model.protocolFamily == .b5Series {
            let clamped = min(115, max(57, value))
            state.coldLevel = 115
            state.coldLevelOverclock = 115
            state.windLevel = clamped
            state.windLevelOverclock = clamped
        } else {
            let clamped = min(5500, max(4500, value))
            state.windLevel = clamped
            state.windLevelOverclock = clamped
            if state.model.protocolFamily == .b6Series {
                state.coldLevelOverclock = (state.overClockUsable && clamped >= 5500) ? 200 : 178
            } else if state.model.protocolFamily == .modern {
                state.coldLevel = state.model.nonOverclockColdLevel
            }
        }

        guard bluetooth.isConnected else { return }
        windDebounceTask?.cancel()
        windDebounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard let self, !Task.isCancelled else { return }
            self.bluetooth.enqueueWrite(
                CoolerProtocolCodec.setRunMode(
                    model: self.state.model,
                    runMode: .manual,
                    targetTemperature: 0,
                    windLevel: self.state.windLevel,
                    coldLevel: self.state.coldLevel,
                    windLevelOverclock: self.state.windLevelOverclock,
                    coldLevelOverclock: self.state.coldLevelOverclock
                ),
                note: "调节风扇转速 (\(self.state.windLevelOverclock))"
            )
        }
    }

    public func updateCustomCurvePoint(at index: Int, to rawLevel: Int) {
        var levels = CoolerProtocolCodec.normalizeCustomCurve(state.runModeCustomLevels)
        guard levels.indices.contains(index) else { return }

        let minAllowed = index > 0 ? levels[index - 1] : 1
        let maxAllowed = index < levels.count - 1 ? levels[index + 1] : 9
        let clamped = min(maxAllowed, max(minAllowed, rawLevel))
        levels[index] = clamped
        state.runModeCustomLevels = levels
        state.runMode = .custom

        curveDebounceTask?.cancel()
        curveDebounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard let self, !Task.isCancelled else { return }
            self.applyCustomCurve(levels)
        }
    }

    public func applyCustomCurve(_ levels: [Int]) {
        let normalized = CoolerProtocolCodec.normalizeCustomCurve(levels)
        state.runModeCustomLevels = normalized
        state.runMode = .custom
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.setCustomCurveLevels(normalized), note: "更新自由变频曲线 (0x20 04)")
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            self?.bluetooth.enqueueWrite(CoolerProtocolCodec.requestRunModeParams(mode: 4), note: "回读曲线参数")
        }
    }

    public func resetCustomCurve() {
        applyCustomCurve(CoolerConstants.defaultCustomCurveLevels)
    }

    public func setQuickSwitchMode(_ mode: CoolerRunMode) {
        guard state.model.supportsQuickSwitch, mode != state.runMode else { return }
        state.quickSwitchRunMode = mode
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.setQuickSwitchRunMode(mode), note: "设置长按快捷切换 → \(mode.title)")
    }

    public func toggleFreezeMode(_ enable: Bool) {
        guard state.model.supportsFreezeMode else { return }
        if enable {
            guard state.powerTier.supportsMaxAndFreeze else { return }
            if skipFreezeSafetyCountdown {
                applyFreezeMode(true)
            } else {
                isFreezeCountdownPresented = true
            }
        } else {
            applyFreezeMode(false)
        }
    }

    public func applyFreezeMode(_ enable: Bool) {
        state.freezeModeEnabled = enable
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.setFreezeMode(enabled: enable), note: enable ? "开启超频结冰体验" : "退出超频结冰体验")
    }

    public func setColdProtection(_ enable: Bool) {
        guard state.model.supportsColdProtection else { return }
        state.coldProtectionSettingEnabled = enable
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.setColdProtection(enabled: enable), note: enable ? "开启过冷保护" : "关闭过冷保护")
    }

    public func setLight(on: Bool) {
        state.lightState = on
        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(CoolerProtocolCodec.setLight(on: on), note: on ? "开启 RGB 灯光" : "关闭 RGB 灯光")
        if on && state.model.supportsRGBEffects {
            bluetooth.enqueueWrite(CoolerProtocolCodec.requestLedColor(ledType: 0), note: "读取当前灯效")
        }
    }

    public func selectLedType(_ type: CoolerLedType) {
        var current = state.ledData ?? CoolerLedData()
        current.ledType = type
        if let periods = type.speedPeriods(for: state.model), !periods.contains(current.period) {
            current.period = periods[1]
        }
        if type == .multiColorRotation && current.colors.count > 3 {
            current.colors = Array(current.colors.prefix(3))
        } else if type.isSingleColorOnly && current.colors.isEmpty {
            current.colors = [defaultSingleLedColor()]
        } else if type.supportsCustomColors && !type.isSingleColorOnly && current.colors.count < 2 {
            current.colors = type == .multiColorRotation ? CoolerRGBColor.defaultRotationPalette : CoolerRGBColor.defaultPalette
        }
        state.ledTypeRaw = type.rawValue
        state.ledData = current
        state.lightState = true

        guard bluetooth.isConnected else { return }
        let packets = CoolerProtocolCodec.setLedColor(
            ledType: type,
            period: current.period,
            colors: current.colors,
            brightness: current.brightness,
            isColorful: type == .rhythm ? current.isColorful : nil
        )
        bluetooth.enqueueWrites(packets, note: "切换灯效 → \(type.title)")
    }

    private func defaultSingleLedColor() -> CoolerRGBColor {
        if activeSkin.model == .b8x && activeSkin.ipType == 3 {
            return CoolerRGBColor(hex: 0xFFE01C)
        }
        if activeSkin.model == .b7x && activeSkin.ipType == 3 {
            return CoolerRGBColor(hex: 0x9C27B0)
        }
        if activeSkin.model == .b9x && activeSkin.ipType == 11 {
            return CoolerRGBColor(hex: 0x4FC3F7)
        }
        return CoolerRGBColor(hex: 0xFFFFFF)
    }

    public func applyEvaSkinLedPalette() {
        var current = state.ledData ?? CoolerLedData()
        let palette: [CoolerRGBColor]
        let singleColor: CoolerRGBColor
        switch (activeSkin.model, activeSkin.ipType) {
        case (.b8x, 3):
            palette = CoolerRGBColor.evaAsukaPalette
            singleColor = CoolerRGBColor(hex: 0xFF3B1F)
        case (.b7x, 3):
            palette = CoolerRGBColor.evaUnit01Palette
            singleColor = CoolerRGBColor(hex: 0x9C27B0)
        default:
            palette = CoolerRGBColor.evaReiPalette
            singleColor = CoolerRGBColor(hex: 0x4FC3F7)
        }

        if current.ledType.isSingleColorOnly {
            current.colors = [singleColor]
        } else {
            current.colors = Array(palette.prefix(max(2, min(3, current.ledType.maxColorCount))))
        }
        updateLedData(current, immediate: true)
    }

    public func updateLedData(_ updated: CoolerLedData, immediate: Bool = false) {
        state.ledData = updated
        state.ledTypeRaw = updated.ledType.rawValue
        guard bluetooth.isConnected else { return }

        let sendBlock = { [weak self] in
            guard let self else { return }
            let packets = CoolerProtocolCodec.setLedColor(
                ledType: updated.ledType,
                period: updated.period,
                colors: updated.colors,
                brightness: updated.brightness,
                isColorful: updated.ledType == .rhythm ? updated.isColorful : nil
            )
            self.bluetooth.enqueueWrites(packets, note: "更新灯效参数 (\(updated.ledType.title))")
        }

        ledDebounceTask?.cancel()
        if immediate {
            sendBlock()
        } else {
            ledDebounceTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard !Task.isCancelled else { return }
                sendBlock()
            }
        }
    }

    public func resetLedColorsToDefault() {
        guard var current = state.ledData else { return }
        switch current.ledType {
        case .alwaysOn, .throb, .rhythm:
            current.colors = [defaultSingleLedColor()]
        case .multiColorRotation:
            current.colors = CoolerRGBColor.defaultRotationPalette
        default:
            current.colors = CoolerRGBColor.defaultPalette
        }
        updateLedData(current, immediate: true)
    }

    // MARK: - Timed Shutdown

    public func updateTimedShutdown(enabled: Bool, mode: CoolerTimedShutdownMode, hour: Int, minute: Int) {
        guard state.model.supportsTimedShutdown else { return }
        let total = max(0, hour) * 60 + max(0, minute)
        state.timedShutdownRunning = enabled
        state.timedShutdownMode = mode
        state.timedShutdownMinutes = total
        state.timeCountdown = enabled ? total : 0
        state.timedCountdownInSeconds = false

        guard bluetooth.isConnected else { return }
        bluetooth.enqueueWrite(
            CoolerProtocolCodec.setTimedShutdown(enabled: enabled, mode: mode, hour: hour, minute: minute),
            note: enabled ? "设置定时关机 \(hour)h\(minute)m" : "关闭定时关机"
        )
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 220_000_000)
            self?.bluetooth.enqueueWrite(CoolerProtocolCodec.readTimedShutdown(), note: "回读定时关机")
        }
    }

    // MARK: - Launch at Login

    public func refreshLaunchAtLoginStatus() {
        switch SMAppService.mainApp.status {
        case .enabled:
            launchAtLogin = true
            launchAtLoginStatusMessage = nil
        case .requiresApproval:
            launchAtLogin = true
            launchAtLoginStatusMessage = "需要在「系统设置 > 通用 > 登录项」中允许「FlydigiHelper」。"
        case .notRegistered, .notFound:
            launchAtLogin = false
            launchAtLoginStatusMessage = nil
        @unknown default:
            launchAtLogin = false
            launchAtLoginStatusMessage = nil
        }
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginStatusMessage = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refreshLaunchAtLoginStatus()
        } catch {
            refreshLaunchAtLoginStatus()
            launchAtLoginStatusMessage = "设置开机自启动失败：\(error.localizedDescription)"
        }
    }
}
