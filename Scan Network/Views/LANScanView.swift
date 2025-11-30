import SwiftUI
import CoreData

struct LANScanView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel: LANScanViewModel
    
    init() {
        let context = PersistenceController.shared.container.viewContext
        _viewModel = StateObject(wrappedValue: LANScanViewModel(context: context))
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Заголовок
            VStack(spacing: 8) {
                Image(systemName: "network")
                    .font(.system(size: 40))
                    .foregroundColor(.green)
                
                Text("LAN Сканирование")
                    .foregroundColor(.green)
                    .fontWeight(.medium)
                    .font(.title2)
            }
            .padding()
            
            // Анимация загрузки
            if viewModel.isScanning {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .green))
                        .scaleEffect(1.5)
                    
                    if viewModel.scanProgress > 0 {
                        ProgressView(value: viewModel.scanProgress)
                            .progressViewStyle(LinearProgressViewStyle())
                            .frame(width: 200)
                        
                        Text("Сканирование... \(Int(viewModel.scanProgress * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Сканирование...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
            }
            
            // Список устройств
            if viewModel.devices.isEmpty && !viewModel.isScanning {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "network.slash")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("Устройства не найдены")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Text("Нажмите кнопку для начала сканирования")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                Spacer()
            } else {
                List(viewModel.devices, id: \.objectID) { device in
                    HStack {
                        Image(systemName: "network")
                            .foregroundColor(.green)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(device.name ?? "Unknown Device")
                                .font(.headline)
                            
                            if let ipAddress = device.ipAddress, !ipAddress.isEmpty {
                                Text(ipAddress)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            HStack(spacing: 12) {
                                if let type = device.type {
                                    Text(type)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                if let timestamp = device.timestamp {
                                    Text(timestamp, style: .time)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            viewModel.deleteDevice(device)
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
            
            // Кнопка сканирования
            Button(action: {
                if viewModel.isScanning {
                    viewModel.stopScanning()
                } else {
                    viewModel.startScanning()
                }
            }) {
                HStack {
                    if viewModel.isScanning {
                        Image(systemName: "stop.fill")
                    } else {
                        Image(systemName: "magnifyingglass")
                    }
                    Text(viewModel.isScanning ? "Остановить" : "Сканировать")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(width: 200, height: 60)
                .background(viewModel.isScanning ? Color.red : Color.green)
                .cornerRadius(20)
            }
            .padding()
        }
     
    }
    
}



#Preview {
    LANScanView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

