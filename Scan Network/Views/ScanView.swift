import SwiftUI
import CoreData

struct ScanView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        TabView {
            LANScanView()
                .tabItem {
                    Label("LAN", systemImage: "network")
                }
            
            BluetoothScanView()
                .tabItem {
                    Label("Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                }
            
            HistoryView()
                .tabItem {
                    Label("История", systemImage: "clock.arrow.circlepath")
                }
        }
    }
}

#Preview {
    ScanView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
