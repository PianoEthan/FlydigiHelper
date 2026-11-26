import Foundation

public enum CoolerProtocolEvent: Equatable, Sendable {
    case telemetryUpdated(runModeChanged: Bool, ledTypeChanged: Bool, needsCustomCurveFetch: Bool, needsLedFetch: Bool)
    case customCurveUpdated([Int])
    case macAddressUpdated(String)
    case uuidUpdated(String)
    case ledDataUpdated(CoolerLedData)
    case experimentalRunModeUpdated(isOn: Bool, coldValue: Int)
    case timedShutdownUpdated(mode: CoolerTimedShutdownMode, running: Bool, minutes: Int)
    case tempHistorySizeAllocated(Int)
    case tempHistoryChunkReceived(packetIndex: Int)
    case tempHistoryCompleted([Int8])
    case firmwareVersionUpdated(String)
}

public enum CoolerProtocolCodec {

    // MARK: - Outbound Commands (App -> Cooler 0xFFE1)

    public static func openReadNotification() -> Data {
        Data([0x13])
    }

    public static func requestMacAddress() -> Data {
        Data([0x24, 0x00])
    }

    public static func requestUUID() -> Data {
        Data([0xA5, 0xA0, 0x00, 0x00])
    }

    public static func requestLedColor(ledType: UInt8 = 0) -> Data {
        Data([0x51, ledType])
    }

    public static func readTimedShutdown() -> Data {
        Data([0x61])
    }

    public static func requestExperimentalRunMode() -> Data {
        Data([0x52, 0x00])
    }

    public static func requestRunModeParams(mode: Int = 4) -> Data {
        Data([0x22, UInt8(truncatingIfNeeded: mode)])
    }

    public static func requestTempHistory() -> Data {
        Data([0x40, 0x00])
    }

    public static func resetFlash() -> Data {
        Data([0xFF, 0x0A])
    }

    public static func setLight(on: Bool) -> Data {
        Data([0x10, on ? 0xFF : 0x00])
    }

    public static func setFreezeMode(enabled: Bool) -> Data {
        Data([0x26, enabled ? 0x01 : 0x00, 0x00, 0x00])
    }

    public static func setColdProtection(enabled: Bool) -> Data {
        Data([0x32, 0x00, enabled ? 0x01 : 0x00])
    }

    public static func setQuickSwitchRunMode(_ mode: CoolerRunMode) -> Data {
        Data([0x21, UInt8(truncatingIfNeeded: mode.rawValue)])
    }

    public static func setSmartMode(preset: CoolerSmartPreset, model: CoolerModel) -> Data {
        setRunMode(
            model: model,
            runMode: .smart,
            targetTemperature: preset.targetTemperature,
            windLevel: preset.windLevel,
            coldLevel: preset.coldLevel,
            windLevelOverclock: preset.windLevelOverclock,
            coldLevelOverclock: preset.coldLevelOverclock
        )
    }

    public static func setManualMode(preset: CoolerManualPreset, model: CoolerModel) -> Data {
        if model == .b3 {
            return Data([0x11, UInt8(clamping: preset.windLevelOverclock)])
        }
        return setRunMode(
            model: model,
            runMode: .manual,
            targetTemperature: 0,
            windLevel: preset.windLevel,
            coldLevel: preset.coldLevel,
            windLevelOverclock: preset.windLevelOverclock,
            coldLevelOverclock: preset.coldLevelOverclock
        )
    }

    /// Encodes run-mode control packet according to the device model's protocol family.
    public static func setRunMode(
        model: CoolerModel,
        runMode: CoolerRunMode,
        targetTemperature: Int,
        windLevel: Int,
        coldLevel: Int,
        windLevelOverclock: Int,
        coldLevelOverclock: Int,
        modeCustom: Int = 0
    ) -> Data {
        switch model.protocolFamily {
        case .modern:
            var bytes = [UInt8](repeating: 0, count: 9)
            bytes[0] = 0x20
            bytes[1] = UInt8(truncatingIfNeeded: runMode.rawValue)
            bytes[2] = UInt8(truncatingIfNeeded: coldLevelOverclock)
            bytes[3] = UInt8(truncatingIfNeeded: windLevelOverclock / 100)
            bytes[4] = UInt8(truncatingIfNeeded: windLevelOverclock % 100)
            bytes[5] = UInt8(truncatingIfNeeded: targetTemperature)
            bytes[6] = UInt8(truncatingIfNeeded: coldLevel)
            bytes[7] = UInt8(truncatingIfNeeded: windLevel / 100)
            bytes[8] = 0x00
            return Data(bytes)

        case .b6Series:
            if runMode == .smart {
                var bytes = [UInt8](repeating: 0, count: 9)
                bytes[0] = 0x21
                bytes[1] = UInt8(truncatingIfNeeded: targetTemperature)
                bytes[2] = UInt8(truncatingIfNeeded: coldLevel)
                bytes[3] = UInt8(truncatingIfNeeded: windLevel / 100)
                bytes[4] = UInt8(truncatingIfNeeded: coldLevelOverclock)
                bytes[5] = UInt8(truncatingIfNeeded: windLevelOverclock / 100)
                bytes[6] = UInt8(truncatingIfNeeded: windLevel % 100)
                bytes[7] = UInt8(truncatingIfNeeded: windLevelOverclock % 100)
                bytes[8] = UInt8(truncatingIfNeeded: modeCustom)
                return Data(bytes)
            } else {
                // B6 / B6X fixed power uses cmd 0x23 (runMode=2 in APK) or 0x22 (runMode=1)
                let cmd: UInt8 = 0x23
                return Data([
                    cmd,
                    UInt8(truncatingIfNeeded: coldLevelOverclock),
                    UInt8(truncatingIfNeeded: windLevelOverclock / 100),
                    UInt8(truncatingIfNeeded: windLevelOverclock % 100)
                ])
            }

        case .b5Series:
            if runMode == .smart {
                return Data([
                    0x21,
                    UInt8(truncatingIfNeeded: targetTemperature),
                    UInt8(truncatingIfNeeded: coldLevel),
                    UInt8(truncatingIfNeeded: windLevel),
                    UInt8(truncatingIfNeeded: coldLevelOverclock),
                    UInt8(truncatingIfNeeded: windLevelOverclock)
                ])
            } else if coldLevelOverclock >= 170 {
                return Data([
                    0x23,
                    UInt8(truncatingIfNeeded: coldLevelOverclock),
                    UInt8(truncatingIfNeeded: windLevelOverclock)
                ])
            } else {
                return Data([
                    0x22,
                    UInt8(truncatingIfNeeded: coldLevel),
                    UInt8(truncatingIfNeeded: windLevel)
                ])
            }

        case .b3:
            return Data([0x11, UInt8(clamping: windLevelOverclock)])
        }
    }

    public static func setCustomCurveLevels(_ levels: [Int]) -> Data {
        let clamped = normalizeCustomCurve(levels)
        var bytes: [UInt8] = [0x20, UInt8(CoolerRunMode.custom.rawValue)]
        bytes.append(contentsOf: clamped.map { UInt8(clamping: $0) })
        return Data(bytes)
    }

    public static func normalizeCustomCurve(_ levels: [Int]) -> [Int] {
        var result = Array(levels.prefix(9))
        while result.count < 9 {
            result.append(CoolerConstants.defaultCustomCurveLevels[result.count])
        }
        for i in 0..<result.count {
            result[i] = min(9, max(1, result[i]))
            if i > 0 && result[i] < result[i - 1] {
                result[i] = result[i - 1]
            }
        }
        return result
    }

    public static func setTimedShutdown(enabled: Bool, mode: CoolerTimedShutdownMode, hour: Int, minute: Int) -> Data {
        let totalMinutes = max(0, hour) * 60 + max(0, minute)
        return Data([
            0x60,
            UInt8(truncatingIfNeeded: mode.rawValue),
            enabled ? 0x01 : 0x00,
            UInt8((totalMinutes >> 8) & 0xFF),
            UInt8(totalMinutes & 0xFF)
        ])
    }

    /// Encodes the 20-byte LED control packet(s) followed by the read-back `[0x51, ledType]` command.
    public static func setLedColor(
        ledType: CoolerLedType,
        period: UInt8,
        colors: [CoolerRGBColor],
        brightness: UInt8,
        isColorful: Bool?
    ) -> [Data] {
        var packets: [Data] = []
        let typeByte = UInt8(truncatingIfNeeded: ledType.rawValue)
        let rhythmByte: UInt8 = (ledType == .rhythm && isColorful != nil) ? (isColorful == true ? 2 : 1) : 0

        var pkt1 = [UInt8](repeating: 0, count: 20)
        pkt1[0] = 0x50
        pkt1[1] = typeByte
        pkt1[2] = period
        pkt1[3] = UInt8(truncatingIfNeeded: colors.count)
        pkt1[4] = 1

        let firstCount = min(colors.count, 4)
        for i in 0..<firstCount {
            let offset = 5 + i * 3
            pkt1[offset] = colors[i].r
            pkt1[offset + 1] = colors[i].g
            pkt1[offset + 2] = colors[i].b
        }
        pkt1[17] = brightness
        pkt1[18] = rhythmByte
        appendChecksum(&pkt1)
        packets.append(Data(pkt1))

        if colors.count > 4 {
            var pkt2 = [UInt8](repeating: 0, count: 20)
            pkt2[0] = 0x50
            pkt2[1] = typeByte
            pkt2[2] = period
            pkt2[3] = UInt8(truncatingIfNeeded: colors.count)
            pkt2[4] = 2

            let secondCount = min(colors.count - 4, 4)
            for i in 0..<secondCount {
                let offset = 5 + i * 3
                let color = colors[4 + i]
                pkt2[offset] = color.r
                pkt2[offset + 1] = color.g
                pkt2[offset + 2] = color.b
            }
            pkt2[17] = brightness
            pkt2[18] = rhythmByte
            appendChecksum(&pkt2)
            packets.append(Data(pkt2))
        }

        packets.append(Data([0x51, typeByte]))
        return packets
    }

    public static func appendChecksum(_ packet: inout [UInt8]) {
        guard packet.count >= 2 else { return }
        var sum = 0
        for i in 0..<(packet.count - 1) {
            sum += Int(Int8(bitPattern: packet[i]))
        }
        packet[packet.count - 1] = UInt8(truncatingIfNeeded: sum & 0xFF)
    }

    // MARK: - Inbound Notifications (Cooler 0xFFE4 -> App)

    public static func apply(packet data: Data, to state: inout CoolerDeviceState) -> CoolerProtocolEvent? {
        let bytes = [UInt8](data)
        guard !bytes.isEmpty else { return nil }

        let cmd = bytes[0]
        switch cmd {
        case 0x13:
            return applyTelemetryPacket(bytes, to: &state)

        case 0x22:
            guard bytes.count >= 11, bytes[1] == 4 else { return nil }
            let levels = (2..<11).map { Int(bytes[$0]) }
            state.runModeCustomLevels = levels
            return .customCurveUpdated(levels)

        case 0x24:
            guard bytes.count >= 7 else { return nil }
            let macBytes = [bytes[6], bytes[5], bytes[4], bytes[3], bytes[2], bytes[1]]
            let mac = macBytes.map { String(format: "%02X", $0) }.joined(separator: ":")
            state.macAddress = mac
            return .macAddressUpdated(mac)

        case 0x40:
            guard bytes.count >= 2 else { return nil }
            let chunkIndex = Int(bytes[1])
            for i in 2..<bytes.count {
                let targetIdx = (chunkIndex * 18) + (i - 2)
                if targetIdx < state.tempHistoryBytes.count {
                    state.tempHistoryBytes[targetIdx] = Int8(bitPattern: bytes[i])
                }
            }
            return .tempHistoryChunkReceived(packetIndex: chunkIndex)

        case 0x41:
            guard bytes.count >= 3 else { return nil }
            let totalSize = Int(bytes[1]) * 100 + Int(bytes[2])
            state.tempHistoryBytes = [Int8](repeating: 0, count: max(0, totalSize))
            return .tempHistorySizeAllocated(totalSize)

        case 0x42:
            return .tempHistoryCompleted(state.tempHistoryBytes)

        case 0x51:
            guard bytes.count >= 19 else { return nil }
            let rawLedType = Int(bytes[1])
            let ledType = CoolerLedType(rawValue: rawLedType) ?? .alwaysOn
            let period = bytes[2]
            let totalColors = Int(bytes[3])
            let packetIndex = Int(bytes[4])
            let brightness = bytes[17]
            let isColorful = (bytes[18] == 2)

            var ledData = state.ledData ?? CoolerLedData()
            if packetIndex == 1 {
                ledData = CoolerLedData(
                    ledType: ledType,
                    period: period,
                    colors: [],
                    brightness: brightness,
                    isColorful: isColorful
                )
            } else {
                ledData.ledType = ledType
                ledData.period = period
                ledData.brightness = brightness
                ledData.isColorful = isColorful
            }

            let colorsInPacket = packetIndex == 1 ? min(totalColors, 4) : max(0, totalColors - 4)
            var offset = 5
            for _ in 0..<colorsInPacket {
                guard offset + 2 < bytes.count else { break }
                ledData.colors.append(
                    CoolerRGBColor(r: bytes[offset], g: bytes[offset + 1], b: bytes[offset + 2])
                )
                offset += 3
            }

            state.ledData = ledData
            state.ledTypeRaw = rawLedType
            return .ledDataUpdated(ledData)

        case 0x52:
            guard bytes.count >= 4 else { return nil }
            let coldVal = Int(bytes[2])
            let windVal = Int(bytes[3])
            state.experimentalRunModeValue = coldVal
            state.isExperimentalRunModeOn = (coldVal == 0xE6 && windVal == 0x39)
            return .experimentalRunModeUpdated(isOn: state.isExperimentalRunModeOn, coldValue: coldVal)

        case 0x61:
            guard bytes.count >= 5 else { return nil }
            let mode = CoolerTimedShutdownMode(rawValue: Int(bytes[1])) ?? .once
            let running = (bytes[2] == 1)
            let totalMinutes = (Int(bytes[3]) << 8) + Int(bytes[4])
            state.timedShutdownMode = mode
            state.timedShutdownRunning = running
            state.timedShutdownMinutes = totalMinutes
            return .timedShutdownUpdated(mode: mode, running: running, minutes: totalMinutes)

        case 0xA5:
            guard bytes.count >= 12, bytes[1] == 0xA0 else { return nil }
            let uuidStr = (2..<12).map { String(bytes[$0]) }.joined()
            state.uuidString = uuidStr
            return .uuidUpdated(uuidStr)

        default:
            if bytes.count > 5, let ascii = String(bytes: bytes.prefix(5), encoding: .utf8) {
                state.firmwareVersion = ascii
                return .firmwareVersionUpdated(ascii)
            }
            return nil
        }
    }

    private static func applyTelemetryPacket(_ bytes: [UInt8], to state: inout CoolerDeviceState) -> CoolerProtocolEvent? {
        let previousRunMode = state.runMode
        let previousLedType = state.ledTypeRaw

        switch state.model.protocolFamily {
        case .modern:
            guard bytes.count >= 20 else { return nil }
            state.ipTypeRaw = Int(bytes[1])

            let modeByte = Int(bytes[2])
            let rawRunMode = (modeByte >> 4) & 0x0F
            if let parsedMode = CoolerRunMode(rawValue: rawRunMode) {
                state.runMode = parsedMode
            }
            let ocLevel = modeByte & 0x0F
            state.overClockUsableLevel = ocLevel
            state.overClockUsable = (ocLevel != 0)

            state.coldLevel = Int(bytes[3])
            state.windLevel = Int(bytes[4]) * 100 + Int(bytes[5])
            state.targetTemperature = Int(bytes[6])

            state.temperatureInteger = Int(Int8(bitPattern: bytes[7]))
            state.temperatureDecimal = Int(bytes[8])
            state.hotSurfaceTemperature = Int(Int8(bitPattern: bytes[9]))
            state.coldRunLevel = Int(bytes[10])
            state.windRunLevel = Int(bytes[11])
            state.fanRPM = Int(bytes[12]) * 100 + Int(bytes[13])
            state.lightState = (bytes[14] == 0xFF)
            state.ledTypeRaw = Int(bytes[15])

            let quickRaw = Int(bytes[16])
            state.quickSwitchRunMode = (quickRaw == 0xFF) ? nil : CoolerRunMode(rawValue: quickRaw)

            let flags = bytes[17]
            state.coldProtectionSettingEnabled = ((flags & 0x01) == 1)
            state.hotProtectionTriggered = (((flags >> 4) & 0x01) == 1)
            state.coldProtectionTriggered = (((flags >> 5) & 0x01) == 1)

            if state.model == .b8x || state.model == .b9x {
                state.runningInMaxLevel = (((flags >> 1) & 0x01) == 1)
                state.timedShutdownMode = (((flags >> 2) & 0x01) == 1) ? .repeatEveryTime : .once
                state.timedShutdownRunning = (((flags >> 3) & 0x01) == 1)
                state.timedCountdownInSeconds = (((flags >> 6) & 0x01) == 1)
                state.freezeModeEnabled = (((flags >> 7) & 0x01) == 1)
                state.timeCountdown = (Int(bytes[18]) << 8) + Int(bytes[19])
            } else {
                state.freezeModeEnabled = false
                state.timedShutdownRunning = false
                state.timeCountdown = 0
            }

            if state.runMode == .manual {
                state.coldLevelOverclock = state.coldLevel
                state.windLevelOverclock = state.windLevel
            }

            let runModeChanged = (previousRunMode != state.runMode)
            let ledTypeChanged = (previousLedType != state.ledTypeRaw)
            let needsCustomCurveFetch = state.model == .b9x && ((state.runMode == .custom || state.runModeCustomLevels.isEmpty) && runModeChanged)
            let needsLedFetch = runModeChanged || ledTypeChanged

            return .telemetryUpdated(
                runModeChanged: runModeChanged,
                ledTypeChanged: ledTypeChanged,
                needsCustomCurveFetch: needsCustomCurveFetch,
                needsLedFetch: needsLedFetch
            )

        case .b6Series:
            guard bytes.count >= 20 else { return nil }
            state.ipTypeRaw = Int(bytes[1])
            state.temperatureInteger = Int(Int8(bitPattern: bytes[2]))
            state.temperatureDecimal = Int(bytes[3])

            let rawMode = Int(bytes[4])
            if rawMode == 3 {
                state.modeCustomFlag = true
                state.runMode = .smart
            } else {
                state.modeCustomFlag = false
                // B6/B6X uses raw mode 2 for fixed power; normalize to .manual for unified UI
                state.runMode = (rawMode == 0) ? .smart : .manual
            }

            state.overClockUsable = (bytes[5] == 0xFF)
            state.overClockUsableLevel = state.overClockUsable ? 1 : 0
            state.windLevel = Int(bytes[6]) * 100 + Int(bytes[18])
            state.coldLevel = Int(bytes[7])
            state.lightState = (bytes[8] == 0xFF)
            state.targetTemperature = Int(bytes[9])
            state.fanRPM = Int(bytes[11]) * 100 + Int(bytes[10])
            state.windLevelOverclock = Int(bytes[12]) * 100 + Int(bytes[19])
            state.coldLevelOverclock = Int(bytes[13])
            state.windRunLevel = Int(bytes[14])
            state.coldRunLevel = Int(bytes[15])
            state.hotSurfaceTemperature = Int(Int8(bitPattern: bytes[16]))

            let flagByte = bytes[17]
            state.coldProtectionSettingEnabled = ((flagByte & 0x0F) == 1)
            let protectNibble = flagByte >> 4
            state.hotProtectionTriggered = (protectNibble == 1)
            state.coldProtectionTriggered = (protectNibble == 2)

            let runModeChanged = (previousRunMode != state.runMode)
            let needsLedFetch = state.ledData == nil
            return .telemetryUpdated(
                runModeChanged: runModeChanged,
                ledTypeChanged: false,
                needsCustomCurveFetch: false,
                needsLedFetch: needsLedFetch
            )

        case .b5Series:
            guard bytes.count >= 10 else { return nil }
            let tempMagnitude = Int(bytes[2])
            state.temperatureInteger = (bytes[1] == 0) ? -tempMagnitude : tempMagnitude
            state.temperatureDecimal = Int(bytes[3])

            let rawMode = Int(bytes[4])
            state.runMode = (rawMode == 0) ? .smart : .manual
            state.overClockUsable = (bytes[5] == 0xFF)
            state.overClockUsableLevel = state.overClockUsable ? 1 : 0
            state.windLevel = Int(bytes[6])
            state.coldLevel = Int(bytes[7])
            state.lightState = (bytes[8] == 0xFF)
            state.targetTemperature = Int(bytes[9])

            if bytes.count > 11 {
                state.fanRPM = (Int(bytes[11]) << 8) + Int(bytes[10])
            }
            if bytes.count > 12 { state.windLevelOverclock = Int(bytes[12]) }
            if bytes.count > 13 { state.coldLevelOverclock = Int(bytes[13]) }
            if bytes.count > 14 { state.windRunLevel = Int(bytes[14]) }
            if bytes.count > 15 { state.coldRunLevel = Int(bytes[15]) }

            let runModeChanged = (previousRunMode != state.runMode)
            return .telemetryUpdated(
                runModeChanged: runModeChanged,
                ledTypeChanged: false,
                needsCustomCurveFetch: false,
                needsLedFetch: false
            )

        case .b3:
            guard bytes.count >= 9 else { return nil }
            let tempMagnitude = Int(bytes[2])
            state.temperatureInteger = (bytes[1] == 0) ? -tempMagnitude : tempMagnitude
            state.temperatureDecimal = 0
            state.windLevel = Int(bytes[6])
            state.windLevelOverclock = state.windLevel
            state.coldLevel = Int(bytes[7])
            state.coldRunLevel = state.coldLevel
            state.runMode = .manual
            state.lightState = (bytes[8] == 1)

            return .telemetryUpdated(
                runModeChanged: previousRunMode != .manual,
                ledTypeChanged: false,
                needsCustomCurveFetch: false,
                needsLedFetch: false
            )
        }
    }
}
