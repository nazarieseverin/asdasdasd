import Combine
import SwiftUI

struct FieldTestView: View {
    @Bindable var store: PhoneStore
    let onDismiss: () -> Void

    enum FTMSection: String, CaseIterable, Identifiable {
        case dashboard = "Dashboard"
        case nr5g = "5G"
        case lte = "LTE"
        case all = "All Metrics"

        var id: String { rawValue }
    }

    @State private var selectedSection: FTMSection = .dashboard
    @State private var rsrp: Int = -87
    @State private var rsrq: Int = -9
    @State private var sinr: Double = 18.4
    @State private var rxPower: Int = -83
    @State private var lastUpdated = Date()

    private let timer = Timer.publish(every: 1.3, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Section", selection: $selectedSection) {
                        ForEach(FTMSection.allCases) { section in
                            Text(section.rawValue).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                }

                if selectedSection == .dashboard || selectedSection == .all {
                    Section("RAT & Serving Cell") {
                        metricRow("Radio Access", store.ratType)
                        metricRow("Carrier", store.carrierName)
                        metricRow("PLMN", "310-260")
                        metricRow("Connection Status", "Connected (RRC_CONNECTED)")
                        metricRow("Carrier Aggregation", "3CC Active (n77 + n41 + B66)")
                    }

                    Section {
                        metricRow("RSRP", "\(rsrp) dBm", highlight: signalColor)
                        metricRow("RSRQ", "\(rsrq) dB", highlight: .primary)
                        metricRow("SINR", String(format: "%.1f dB", sinr), highlight: .green)
                        metricRow("Rx Power", "\(rxPower) dBm", highlight: .primary)
                    } header: {
                        Text("Live RF Measurements")
                    } footer: {
                        Text("Updated \(lastUpdated.formatted(date: .omitted, time: .standard))")
                    }
                }

                if selectedSection == .nr5g || selectedSection == .all {
                    Section("5G NR Serving Cell Info") {
                        metricRow("Deployment", store.ratType)
                        metricRow("Band", "n77 (3700 MHz)")
                        metricRow("Bandwidth", "100 MHz")
                        metricRow("NR-ARFCN", "648672")
                        metricRow("Physical Cell ID (PCI)", "314")
                        metricRow("TAC", "41208")
                        metricRow("SSB Index", "4")
                    }
                }

                if selectedSection == .lte || selectedSection == .all {
                    Section("LTE Anchor / Cell Info") {
                        metricRow("Band", "Band 66 (AWS)")
                        metricRow("Bandwidth", "20 MHz")
                        metricRow("EARFCN", "66786")
                        metricRow("Physical Cell ID", "142")
                        metricRow("Cell Identity", "84921089")
                        metricRow("TAC", "41205")
                    }
                }

                if selectedSection == .all {
                    Section("SIM & Modem") {
                        metricRow("ICCID", store.iccid)
                        metricRow("IMEI", store.imei1)
                        metricRow("Modem Firmware", "3.42.01")
                    }
                }
            }
            .navigationTitle("Field Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onReceive(timer) { _ in
                rsrp = max(-115, min(-65, rsrp + Int.random(in: -2...2)))
                rsrq = max(-16, min(-5, rsrq + Int.random(in: -1...1)))
                sinr = max(2.0, min(28.0, sinr + Double.random(in: -0.9...0.9)))
                rxPower = rsrp + Int.random(in: 2...5)
                lastUpdated = Date()
            }
        }
    }

    private var signalColor: Color {
        if rsrp >= -85 { return .green }
        if rsrp >= -100 { return .orange }
        return .red
    }

    private func metricRow(_ key: String, _ value: String, highlight: Color = .secondary) -> some View {
        HStack {
            Text(key)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundStyle(highlight)
        }
    }
}
