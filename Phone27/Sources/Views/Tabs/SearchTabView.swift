import SwiftUI

struct SearchTabView: View {
    @Bindable var store: PhoneStore

    private var matchingContacts: [MockContact] {
        guard !store.searchText.isEmpty else { return store.contacts }
        return store.contacts.filter {
            $0.fullName.localizedCaseInsensitiveContains(store.searchText)
                || $0.phoneNumber.contains(store.searchText)
        }
    }

    private var matchingCalls: [CallRecord] {
        guard !store.searchText.isEmpty else { return [] }
        return store.callRecords.filter {
            $0.displayName.localizedCaseInsensitiveContains(store.searchText)
                || $0.number.contains(store.searchText)
        }
    }

    private var matchingVoicemails: [VoicemailItem] {
        guard !store.searchText.isEmpty else { return [] }
        return store.voicemails.filter {
            $0.callerName.localizedCaseInsensitiveContains(store.searchText)
                || $0.transcript.localizedCaseInsensitiveContains(store.searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !matchingContacts.isEmpty {
                    Section("Contacts") {
                        ForEach(matchingContacts) { contact in
                            HStack(spacing: 12) {
                                ContactAvatarView(initials: contact.initials, palette: contact.palette, size: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(contact.fullName)
                                        .font(.body.weight(.medium))
                                    Text(PhoneFormatter.formatDisplay(contact.phoneNumber))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                                } label: {
                                    Image(systemName: "phone.fill")
                                        .foregroundStyle(.tint)
                                }
                                .buttonStyle(.plain)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.selectedContactForDetail = contact
                            }
                        }
                    }
                }

                if !matchingCalls.isEmpty {
                    Section("Calls") {
                        ForEach(matchingCalls) { call in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(call.displayName)
                                        .font(.body.weight(.medium))
                                    Text(call.label)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(call.timestamp, style: .time)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.startOutgoingCall(to: call.number)
                            }
                        }
                    }
                }

                if !matchingVoicemails.isEmpty {
                    Section("Voicemails") {
                        ForEach(matchingVoicemails) { vm in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(vm.callerName)
                                    .font(.body.weight(.medium))
                                Text(vm.transcript)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                }

                if matchingContacts.isEmpty && matchingCalls.isEmpty && matchingVoicemails.isEmpty {
                    ContentUnavailableView.search(text: store.searchText)
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Search")
            .searchable(text: $store.searchText, prompt: "Calls, Contacts, Voicemails")
        }
    }
}
