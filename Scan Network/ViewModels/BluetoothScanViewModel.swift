import CoreData
import Combine
import CoreBluetooth

@MainActor
final class BluetoothScanViewModel: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var devices: [Device] = []
    @Published var scanProgress: Float = 0.0
    @Published var bluetoothState: String = "Неизвестно"
    @Published var isBluetoothAvailable = false

    private let repository: DeviceRepository
    private let historyRepository: HistoryRepository
    private let context: NSManagedObjectContext
    private var currentScanHistory: ScanHistory?
    private var centralManager: CBCentralManager?
    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]
    private var scanTimer: Timer?
    private let scanDuration: TimeInterval = 30.0 // Длительность сканирования в секундах
    private var startTime: Date?
    
    init(context: NSManagedObjectContext) {
        self.context = context
        self.repository = DeviceRepository(context: context)
        self.historyRepository = HistoryRepository(context: context)
        super.init()
        initializeBluetooth()
        fetchDevices()
    }
    
    // ✅ Инициализация Bluetooth
    private func initializeBluetooth() {
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    // ✅ Запуск сканирования
    func startScanning() {
        guard !isScanning else { return }
        
        isScanning = true
        scanProgress = 0.0
        
        // Создаем новую запись истории
        do {
            currentScanHistory = try historyRepository.createScanHistory(scanType: "Bluetooth")
            // Очищаем только устройства текущего сканирования (не связанные с историей)
            clearCurrentScanDevices()
        } catch {
            print("❌ Ошибка создания истории: \(error)")
        }
        
        startBluetoothScan()
    }
    
    // ✅ Очистка устройств текущего сканирования (не связанных с историей)
    private func clearCurrentScanDevices() {
        let request: NSFetchRequest<Device> = Device.fetchRequest()
        request.predicate = NSPredicate(format: "scanHistory == nil")
        do {
            let devicesToDelete = try context.fetch(request)
            for device in devicesToDelete {
                context.delete(device)
            }
            try context.save()
            fetchDevices()
        } catch {
            print("❌ Ошибка очистки устройств: \(error)")
        }
    }
    
    // ✅ Остановка сканирования
    func stopScanning() {
        isScanning = false
        scanProgress = 0.0
        centralManager?.stopScan()
        scanTimer?.invalidate()
        scanTimer = nil
        startTime = nil
        discoveredPeripherals.removeAll()
    }
    
    // ✅ Запуск Bluetooth сканирования
    private func startBluetoothScan() {
        guard let centralManager = centralManager else { return }
        
        guard centralManager.state == .poweredOn else {
            print("❌ Bluetooth не доступен. Состояние: \(bluetoothState)")
            isScanning = false
            return
        }
        
        startTime = Date()
        discoveredPeripherals.removeAll()
        
        // Начинаем сканирование всех устройств
        // options: allowDuplicatesKey позволяет получать обновления для уже найденных устройств
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
        
        // Устанавливаем таймер для автоматической остановки сканирования
        scanTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateScanProgress()
        }
        
        // Автоматическая остановка через scanDuration секунд
        DispatchQueue.main.asyncAfter(deadline: .now() + scanDuration) { [weak self] in
            self?.finishScanning()
        }
    }
    
    // ✅ Обновление прогресса сканирования
    private func updateScanProgress() {
        guard let startTime = startTime else { return }
        let elapsed = Date().timeIntervalSince(startTime)
        scanProgress = Float(min(elapsed / scanDuration, 1.0))
    }
    
    // ✅ Завершение сканирования
    private func finishScanning() {
        stopScanning()
        fetchDevices()
    }
    
    // ✅ Обработка найденного устройства
    private func handleDiscoveredPeripheral(_ peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        // Проверяем, не добавляли ли мы уже это устройство
        if discoveredPeripherals[peripheral.identifier] != nil {
            return
        }
        
        discoveredPeripherals[peripheral.identifier] = peripheral
        
        // Получаем имя устройства
        let deviceName = peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "Unknown Device"
        
        // Получаем MAC адрес (если доступен через advertisementData)
        var macAddress = ""
        if let manufacturerData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data,
           manufacturerData.count >= 2 {
            // Первые 2 байта - это Company ID, остальные могут содержать MAC
            let hexString = manufacturerData.map { String(format: "%02X", $0) }.joined(separator: ":")
            macAddress = hexString
        }
        
        // Сохраняем устройство
        do {
            let savedDevice = try repository.saveDevice(
                name: deviceName,
                ipAddress: "", // Bluetooth не имеет IP адреса
                macAddress: macAddress.isEmpty ? peripheral.identifier.uuidString : macAddress,
                type: "Bluetooth",
                deviceId: peripheral.identifier,
                rssi: rssi.int16Value
            )
            
            // Связываем устройство с историей
            if let history = currentScanHistory {
                savedDevice.scanHistory = history
            }
            
            try context.save()
            fetchDevices()
        } catch {
            print("❌ Ошибка сохранения Bluetooth устройства: \(error)")
        }
    }

    // ✅ Удаление
    func deleteDevice(_ device: Device) {
        do {
            try repository.deleteDevice(device)
            fetchDevices()
        } catch {
            print("❌ Ошибка удаления: \(error)")
        }
    }

    // ✅ Загрузка устройств текущего сканирования (не связанных с историей или связанных с текущей историей)
    func fetchDevices() {
        let request: NSFetchRequest<Device> = Device.fetchRequest()
        if let currentHistory = currentScanHistory {
            // Показываем только устройства текущего сканирования
            request.predicate = NSPredicate(format: "scanHistory == %@", currentHistory)
        } else {
            // Показываем только устройства, не связанные с историей (текущее сканирование)
            request.predicate = NSPredicate(format: "scanHistory == nil")
        }
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        do {
            devices = try context.fetch(request)
        } catch {
            print("❌ Ошибка загрузки: \(error)")
        }
    }
}

// MARK: - CBCentralManagerDelegate
extension BluetoothScanViewModel: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .unknown:
            bluetoothState = "Неизвестно"
            isBluetoothAvailable = false
        case .resetting:
            bluetoothState = "Сброс"
            isBluetoothAvailable = false
        case .unsupported:
            bluetoothState = "Не поддерживается"
            isBluetoothAvailable = false
        case .unauthorized:
            bluetoothState = "Не авторизовано"
            isBluetoothAvailable = false
        case .poweredOff:
            bluetoothState = "Выключен"
            isBluetoothAvailable = false
            if isScanning {
                stopScanning()
            }
        case .poweredOn:
            bluetoothState = "Включен"
            isBluetoothAvailable = true
        @unknown default:
            bluetoothState = "Неизвестно"
            isBluetoothAvailable = false
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        // Получаем RSSI значение
        let rssiValue = RSSI.int16Value
        
        // Игнорируем устройства с очень слабым сигналом (опционально)
        // if rssiValue < -100 { return }
        
        handleDiscoveredPeripheral(peripheral, advertisementData: advertisementData, rssi: RSSI)
    }
}

