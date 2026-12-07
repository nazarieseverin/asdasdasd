import SwiftUI

struct ContactsTabView: View {
    @Bindable var store: PhoneStore
    @State private var localSearch = ""

    private var filteredContacts: [MockContact] {
        guard !localSearch.isEmpty else { return store.contacts }
        return store.contacts.filter {
            $0.fullName.localizedCaseInsensitiveContains(localSearch)
                || $0.phoneNumber.contains(localSearch)
        }
    }

    private var groupedSections: [(String, [MockContact])] {
        let grouped = Dictionary(grouping: filteredContacts) { $0.sortKey }
        return grouped.keys.sorted().map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ZStack(alignment: .trailing) {
                    List {
                        // My Card Header
                        if localSearch.isEmpty {
                            Section {
                                HStack(spacing: 14) {
                                    ContactAvatarView(
                                        initials: "ME",
                                        palette: PosterPalette(topHex: "3E4A59", bottomHex: "1A2028", accentHex: "7D90A8"),
                                        size: 56
                                    )
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("My Card")
                                            .font(.title3.weight(.semibold))
                                        Text("Tap for Dialer Settings")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    store.activePresentation = .mockSettings
                                }
                            }
                        }

                        ForEach(groupedSections, id: \.0) { letter, items in
                            Section(letter) {
                                ForEach(items) { contact in
                                    Button {
                                        store.selectedContactForDetail = contact
                                    } label: {
                                        Text(contact.fullName)
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                    }
                                }
                            }
                            .id(letter)
                        }
                    }
                    .listStyle(.plain)
                    .searchable(text: $localSearch, prompt: "Search")

                    // Frosted A-Z Index Scroller
                    if !groupedSections.isEmpty {
                        VStack(spacing: 2) {
                            ForEach(groupedSections.map(\.0), id: \.self) { letter in
                                Button {
                                    withAnimation(.easeOut(duration: 0.15)) {
                                        proxy.scrollTo(letter, anchor: .top)
                                    }
                                } label: {
                                    Text(letter)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.tint)
                                        .frame(width: 18, height: 14)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                        .glassEffect(.clear, in: .capsule)
                        .padding(.trailing, 4)
                    }
                }
            }
            .navigationTitle("Contacts")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.pendingAddNumber = ""
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }
}
