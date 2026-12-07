import SwiftUI

struct RecentsTabView: View {
    @Bindable var store: PhoneStore
    @State private var showMissedOnly = false

    private var displayedRecords: [CallRecord] {
        showMissedOnly
            ? store.callRecords.filter { $0.direction == .missed }
            : store.callRecords
    }

    var body: some View {
        NavigationStack {
            List {
                if displayedRecords.isEmpty {
                    ContentUnavailableView("No Recents", systemImage: "clock")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(displayedRecords) { record in
                        HStack(spacing: 12) {
                            Image(systemName: record.direction == .outgoing ? "phone.arrow.up.right.fill" : "phone.arrow.down.left.fill")
                                .font(.caption)
                                .foregroundStyle(record.direction == .missed ? .red : .secondary)
                                .frame(width: 18)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.displayName)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(record.direction == .missed ? .red : .primary)
                                Text(record.label)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(record.timestamp, style: .time)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Button {
                                if let id = record.contactID, let contact = store.contacts.first(where: { $0.id == id }) {
                                    store.selectedContactForDetail = contact
                                } else {
                                    store.pendingAddNumber = record.number
                                }
                            } label: {
                                Image(systemName: "info.circle")
                                    .foregroundStyle(.tint)
                            }
                            .buttonStyle(.plain)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let contact = record.contactID.flatMap { id in store.contacts.first { $0.id == id } }
                            store.startOutgoingCall(to: record.number, contact: contact)
                        }
                    }
                    .onDelete { offsets in
                        let ids = Set(offsets.map { displayedRecords[$0].id })
                        store.callRecords.removeAll { ids.contains($0.id) }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Recents")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .principal) {
                    Picker("Filter", selection: $showMissedOnly) {
                        Text("All").tag(false)
                        Text("Missed").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            withAnimation { store.layoutMode = .unified }
                        } label: {
                            Label("Switch to Unified View", systemImage: "sparkles.rectangle.stack")
                        }
                        Button {
                            store.activePresentation = .mockSettings
                        } label: {
                            Label("Dialer Appearance & Codes…", systemImage: "slider.horizontal.3")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
}
