import CoreData
import Combine

@MainActor
final class LANScanViewModel: NSObject, ObservableObject, MMLANScannerDelegate {
    @Published var isScanning = false
    @Published var devices: [Device] = []
    @Published var scanProgress: Float = 0.0

    private let repository: DeviceRepository
    private let historyRepository: HistoryRepository
    private let context: NSManagedObjectContext
    private var lanScanner: MMLANScanner?
    private var currentScanHistory: ScanHistory?
    
    init(context: NSManagedObjectContext) {
        self.context = context
        self.repository = DeviceRepository(context: context)
        self.historyRepository = HistoryRepository(context: context)
        super.init()
        fetchDevices()
    }

    // ✅ Запуск сканирования
    func startScanning() {
        guard !isScanning else { return }
        
        isScanning = true
        scanProgress = 0.0
        
        // Создаем новую запись истории
        do {
            currentScanHistory = try historyRepository.createScanHistory(scanType: "LAN")
            // Очищаем только устройства текущего сканирования (не связанные с историей)
            clearCurrentScanDevices()
        } catch {
            print("❌ Ошибка создания истории: \(error)")
        }
        
        startLANScan()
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
        lanScanner?.stop()
        lanScanner = nil
    }
    
    // ✅ Запуск LAN сканирования
    private func startLANScan() {
        lanScanner = MMLANScanner(delegate: self)
        lanScanner?.start()
    }
    
    // MARK: - MMLANScannerDelegate
    
    func lanScanDidFindNewDevice(_ device: MMDevice!) {
        guard let device = device else { return }
        
        let name = device.hostname ?? "Unknown Device"
        let ipAddress = device.ipAddress ?? ""
        let macAddress = device.macAddress ?? ""
        let type = "LAN"
        
        do {
            let savedDevice = try repository.saveDevice(
                name: name,
                ipAddress: ipAddress,
                macAddress: macAddress,
                type: type,
                deviceId: nil,
                rssi: 0
            )
            
            // Связываем устройство с историей
            if let history = currentScanHistory {
                savedDevice.scanHistory = history
            }
            
            try context.save()
            fetchDevices()
        } catch {
            print("❌ Ошибка сохранения устройства: \(error)")
        }
    }
    
    func lanScanDidFinishScanning(with status: MMLanScannerStatus) {
        isScanning = false
        scanProgress = 1.0
        fetchDevices()
    }
    
    func lanScanDidFailedToScan() {
        isScanning = false
        scanProgress = 0.0
        print("❌ Ошибка сканирования LAN")
    }
    
    func lanScanProgressPinged(_ pingedHosts: Float, from overallHosts: Int) {
        guard overallHosts > 0 else { return }
        scanProgress = pingedHosts / Float(overallHosts)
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

