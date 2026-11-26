import Foundation
import Testing
@testable import FlydigiCoolerProtocol

@Suite("Flydigi Cooler BLE Protocol Codec Tests")
struct CoolerProtocolTests {

    @Test("Detect cooler models from Bluetooth advertisement names")
    func detectModelsFromBluetoothNames() {
        #expect(CoolerModel.fromBluetoothName("Flydigi B9X") == .b9x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B8X") == .b8x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B7X") == .b7x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B7") == .b7)
        #expect(CoolerModel.fromBluetoothName("Flydigi B6X") == .b6x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B6") == .b6)
        #expect(CoolerModel.fromBluetoothName("Flydigi B5X") == .b5x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B5Pro") == .b5x)
        #expect(CoolerModel.fromBluetoothName("Flydigi B5") == .b5)
        #expect(CoolerModel.fromBluetoothName("Flydigi Waspwing2 Pro") == .b3)
        #expect(CoolerModel.fromBluetoothName("AirPods Pro") == nil)
    }

    @Test("Decode B9X EVA 0x13 telemetry packet with negative temperature and flags")
    func decodeTelemetryB9XEVA() {
        let packet = Data([
            0x13, 11, 0x12, 175, 57, 0, 0,
            UInt8(bitPattern: Int8(-3)), 6, 42,
            175, 3, 56, 80, 0xFF, 3, 4,
            0b1100_1101, 0, 45
        ])

        var state = CoolerDeviceState(model: .b9x)
        let event = CoolerProtocolCodec.apply(packet: packet, to: &state)

        #expect(event != nil)
        #expect(state.skin == CoolerSkin(model: .b9x, ipType: 11))
        #expect(state.runMode == .manual)
        #expect(state.powerTier == .pd30WOrAbove)
        #expect(state.overClockUsable == true)
        #expect(state.coldLevel == 175)
        #expect(state.windLevel == 5700)
        #expect(state.temperatureInteger == -3)
        #expect(state.temperatureDecimal == 6)
        #expect(state.formattedTemperature == "-3.6")
        #expect(state.temperatureCelsius == -3.6)
        #expect(state.hotSurfaceTemperature == 42)
        #expect(state.fanRPM == 5680)
        #expect(state.lightState == true)
        #expect(state.ledType == .rainbow)
        #expect(state.quickSwitchRunMode == .custom)
        #expect(state.coldProtectionSettingEnabled == true)
        #expect(state.timedShutdownMode == .repeatEveryTime)
        #expect(state.timedShutdownRunning == true)
        #expect(state.timedCountdownInSeconds == true)
        #expect(state.freezeModeEnabled == true)
        #expect(state.timeCountdown == 45)
        #expect(state.coolingStrength == .extreme)
    }

    @Test("Decode B8X experimental mode 0x13 packet and encode 0x20 command")
    func decodeAndEncodeB8X() {
        // B8X (ipType=4 Danheng), runMode=3 (experimental), ocLevel=2, coldLevel=175, windLevel=4800,
        // targetTemp=10, temp=4.5°C, hot=39°C, speed=4790, light=0xFF, ledType=5, quickSwitch=0
        let packet = Data([
            0x13, 4, 0x32, 175, 48, 0, 10,
            4, 5, 39,
            175, 2, 47, 90, 0xFF, 5, 0,
            0b0000_0001, 0, 0
        ])

        var state = CoolerDeviceState(model: .b8x)
        let event = CoolerProtocolCodec.apply(packet: packet, to: &state)
        #expect(event != nil)
        #expect(state.model == .b8x)
        #expect(state.ipTypeRaw == 4)
        #expect(state.runMode == .experimental)
        #expect(state.targetTemperature == 10)
        #expect(state.windLevel == 4800)
        #expect(state.fanRPM == 4790)
        #expect(state.temperatureCelsius == 4.5)
        #expect(state.freezeModeEnabled == false)

        let expCmd = CoolerProtocolCodec.setRunMode(
            model: .b8x,
            runMode: .experimental,
            targetTemperature: 8,
            windLevel: 5000,
            coldLevel: 175,
            windLevelOverclock: 5000,
            coldLevelOverclock: 175
        )
        #expect([UInt8](expCmd) == [0x20, 0x03, 175, 50, 0, 8, 175, 50, 0])
    }

    @Test("Decode and encode B6X 0x13 telemetry and 0x21/0x23 commands")
    func decodeAndEncodeB6X() {
        // B6X ipType=1 (OnePiece), temp=12.4°C, rawMode=0 (smart), oc=0xFF,
        // windLevel=5020 (b[6]=50, b[18]=20), cold=125, light=0xFF, targetTemp=8,
        // speed=5430 (b[11]=54, b[10]=30), windOC=5500 (b[12]=55, b[19]=0), coldOC=178,
        // windRun=3, coldRun=178, hot=38, flags=0x01 (coldProt=true)
        let packet = Data([
            0x13, 1, 12, 4, 0, 0xFF, 50, 125, 0xFF, 8,
            30, 54, 55, 178, 3, 178, 38, 0x01, 20, 0
        ])
        var state = CoolerDeviceState(model: .b6x)
        let event = CoolerProtocolCodec.apply(packet: packet, to: &state)
        #expect(event != nil)
        #expect(state.ipTypeRaw == 1)
        #expect(state.temperatureCelsius == 12.4)
        #expect(state.runMode == .smart)
        #expect(state.overClockUsable == true)
        #expect(state.windLevel == 5020)
        #expect(state.fanRPM == 5430)
        #expect(state.windLevelOverclock == 5500)
        #expect(state.coldProtectionSettingEnabled == true)

        let smartCmd = CoolerProtocolCodec.setRunMode(
            model: .b6x,
            runMode: .smart,
            targetTemperature: 8,
            windLevel: 4500,
            coldLevel: 125,
            windLevelOverclock: 5500,
            coldLevelOverclock: 178
        )
        #expect([UInt8](smartCmd) == [0x21, 8, 125, 45, 178, 55, 0, 0, 0])

        let fixedCmd = CoolerProtocolCodec.setRunMode(
            model: .b6x,
            runMode: .manual,
            targetTemperature: 0,
            windLevel: 5200,
            coldLevel: 178,
            windLevelOverclock: 5200,
            coldLevelOverclock: 178
        )
        #expect([UInt8](fixedCmd) == [0x23, 178, 52, 0])
    }

    @Test("Encode B9X custom curve 0x20 mode 4 command and decode 0x22 response")
    func customCurveEncodeDecode() {
        let curve = [1, 2, 2, 3, 5, 6, 7, 8, 9]
        let cmd = CoolerProtocolCodec.setCustomCurveLevels(curve)
        #expect([UInt8](cmd) == [0x20, 0x04, 1, 2, 2, 3, 5, 6, 7, 8, 9])

        var state = CoolerDeviceState(model: .b9x)
        let response = Data([0x22, 0x04, 1, 2, 2, 3, 5, 6, 7, 8, 9])
        let event = CoolerProtocolCodec.apply(packet: response, to: &state)
        #expect(event == .customCurveUpdated(curve))
        #expect(state.runModeCustomLevels == curve)
    }

    @Test("Encode multi-packet LED command with checksum and decode 0x51 packets")
    func ledMultiPacketEncodeDecode() {
        let colors = CoolerRGBColor.defaultPalette
        let packets = CoolerProtocolCodec.setLedColor(
            ledType: .breath,
            period: 5,
            colors: colors,
            brightness: 85,
            isColorful: nil
        )
        #expect(packets.count == 3)
        #expect(packets[0].count == 20)
        #expect(packets[1].count == 20)
        #expect([UInt8](packets[2]) == [0x51, 5])

        let p1 = [UInt8](packets[0])
        let sum1 = p1.dropLast().reduce(0) { $0 + Int(Int8(bitPattern: $1)) } & 0xFF
        #expect(p1[19] == UInt8(sum1))

        var r1 = p1
        r1[0] = 0x51
        var r2 = [UInt8](packets[1])
        r2[0] = 0x51

        var state = CoolerDeviceState()
        _ = CoolerProtocolCodec.apply(packet: Data(r1), to: &state)
        let event2 = CoolerProtocolCodec.apply(packet: Data(r2), to: &state)
        #expect(state.ledData?.ledType == .breath)
        #expect(state.ledData?.period == 5)
        #expect(state.ledData?.brightness == 85)
        #expect(state.ledData?.colors == colors)
        #expect(event2 != nil)
    }

    @Test("Encode & decode timed shutdown and MAC address")
    func timedShutdownAndMac() {
        let cmd = CoolerProtocolCodec.setTimedShutdown(enabled: true, mode: .repeatEveryTime, hour: 1, minute: 30)
        #expect([UInt8](cmd) == [0x60, 0x01, 0x01, 0x00, 90])

        var state = CoolerDeviceState()
        _ = CoolerProtocolCodec.apply(packet: Data([0x61, 0x01, 0x01, 0x00, 90]), to: &state)
        #expect(state.timedShutdownMode == .repeatEveryTime)
        #expect(state.timedShutdownRunning == true)
        #expect(state.timedShutdownMinutes == 90)

        _ = CoolerProtocolCodec.apply(packet: Data([0x24, 0x66, 0x55, 0x44, 0x33, 0x22, 0x11]), to: &state)
        #expect(state.macAddress == "11:22:33:44:55:66")
    }

    @Test("Resolve official APK device_slogan_bxx subtitles and newly integrated skins")
    func resolveEvaCollaborationSkins() {
        let b9xRei = CoolerSkin(model: .b9x, ipType: 11)
        #expect(b9xRei.subtitle == "吸风强散热，智能稳控温")
        #expect(b9xRei.artworkImageName == "device_bg_b9x_11_alpha")

        let b8xAsuka = CoolerSkin(model: .b8x, ipType: 3)
        #expect(b8xAsuka.displayName == "B8X EVA 明日香联名款")
        #expect(b8xAsuka.badgeText == "B8X · EVA-02")
        #expect(b8xAsuka.subtitle == "智控骤冷，革新吸风")
        #expect(b8xAsuka.deviceImageName == "device_ic_b8x_3")
        #expect(b8xAsuka.artworkImageName == "device_bg_b8x_3")

        let b8xPandaer = CoolerSkin(model: .b8x, ipType: 6)
        #expect(b8xPandaer.artworkImageName == "device_bg_b8x_6")
        #expect(b8xPandaer.deviceImageName == "device_ic_b8x_6")

        let b7xUnit01 = CoolerSkin(model: .b7x, ipType: 3)
        #expect(b7xUnit01.displayName == "B7X EVA 初号机联名款")
        #expect(b7xUnit01.badgeText == "B7X · EVA-01")
        #expect(b7xUnit01.subtitle == "Flyoc™变频制冷技术")
        #expect(b7xUnit01.deviceImageName == "device_ic_b7x_3")
        #expect(b7xUnit01.artworkImageName == "device_bg_b7x_3")

        let b6xHI3 = CoolerSkin(model: .b6x, ipType: 2)
        #expect(b6xHI3.subtitle == "Flyoc™变频制冷技术")
        #expect(b6xHI3.artworkImageName == "device_bg_b6x_2")

        let b6White = CoolerSkin(model: .b6, ipType: 9)
        #expect(b6White.deviceImageName == "device_ic_b6_9")
        #expect(b6White.subtitle == "Flyoc™变频制冷技术")

        #expect(CoolerModel.b5x.defaultSubtitle == "超频制冷，冰力再加50%")
        #expect(CoolerModel.b3.defaultSubtitle == "悬浮散热，无级制冷")
    }

    @Test("Verify B5/B5X smart, manual, and overclock commands against official APK")
    func verifyB5SeriesAndColdLevels() {
        #expect(CoolerModel.b9x.nonOverclockColdLevel == 92)
        #expect(CoolerModel.b8x.nonOverclockColdLevel == 92)
        #expect(CoolerModel.b7x.nonOverclockColdLevel == 104)
        #expect(CoolerModel.b7.nonOverclockColdLevel == 104)

        let presets = CoolerModel.b5x.smartPresets
        #expect(presets.count == 3)
        #expect(presets.map(\.id) == ["quiet", "standard", "extreme"])

        let stdCmd = CoolerProtocolCodec.setSmartMode(preset: presets[1], model: .b5x)
        #expect([UInt8](stdCmd) == [0x21, 16, 115, 95, 153, 95])

        let ocManual = CoolerModel.b5x.manualPresets[2]
        let ocCmd = CoolerProtocolCodec.setManualMode(preset: ocManual, model: .b5x)
        #expect([UInt8](ocCmd) == [0x23, 173, 134])

        let manualSlider = CoolerProtocolCodec.setRunMode(
            model: .b5x,
            runMode: .manual,
            targetTemperature: 0,
            windLevel: 88,
            coldLevel: 115,
            windLevelOverclock: 88,
            coldLevelOverclock: 115
        )
        #expect([UInt8](manualSlider) == [0x22, 115, 88])

        var state = CoolerDeviceState(model: .b5x)
        state.runMode = .smart
        state.targetTemperature = 16
        state.windLevel = 115
        state.windLevelOverclock = 134
        #expect(state.activeSmartPreset?.id == "extreme")
    }
}
