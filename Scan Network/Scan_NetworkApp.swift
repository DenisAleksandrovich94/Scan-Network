import SwiftUI
import CoreData

@main
struct Scan_NetworkApp: App {
    let persistentContainer = PersistenceController.shared
    
    var body: some Scene {
        WindowGroup {
            ScanView()
                .environment(\.managedObjectContext, persistentContainer.container.viewContext)
               
        }
    }
}



