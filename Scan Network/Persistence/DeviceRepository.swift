import CoreData

final class DeviceRepository {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // ✅ Сохранение одного устройства
    @discardableResult
    func saveDevice(name: String, ipAddress: String, macAddress: String, type: String, deviceId: UUID? = nil, rssi: Int16 = 0) throws -> Device {
        let device = Device(context: context)
        device.name = name
        device.ipAddress = ipAddress
        device.macAddres = macAddress
        device.type = type
        device.rssi = rssi
        device.timestamp = Date()
        device.id = deviceId ?? UUID()

        try context.save()
        return device
    }

    // ✅ Удаление
    func deleteDevice(_ device: Device) throws {
        context.delete(device)
        try context.save()
    }

    // ✅ Очистка всех (для будущего)
    func deleteAll() throws {
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "Device")
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        try context.execute(deleteRequest)
        context.refreshAllObjects()
    }
}
