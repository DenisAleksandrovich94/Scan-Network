import CoreData

final class HistoryRepository {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // ✅ Создание новой записи истории
    func createScanHistory(scanType: String) throws -> ScanHistory {
        let history = ScanHistory(context: context)
        history.id = UUID()
        history.timestamp = Date()
        history.scanType = scanType
        try context.save()
        return history
    }

    // ✅ Получение всех записей истории
    func fetchAllHistory() throws -> [ScanHistory] {
        let request: NSFetchRequest<ScanHistory> = ScanHistory.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        return try context.fetch(request)
    }

    // ✅ Удаление записи истории
    func deleteHistory(_ history: ScanHistory) throws {
        context.delete(history)
        try context.save()
    }

    // ✅ Удаление всех записей истории
    func deleteAllHistory() throws {
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "ScanHistory")
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        try context.execute(deleteRequest)
        context.refreshAllObjects()
    }
}

