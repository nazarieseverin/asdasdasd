import SwiftUI

struct ContactDetailSheet: View {
    @Bindable var store: PhoneStore
    let contact: MockContact
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Contact Poster Hero Card
                    ZStack(alignment: .bottom) {
                        LinearGradient(
                            colors: [contact.palette.topColor, contact.palette.bottomColor],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 290)
                        .overlay(alignment: .center) {
                            Text(contact.initials)
                                .font(.system(size: 86, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .offset(y: -18)
                        }

                        VStack(spacing: 4) {
                            if !contact.company.isEmpty {
                                Text(contact.company)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            Text(contact.fullName)
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.bottom, 18)
                    }

                    // Liquid Glass Quick Action Row
                    GlassEffectContainer(spacing: 14) {
                        HStack(spacing: 12) {
                            quickAction(icon: "message.fill", title: "message") {
                                // Visual action
                            }
                            quickAction(icon: "phone.fill", title: "call") {
                                dismiss()
                                store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                            }
                            quickAction(icon: "video.fill", title: "video") {
                                dismiss()
                                store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                            }
                            quickAction(icon: "envelope.fill", title: "mail") {
                                // Visual action
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Phone Number Card
                    VStack(alignment: .leading, spacing: 6) {
                        Text(contact.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(PhoneFormatter.formatDisplay(contact.phoneNumber))
                            .font(.body)
                            .foregroundStyle(.tint)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .padding(.horizontal, 16)
                    .onTapGesture {
                        dismiss()
                        store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                    }

                    // Toggle Favorite
                    Button {
                        if let idx = store.contacts.firstIndex(where: { $0.id == contact.id }) {
                            store.contacts[idx].isFavorite.toggle()
                        }
                    } label: {
                        let isFav = store.contacts.first(where: { $0.id == contact.id })?.isFavorite ?? contact.isFavorite
                        Text(isFav ? "Remove from Favorites" : "Add to Favorites")
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(
                                Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .ignoresSafeArea(edges: .top)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .buttonStyle(.glass)
                }
            }
        }
    }

    private func quickAction(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 14))
    }
}
