import SwiftUI

struct MockSettingsSheet: View {
    @Bindable var store: PhoneStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Phone Layout") {
                    Picker("Style", selection: $store.layoutMode) {
                        ForEach(PhoneLayoutMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Liquid Glass Clarity")
                            Spacer()
                            Text(clarityDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $store.glassClarity, in: 0...1)
                    }

                    Picker("Dialer Backdrop", selection: $store.backdropStyle) {
                        ForEach(BackdropStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                } header: {
                    Text("iOS 27 Liquid Glass")
                } footer: {
                    Text("Mirrors Settings > Appearance > Liquid Glass clarity tuning between Ultra Clear and Frosted/Tinted.")
                }

                Section("Dialer Behavior & Feedback") {
                    Toggle("Keypad DTMF Tones", isOn: $store.tonesEnabled)
                    Toggle("Haptic Feedback", isOn: $store.hapticsEnabled)
                    Picker("On Normal Call", selection: $store.callActionMode) {
                        ForEach(CallActionMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    Toggle("*#0*# Opens Hardware Test Grid", isOn: $store.enableSamsung0Star)
                }

                Section("*#06# Device Info Values") {
                    LabeledContent("EID") {
                        TextField("EID", text: $store.eid)
                            .multilineTextAlignment(.trailing)
                            .font(.system(.caption, design: .monospaced))
                    }
                    LabeledContent("IMEI") {
                        TextField("IMEI", text: $store.imei1)
                            .multilineTextAlignment(.trailing)
                            .font(.system(.caption, design: .monospaced))
                    }
                    LabeledContent("IMEI2") {
                        TextField("IMEI2", text: $store.imei2)
                            .multilineTextAlignment(.trailing)
                            .font(.system(.caption, design: .monospaced))
                    }
                    LabeledContent("MEID") {
                        TextField("MEID", text: $store.meid)
                            .multilineTextAlignment(.trailing)
                            .font(.system(.caption, design: .monospaced))
                    }
                    Button("Randomize Valid IMEIs & EID") {
                        store.randomizeMockIdentifiers()
                    }
                }

                Section("*3001#12345#* Field Test") {
                    LabeledContent("Carrier") {
                        TextField("Carrier", text: $store.carrierName)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("Radio Tech", selection: $store.ratType) {
                        Text("5G SA").tag("5G SA")
                        Text("5G NSA").tag("5G NSA")
                        Text("LTE").tag("LTE")
                    }
                }

                Section("Contacts") {
                    Button(store.hasImportedDeviceContacts ? "Refresh Real iPhone Contacts" : "Import Real iPhone Contacts") {
                        Task {
                            await store.importDeviceContacts()
                        }
                    }
                }

                Section("Supported Dialer Codes") {
                    codeRow("*#06#", "Immediate Device Info (Barcodes)")
                    codeRow("*3001#12345#*", "Field Test Mode (Press Call)")
                    codeRow("*#21#, *#67#, *#62#, *#61#", "Call Forwarding MMI Status")
                    codeRow("*#43#, *#33#, *#31#", "Call Waiting / Barring / Caller ID")
                    codeRow("*#0*#", store.enableSamsung0Star ? "Hardware Test Grid" : "iOS Unknown Error MMI")
                    codeRow("*#0000#", "Open This Settings Panel")
                }
            }
            .navigationTitle("Dialer Configuration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var clarityDescription: String {
        if store.glassClarity < 0.28 { return "Ultra Clear" }
        if store.glassClarity > 0.72 { return "Tinted" }
        return "Balanced"
    }

    private func codeRow(_ code: String, _ desc: String) -> some View {
        HStack {
            Text(code)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.primary)
            Spacer()
            Text(desc)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
