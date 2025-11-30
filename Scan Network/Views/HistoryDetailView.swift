import SwiftUI
import CoreData

struct HistoryDetailView: View {
    let history: ScanHistory
    @Environment(\.managedObjectContext) private var viewContext
    
    private var devices: [Device] {
        guard let devicesSet = history.devices as? Set<Device> else { return [] }
        return Array(devicesSet).sorted { device1, device2 in
            guard let timestamp1 = device1.timestamp, let timestamp2 = device2.timestamp else {
                return false
            }
            return timestamp1 > timestamp2
        }
    }
    
    var body: some View {
        List {
            Section(header: Text("Информация о сканировании")) {
                HStack {
                    Text("Тип:")
                        .font(.headline)
                    Spacer()
                    Text(history.scanType ?? "Unknown")
                        .foregroundColor(history.scanType == "LAN" ? .green : .yellow)
                }
                
                if let timestamp = history.timestamp {
                    HStack {
                        Text("Дата:")
                            .font(.headline)
                        Spacer()
                        Text(timestamp, style: .date)
                    }
                    
                    HStack {
                        Text("Время:")
                            .font(.headline)
                        Spacer()
                        Text(timestamp, style: .time)
                    }
                }
                
                HStack {
                    Text("Количество устройств:")
                        .font(.headline)
                    Spacer()
                    Text("\(devices.count)")
                        .foregroundColor(.secondary)
                }
            }
            
            Section(header: Text("Найденные устройства")) {
                if devices.isEmpty {
                    HStack {
                        Spacer()
                        Text("Устройства не найдены")
                            .foregroundColor(.secondary)
                            .padding()
                        Spacer()
                    }
                } else {
                    ForEach(devices, id: \.objectID) { device in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: history.scanType == "LAN" ? "network" : "antenna.radiowaves.left.and.right")
                                    .foregroundColor(history.scanType == "LAN" ? .green : .yellow)
                                    .font(.title3)
                                
                                Text(device.name ?? "Unknown Device")
                                    .font(.headline)
                                
                                Spacer()
                            }
                            
                            if let ipAddress = device.ipAddress, !ipAddress.isEmpty {
                                HStack {
                                    Text("IP:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(ipAddress)
                                        .font(.caption)
                                }
                            }
                            
                            if let macAddress = device.macAddres, !macAddress.isEmpty {
                                HStack {
                                    Text("MAC:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(macAddress)
                                        .font(.caption)
                                }
                            }
                            
                            if let type = device.type {
                                HStack {
                                    Text("Тип:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(type)
                                        .font(.caption)
                                }
                            }
                            
                            if let timestamp = device.timestamp {
                                HStack {
                                    Text("Обнаружено:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(timestamp, style: .time)
                                        .font(.caption)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Детали поиска")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let history = ScanHistory(context: context)
    history.id = UUID()
    history.timestamp = Date()
    history.scanType = "LAN"
    
    return HistoryDetailView(history: history)
        .environment(\.managedObjectContext, context)
}

