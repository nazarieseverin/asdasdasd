import SwiftUI

struct FavoritesTabView: View {
    @Bindable var store: PhoneStore

    var body: some View {
        NavigationStack {
            List {
                if store.favoriteContacts.isEmpty {
                    ContentUnavailableView(
                        "No Favorites",
                        systemImage: "star",
                        description: Text("Add contacts to Favorites for one-tap calling.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(store.favoriteContacts) { contact in
                        HStack(spacing: 12) {
                            ContactAvatarView(initials: contact.initials, palette: contact.palette, size: 40)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.fullName)
                                    .font(.body.weight(.medium))
                                HStack(spacing: 4) {
                                    Image(systemName: contact.favoriteMethod == "FaceTime" ? "video.fill" : "phone.fill")
                                        .font(.caption2)
                                    Text(contact.favoriteMethod)
                                        .font(.caption)
                                }
                                .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Button {
                                store.selectedContactForDetail = contact
                            } label: {
                                Image(systemName: "info.circle")
                                    .foregroundStyle(.tint)
                            }
                            .buttonStyle(.plain)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                        }
                    }
                    .onDelete { offsets in
                        let favs = store.favoriteContacts
                        for idx in offsets {
                            let targetID = favs[idx].id
                            if let contactIdx = store.contacts.firstIndex(where: { $0.id == targetID }) {
                                store.contacts[contactIdx].isFavorite = false
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Favorites")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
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
