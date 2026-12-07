import SwiftUI

struct VoicemailTabView: View {
    @Bindable var store: PhoneStore
    @State private var expandedID: UUID?

    var body: some View {
        NavigationStack {
            List {
                if store.voicemails.isEmpty {
                    ContentUnavailableView("No Voicemail", systemImage: "recordingtape")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(store.voicemails) { vm in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Circle()
                                    .fill(vm.isUnread ? Color.accentColor : Color.clear)
                                    .frame(width: 10, height: 10)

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
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Text(vm.formattedLength)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            if expandedID == vm.id {
                                Text(vm.transcript)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 18)

                                HStack(spacing: 14) {
                                    Button {
                                        store.startOutgoingCall(to: vm.number)
                                    } label: {
                                        Label("Call Back", systemImage: "phone.fill")
                                            .font(.subheadline.weight(.medium))
                                    }
                                    .buttonStyle(.glass)
                                }
                                .padding(.leading, 18)
                                .padding(.top, 2)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                expandedID = (expandedID == vm.id) ? nil : vm.id
                                if let idx = store.voicemails.firstIndex(where: { $0.id == vm.id }) {
                                    store.voicemails[idx].isUnread = false
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        store.voicemails.remove(atOffsets: offsets)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Voicemail")
        }
    }
}
