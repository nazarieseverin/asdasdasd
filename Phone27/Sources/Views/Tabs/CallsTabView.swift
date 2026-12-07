import SwiftUI

struct CallsTabView: View {
    @Bindable var store: PhoneStore
    @State private var expandedVoicemailID: UUID?

    var body: some View {
        NavigationStack {
            List {
                // Pinned Contact Poster Favorites Strip (Unified View signature)
                if store.callsFilter == .all && !store.favoriteContacts.isEmpty {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(store.favoriteContacts) { contact in
                                    Button {
                                        store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                                    } label: {
                                        favoritePosterCard(contact)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 10, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                }

                // Voicemails section when filtering .voicemails or mixed into .all
                if store.callsFilter == .voicemails || (store.callsFilter == .all && !store.voicemails.isEmpty) {
                    Section(store.callsFilter == .voicemails ? "Voicemails" : "Recent Voicemails") {
                        ForEach(store.voicemails) { vm in
                            voicemailRow(vm)
                        }
                    }
                }

                // Call Log Timeline
                if store.callsFilter != .voicemails {
                    Section(store.callsFilter == .all ? "Recents" : store.callsFilter.rawValue) {
                        if store.filteredCalls.isEmpty {
                            ContentUnavailableView(
                                "No \(store.callsFilter.rawValue) Calls",
                                systemImage: "phone.slash"
                            )
                            .listRowBackground(Color.clear)
                        } else {
                            ForEach(store.filteredCalls) { record in
                                callRow(record)
                            }
                            .onDelete { offsets in
                                let ids = Set(offsets.map { store.filteredCalls[$0].id })
                                store.callRecords.removeAll { ids.contains($0.id) }
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Calls")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Section("Filter") {
                            ForEach(CallsFilter.allCases) { filter in
                                Button {
                                    store.callsFilter = filter
                                } label: {
                                    Label(filter.rawValue, systemImage: store.callsFilter == filter ? "checkmark" : filter.systemImage)
                                }
                            }
                        }

                        Section("View") {
                            ForEach(PhoneLayoutMode.allCases) { mode in
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                        store.layoutMode = mode
                                    }
                                } label: {
                                    Label(mode.rawValue, systemImage: store.layoutMode == mode ? "checkmark" : "rectangle.stack")
                                }
                            }
                        }

                        Section {
                            Button {
                                store.activePresentation = .mockSettings
                            } label: {
                                Label("Dialer Appearance & Codes…", systemImage: "slider.horizontal.3")
                            }
                        }
                    } label: {
                        Image(systemName: store.callsFilter == .all ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
        }
    }

    private func favoritePosterCard(_ contact: MockContact) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                ContactAvatarView(initials: contact.initials, palette: contact.palette, size: 54)
                Image(systemName: contact.favoriteMethod == "FaceTime" ? "video.fill" : "phone.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(5)
                    .background(Color.black.opacity(0.35), in: Circle())
                    .offset(x: 4, y: -2)
            }

            Text(contact.firstName.isEmpty ? contact.fullName : contact.firstName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Text(contact.favoriteMethod)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: 96, alignment: .leading)
        .padding(12)
        .background(
            LinearGradient(
                colors: [contact.palette.topColor.opacity(0.28), contact.palette.bottomColor.opacity(0.14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.75)
        )
    }

    private func callRow(_ record: CallRecord) -> some View {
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

            // Explicit call button matches iOS 26/27 anti-accidental-dial UX
            Button {
                let contact = record.contactID.flatMap { id in store.contacts.first { $0.id == id } }
                store.startOutgoingCall(to: record.number, contact: contact)
            } label: {
                Image(systemName: "phone.fill")
                    .font(.subheadline)
                    .foregroundStyle(.tint)
                    .padding(8)
                    .background(Color.accentColor.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if let id = record.contactID, let contact = store.contacts.first(where: { $0.id == id }) {
                store.selectedContactForDetail = contact
            } else {
                store.pendingAddNumber = record.number
            }
        }
    }

    private func voicemailRow(_ vm: VoicemailItem) -> some View {
        let isExpanded = expandedVoicemailID == vm.id
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(vm.isUnread ? Color.accentColor : Color.clear)
                    .frame(width: 9, height: 9)

                VStack(alignment: .leading, spacing: 2) {
                    Text(vm.callerName)
                        .font(.body.weight(.semibold))
                    Text(vm.location)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(vm.timestamp, style: .time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(vm.formattedLength)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if isExpanded {
                Text(vm.transcript)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 17)
                    .transition(.opacity.combined(with: .move(edge: .top)))

                HStack(spacing: 12) {
                    Button {
                        store.startOutgoingCall(to: vm.number)
                    } label: {
                        Label("Call Back", systemImage: "phone.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                }
                .padding(.leading, 17)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                expandedVoicemailID = isExpanded ? nil : vm.id
                if let idx = store.voicemails.firstIndex(where: { $0.id == vm.id }) {
                    store.voicemails[idx].isUnread = false
                }
            }
        }
    }
}
