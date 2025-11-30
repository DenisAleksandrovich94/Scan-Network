import CoreData
import Combine

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published var historyItems: [ScanHistory] = []

    private let historyRepository: HistoryRepository
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
        self.historyRepository = HistoryRepository(context: context)
        fetchHistory()
    }

    // ✅ Загрузка истории
    func fetchHistory() {
        do {
            historyItems = try historyRepository.fetchAllHistory()
        } catch {
            print("❌ Ошибка загрузки истории: \(error)")
        }
    }

    // ✅ Удаление записи истории
    func deleteHistory(_ history: ScanHistory) {
        do {
            try historyRepository.deleteHistory(history)
            fetchHistory()
        } catch {
            print("❌ Ошибка удаления истории: \(error)")
        }
    }
}

