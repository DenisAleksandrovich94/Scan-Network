import SwiftUI
import CoreData

struct HistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel: HistoryViewModel
    @State private var selectedHistory: ScanHistory?
    
    init() {
        let context = PersistenceController.shared.container.viewContext
        _viewModel = StateObject(wrappedValue: HistoryViewModel(context: context))
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.historyItems.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("История пуста")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Выполните сканирование, чтобы создать запись в истории")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else {
                    List(viewModel.historyItems, id: \.objectID) { history in
                        NavigationLink(destination: HistoryDetailView(history: history)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Image(systemName: history.scanType == "LAN" ? "network" : "antenna.radiowaves.left.and.right")
                                            .foregroundColor(history.scanType == "LAN" ? .green : .yellow)
                                            .font(.title3)
                                        
                                        Text(history.scanType ?? "Unknown")
                                            .font(.headline)
                                            .foregroundColor(history.scanType == "LAN" ? .green : .yellow)
                                    }
                                    
                                    if let timestamp = history.timestamp {
                                        Text(timestamp, style: .date)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                        
                                        Text(timestamp, style: .time)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    if let devices = history.devices as? Set<Device> {
                                        Text("Устройств: \(devices.count)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    viewModel.deleteHistory(history)
                                }) {
                                    Image(systemName: "trash")
                                        .font(.title3)
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("История поисков")
            .onAppear {
                viewModel.fetchHistory()
            }
        }
    }
}

#Preview {
    HistoryView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

