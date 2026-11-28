@preconcurrency import CoreBluetooth
import FlydigiCoolerProtocol
import Foundation

public struct DiscoveredCoolerDevice: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let name: String
    public let rssi: Int
    public let detectedModel: CoolerModel?
    public let isFlydigiHardware: Bool
    public let lastSeen: Date

    public init(
        id: UUID,
        name: String,
        rssi: Int,
        detectedModel: CoolerModel?,
        isFlydigiHardware: Bool,
        lastSeen: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.rssi = rssi
        self.detectedModel = detectedModel
        self.isFlydigiHardware = isFlydigiHardware
        self.lastSeen = lastSeen
    }
}

public struct BLEPacketLogEntry: Identifiable, Sendable {
    public enum Direction: String, Sendable {
        case tx = "TX"
        case rx = "RX"
        case info = "INFO"
    }

    public let id = UUID()
    public let timestamp: Date
    public let direction: Direction
    public let hex: String
    public let note: String

    public init(timestamp: Date = Date(), direction: Direction, data: Data? = nil, note: String) {
        self.timestamp = timestamp
        self.direction = direction
        if let data {
            self.hex = data.map { String(format: "%02X", $0) }.joined(separator: " ")
        } else {
            self.hex = ""
        }
        self.note = note
    }
}

public enum BLEConnectionPhase: Equatable, Sendable {
    case bluetoothUnavailable(String)
    case disconnected
    case scanning
    case connecting(String)
    case discoveringServices
    case connected
}

@MainActor
@Observable
public final class CoolerBluetoothManager: NSObject {
    public private(set) var phase: BLEConnectionPhase = .disconnected
    public private(set) var bluetoothState: CBManagerState = .unknown
    public private(set) var discoveredDevices: [DiscoveredCoolerDevice] = []
    public private(set) var packetLogs: [BLEPacketLogEntry] = []

    public var showAllBLEDevices: Bool = false {
        didSet {
            if case .scanning = phase {
                restartScan()
            }
        }
    }

    public var onPacketReceived: ((Data) -> Void)?
    public var onPeripheralConnected: ((_ identifier: UUID, _ name: String) -> Void)?
    public var onPeripheralDisconnected: ((_ userInitiated: Bool) -> Void)?
    public var onBluetoothPoweredOn: (() -> Void)?
    public var onRSSIUpdated: ((Int) -> Void)?

    private var centralManager: CBCentralManager!
    private var peripheralsByID: [UUID: CBPeripheral] = [:]
    private var activePeripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var readCharacteristic: CBCharacteristic?

    private var writeQueue: [Data] = []
    private var isDrainingQueue = false
    private var lastWriteDate: Date = .distantPast
    private var rssiTimer: Timer?
    private var handshakeTasks: [Task<Void, Never>] = []
    private var connectTimeoutTask: Task<Void, Never>?

    private let serviceUUID = CBUUID(string: CoolerConstants.serviceUUIDString)
    private let writeUUID = CBUUID(string: CoolerConstants.writeCharacteristicUUIDString)
    private let readUUID = CBUUID(string: CoolerConstants.readCharacteristicUUIDString)

    private var pendingAutoConnectUUID: UUID?
    private var userInitiatedDisconnect = false

    public override init() {
        super.init()
        self.centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    public var isConnected: Bool {
        phase == .connected
    }

    public var isScanning: Bool {
        if case .scanning = phase { return true }
        return false
    }

    public func startScan(autoConnectUUID: UUID? = nil) {
        pendingAutoConnectUUID = autoConnectUUID
        guard centralManager.state == .poweredOn else {
            updatePhaseForBluetoothState(centralManager.state)
            return
        }

        // Cancel any lingering half-open/offline connection attempt so a fresh scan can discover the device again.
        if let active = activePeripheral, phase != .connected {
            centralManager.cancelPeripheralConnection(active)
            cleanupConnectionState()
        }

        discoveredDevices.removeAll()

        let connected = centralManager.retrieveConnectedPeripherals(withServices: [serviceUUID])
        for p in connected {
            peripheralsByID[p.identifier] = p
            let name = p.name ?? "Flydigi Cooler"
            let model = CoolerModel.fromBluetoothName(name)
            let entry = DiscoveredCoolerDevice(
                id: p.identifier,
                name: name,
                rssi: -50,
                detectedModel: model,
                isFlydigiHardware: model != nil || name.localizedCaseInsensitiveContains("Flydigi")
            )
            upsertDiscovered(entry)
            if let target = autoConnectUUID, p.identifier == target {
                pendingAutoConnectUUID = nil
                connect(to: p.identifier)
                return
            }
        }

        phase = .scanning
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        if let autoConnectUUID {
            log(.info, note: "开始扫描并等待自动重连上次设备 (\(autoConnectUUID.uuidString.prefix(8)))")
        } else {
            log(.info, note: "开始扫描飞智散热器蓝牙设备")
        }
    }

    public func stopScan(clearAutoConnect: Bool = true) {
        if clearAutoConnect {
            pendingAutoConnectUUID = nil
        }
        centralManager.stopScan()
        if case .scanning = phase {
            phase = .disconnected
        }
    }

    private func restartScan() {
        let target = pendingAutoConnectUUID
        stopScan(clearAutoConnect: false)
        startScan(autoConnectUUID: target)
    }

    public func connect(to deviceID: UUID) {
        guard let peripheral = peripheralsByID[deviceID] else { return }
        userInitiatedDisconnect = false
        pendingAutoConnectUUID = nil
        centralManager.stopScan()
        connectTimeoutTask?.cancel()
        activePeripheral = peripheral
        peripheral.delegate = self
        phase = .connecting(peripheral.name ?? "Flydigi Cooler")
        log(.info, note: "正在连接 \(peripheral.name ?? deviceID.uuidString)...")
        centralManager.connect(peripheral, options: nil)

        connectTimeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard let self, !Task.isCancelled else { return }
            guard self.phase != .connected, self.activePeripheral?.identifier == deviceID else { return }
            self.log(.info, note: "连接超时，取消等待并准备重新扫描")
            self.centralManager.cancelPeripheralConnection(peripheral)
            self.cleanupConnectionState()
            self.phase = .disconnected
            self.onPeripheralDisconnected?(false)
        }
    }

    public func disconnect() {
        userInitiatedDisconnect = true
        pendingAutoConnectUUID = nil
        cancelHandshakeAndTimers()
        writeQueue.removeAll()
        if let peripheral = activePeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        cleanupConnectionState()
        phase = .disconnected
        onPeripheralDisconnected?(true)
    }

    public func enqueueWrite(_ data: Data, note: String = "") {
        guard activePeripheral != nil, writeCharacteristic != nil else { return }
        writeQueue.append(data)
        log(.tx, data: data, note: note)
        drainWriteQueueIfNeeded()
    }

    public func enqueueWrites(_ packets: [Data], note: String = "") {
        for pkt in packets {
            enqueueWrite(pkt, note: note)
        }
    }

    public func clearLogs() {
        packetLogs.removeAll()
    }

    private func drainWriteQueueIfNeeded() {
        guard !isDrainingQueue else { return }
        isDrainingQueue = true

        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isDrainingQueue = false }

            while !self.writeQueue.isEmpty {
                guard let peripheral = self.activePeripheral,
                      let char = self.writeCharacteristic,
                      peripheral.state == .connected else {
                    self.writeQueue.removeAll()
                    break
                }

                let elapsed = Date().timeIntervalSince(self.lastWriteDate)
                if elapsed < CoolerConstants.writeThrottleInterval {
                    let delayNs = UInt64((CoolerConstants.writeThrottleInterval - elapsed) * 1_000_000_000)
                    try? await Task.sleep(nanoseconds: delayNs)
                }

                guard !self.writeQueue.isEmpty else { break }
                let packet = self.writeQueue.removeFirst()
                let writeType: CBCharacteristicWriteType = char.properties.contains(.writeWithoutResponse)
                    ? .withoutResponse
                    : .withResponse
                peripheral.writeValue(packet, for: char, type: writeType)
                self.lastWriteDate = Date()
            }
        }
    }

    private func runPostConnectHandshake(for peripheral: CBPeripheral) {
        cancelHandshakeAndTimers()
        let model = CoolerModel.fromBluetoothName(peripheral.name) ?? .b9x

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            self.enqueueWrite(CoolerProtocolCodec.openReadNotification(), note: "开启状态通知 (0x13)")
            try? await Task.sleep(nanoseconds: 80_000_000)
            guard !Task.isCancelled else { return }
            self.enqueueWrite(CoolerProtocolCodec.requestMacAddress(), note: "查询 MAC 地址 (0x24)")
            try? await Task.sleep(nanoseconds: 80_000_000)
            guard !Task.isCancelled else { return }
            self.enqueueWrite(CoolerProtocolCodec.requestUUID(), note: "查询设备 UUID (0xA5 A0)")

            if model.supportsTimedShutdown {
                try? await Task.sleep(nanoseconds: 80_000_000)
                guard !Task.isCancelled else { return }
                self.enqueueWrite(CoolerProtocolCodec.readTimedShutdown(), note: "查询定时关机 (0x61)")
            }

            if model.supportsRGBEffects {
                try? await Task.sleep(nanoseconds: 80_000_000)
                guard !Task.isCancelled else { return }
                self.enqueueWrite(CoolerProtocolCodec.requestLedColor(ledType: 0), note: "查询当前灯效 (0x51)")
            }

            if model == .b9x {
                try? await Task.sleep(nanoseconds: 80_000_000)
                guard !Task.isCancelled else { return }
                self.enqueueWrite(CoolerProtocolCodec.requestRunModeParams(mode: 4), note: "查询自由变频曲线 (0x22 04)")
            }
        }
        handshakeTasks.append(task)

        rssiTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.activePeripheral?.readRSSI()
            }
        }
    }

    private func cancelHandshakeAndTimers() {
        connectTimeoutTask?.cancel()
        connectTimeoutTask = nil
        for task in handshakeTasks { task.cancel() }
        handshakeTasks.removeAll()
        rssiTimer?.invalidate()
        rssiTimer = nil
    }

    private func cleanupConnectionState() {
        cancelHandshakeAndTimers()
        activePeripheral = nil
        writeCharacteristic = nil
        readCharacteristic = nil
    }

    private func upsertDiscovered(_ device: DiscoveredCoolerDevice) {
        if let idx = discoveredDevices.firstIndex(where: { $0.id == device.id }) {
            discoveredDevices[idx] = device
        } else {
            discoveredDevices.append(device)
        }
        discoveredDevices.sort { lhs, rhs in
            let lKnown = lhs.detectedModel != nil
            let rKnown = rhs.detectedModel != nil
            if lKnown != rKnown { return lKnown }
            if lhs.isFlydigiHardware != rhs.isFlydigiHardware { return lhs.isFlydigiHardware }
            return lhs.rssi > rhs.rssi
        }
    }

    private func updatePhaseForBluetoothState(_ state: CBManagerState) {
        switch state {
        case .poweredOn:
            if case .bluetoothUnavailable = phase {
                phase = .disconnected
            }
        case .poweredOff:
            cleanupConnectionState()
            phase = .bluetoothUnavailable("蓝牙未开启，请在系统设置中打开蓝牙")
        case .unauthorized:
            cleanupConnectionState()
            phase = .bluetoothUnavailable("未获得蓝牙权限，请在「系统设置 → 隐私与安全性 → 蓝牙」中授权")
        case .unsupported:
            cleanupConnectionState()
            phase = .bluetoothUnavailable("当前 Mac 不支持低功耗蓝牙 (BLE)")
        case .resetting:
            phase = .bluetoothUnavailable("蓝牙服务正在重置...")
        default:
            phase = .bluetoothUnavailable("正在初始化蓝牙...")
        }
    }

    private func log(_ direction: BLEPacketLogEntry.Direction, data: Data? = nil, note: String) {
        packetLogs.append(BLEPacketLogEntry(direction: direction, data: data, note: note))
        if packetLogs.count > 160 {
            packetLogs.removeFirst(packetLogs.count - 160)
        }
    }
}

extension CoolerBluetoothManager: CBCentralManagerDelegate {
    nonisolated public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = central.state
        Task { @MainActor in
            self.bluetoothState = state
            self.updatePhaseForBluetoothState(state)
            if state == .poweredOn {
                if let autoUUID = self.pendingAutoConnectUUID {
                    self.startScan(autoConnectUUID: autoUUID)
                } else {
                    self.onBluetoothPoweredOn?()
                }
            }
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name
        let rssiVal = RSSI.intValue
        let advertisedUUIDs = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        let hasService = advertisedUUIDs.contains(CBUUID(string: CoolerConstants.serviceUUIDString))
        let pid = peripheral.identifier

        Task { @MainActor in
            self.peripheralsByID[pid] = peripheral
            let isTargetAutoConnect = self.pendingAutoConnectUUID == pid
            let detectedModel = CoolerModel.fromBluetoothName(name)
            let isFlydigi = detectedModel != nil || (name?.localizedCaseInsensitiveContains("Flydigi") == true) || hasService
            guard self.showAllBLEDevices || isFlydigi || isTargetAutoConnect else { return }

            let displayName = name ?? "未知蓝牙设备 (\(pid.uuidString.prefix(6)))"
            self.upsertDiscovered(
                DiscoveredCoolerDevice(
                    id: pid,
                    name: displayName,
                    rssi: rssiVal == 127 ? -99 : rssiVal,
                    detectedModel: detectedModel,
                    isFlydigiHardware: isFlydigi || isTargetAutoConnect
                )
            )

            if isTargetAutoConnect {
                self.pendingAutoConnectUUID = nil
                self.connect(to: pid)
            }
        }
    }

    nonisolated public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        let name = peripheral.name ?? "Flydigi Cooler"
        let pid = peripheral.identifier
        Task { @MainActor in
            self.phase = .discoveringServices
            self.log(.info, note: "GATT 已连接 (\(name))，正在发现服务 FFE0...")
            peripheral.discoverServices([self.serviceUUID])
            self.onPeripheralConnected?(pid, name)
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        let msg = error?.localizedDescription ?? "未知错误"
        Task { @MainActor in
            let wasUserInitiated = self.userInitiatedDisconnect
            self.userInitiatedDisconnect = false
            self.log(.info, note: "连接失败: \(msg)")
            self.cleanupConnectionState()
            self.phase = .disconnected
            self.onPeripheralDisconnected?(wasUserInitiated)
        }
    }

    nonisolated public func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        let msg = error?.localizedDescription ?? "正常断开"
        Task { @MainActor in
            let wasUserInitiated = self.userInitiatedDisconnect
            self.userInitiatedDisconnect = false
            self.log(.info, note: "设备已断开: \(msg)")
            self.cleanupConnectionState()
            self.phase = .disconnected
            self.onPeripheralDisconnected?(wasUserInitiated)
        }
    }
}

extension CoolerBluetoothManager: CBPeripheralDelegate {
    nonisolated public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        let services = peripheral.services ?? []
        let errMsg = error?.localizedDescription
        Task { @MainActor in
            if let errMsg {
                self.log(.info, note: "发现服务出错: \(errMsg)")
                return
            }
            for service in services where service.uuid == self.serviceUUID {
                peripheral.discoverCharacteristics([self.writeUUID, self.readUUID], for: service)
            }
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        let chars = service.characteristics ?? []
        let errMsg = error?.localizedDescription
        Task { @MainActor in
            if let errMsg {
                self.log(.info, note: "发现特征出错: \(errMsg)")
                return
            }
            for ch in chars {
                if ch.uuid == self.writeUUID {
                    self.writeCharacteristic = ch
                } else if ch.uuid == self.readUUID {
                    self.readCharacteristic = ch
                    peripheral.setNotifyValue(true, for: ch)
                }
            }
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateNotificationStateFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        let isNotifying = characteristic.isNotifying
        let errMsg = error?.localizedDescription
        Task { @MainActor in
            if let errMsg {
                self.log(.info, note: "开启通知失败: \(errMsg)")
                return
            }
            if isNotifying {
                self.connectTimeoutTask?.cancel()
                self.connectTimeoutTask = nil
                self.phase = .connected
                self.log(.info, note: "已订阅 0xFFE4 通知通道，同步设备状态...")
                self.runPostConnectHandshake(for: peripheral)
            }
        }
    }

    nonisolated public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        guard let value = characteristic.value else { return }
        Task { @MainActor in
            let firstByte = value.first.map { String(format: "0x%02X", $0) } ?? "--"
            if value.first != 0x13 {
                self.log(.rx, data: value, note: "收到通知 \(firstByte)")
            }
            self.onPacketReceived?(value)
        }
    }

    nonisolated public func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        let rssiVal = RSSI.intValue
        Task { @MainActor in
            self.onRSSIUpdated?(rssiVal)
        }
    }
}
