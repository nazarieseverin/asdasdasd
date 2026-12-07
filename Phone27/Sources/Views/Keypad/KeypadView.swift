import SwiftUI
import UIKit

struct KeypadView: View {
    @Bindable var store: PhoneStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var showMultipleMatchesSheet = false
    @State private var deleteRepeatTask: Task<Void, Never>?
    @State private var isPressingCall = false

    private var formattedDialText: String {
        PhoneFormatter.formatDisplay(store.dialString)
    }

    private var t9Matches: [MockContact] {
        store.t9MatchedContacts
    }

    var body: some View {
        GeometryReader { geo in
            let safeHeight = geo.size.height
            let widthBased = min(max(geo.size.width * 0.202, 68), 83)
            let heightBased = max((safeHeight - 185) / 5.75, 62)
            let buttonSize = min(widthBased, heightBased)
            let hSpacing = min(max(buttonSize * 0.29, 18), 28)
            let vSpacing = min(max(safeHeight * 0.020, 11), 18)

            ZStack {
                AmbientBackdrop(style: store.backdropStyle)

                VStack(spacing: 0) {
                    Spacer(minLength: 10)

                    // Number Readout + Context / Add Number slot
                    VStack(spacing: 6) {
                        Text(formattedDialText.isEmpty ? " " : formattedDialText)
                            .font(.system(size: 38, weight: .regular))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.42)
                            .truncationMode(.head)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .padding(.horizontal, 26)
                            .contentShape(Rectangle())
                            .contextMenu {
                                if !store.dialString.isEmpty {
                                    Button {
                                        UIPasteboard.general.string = store.dialString
                                    } label: {
                                        Label("Copy", systemImage: "doc.on.doc")
                                    }
                                    Button(role: .destructive) {
                                        store.clearDialString()
                                    } label: {
                                        Label("Clear", systemImage: "xmark.circle")
                                    }
                                }
                                if let clip = UIPasteboard.general.string, !clip.isEmpty {
                                    Button {
                                        store.pasteIntoDialer(clip)
                                    } label: {
                                        Label("Paste", systemImage: "doc.on.clipboard")
                                    }
                                }
                            }
                            .onLongPressGesture(minimumDuration: 0.7) {
                                // Subtle gesture to open Mock Dialer settings without adding non-iOS chrome
                                DTMFEngine.shared.hapticAction()
                                store.activePresentation = .mockSettings
                            }

                        // Fixed-height action slot beneath number so keypad never shifts vertically
                        ZStack {
                            if let primary = t9Matches.first {
                                HStack(spacing: 8) {
                                    Button {
                                        store.startOutgoingCall(to: primary.phoneNumber, contact: primary)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(primary.fullName)
                                                .font(.subheadline.weight(.medium))
                                            Text(PhoneFormatter.formatDisplay(primary.phoneNumber))
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                    }
                                    .buttonStyle(.glass)

                                    if t9Matches.count > 1 {
                                        Button {
                                            showMultipleMatchesSheet = true
                                        } label: {
                                            Text("\(t9Matches.count - 1) more")
                                                .font(.subheadline.weight(.medium))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                        }
                                        .buttonStyle(.glass)
                                    }
                                }
                                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                            } else if !store.dialString.isEmpty {
                                Button {
                                    store.pendingAddNumber = store.dialString
                                } label: {
                                    Text("Add Number")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.tint)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                }
                                .buttonStyle(.glass)
                                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                            }
                        }
                        .frame(height: 36)
                        .animation(.spring(response: 0.24, dampingFraction: 0.85), value: store.dialString)
                    }
                    .padding(.bottom, max(12, safeHeight * 0.024))

                    // Liquid Glass 4x3 Dialer Grid + Call / Delete Row
                    GlassEffectContainer(spacing: 20) {
                        VStack(spacing: vSpacing) {
                            ForEach(DialerKeySpec.rows.indices, id: \.self) { rowIdx in
                                HStack(spacing: hSpacing) {
                                    ForEach(DialerKeySpec.rows[rowIdx]) { spec in
                                        DialerKeyButton(
                                            spec: spec,
                                            size: buttonSize,
                                            glassClarity: store.glassClarity,
                                            onTapDown: { digit in
                                                store.appendDigit(digit)
                                            },
                                            onLongPressReplace: { longChar in
                                                if longChar == "+" || store.dialString.count > 1 {
                                                    store.replaceLastCharacter(with: longChar)
                                                }
                                            }
                                        )
                                    }
                                }
                            }

                            // Bottom Row: Empty | Green Call Button | Delete Button
                            HStack(spacing: hSpacing) {
                                Color.clear
                                    .frame(width: buttonSize, height: buttonSize)

                                callButton(size: buttonSize)

                                deleteButton(size: buttonSize)
                            }
                            .padding(.top, 2)
                        }
                    }

                    Spacer(minLength: 18)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .sheet(isPresented: $showMultipleMatchesSheet) {
            NavigationStack {
                List(t9Matches) { contact in
                    Button {
                        showMultipleMatchesSheet = false
                        store.startOutgoingCall(to: contact.phoneNumber, contact: contact)
                    } label: {
                        HStack(spacing: 12) {
                            ContactAvatarView(initials: contact.initials, palette: contact.palette, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.fullName)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("\(contact.label) • \(PhoneFormatter.formatDisplay(contact.phoneNumber))")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .navigationTitle("Matching Contacts")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { showMultipleMatchesSheet = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func callButton(size: CGFloat) -> some View {
        Button {
            store.performCallAction()
        } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "43D966").opacity(0.62), Color(hex: "28B84B").opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Image(systemName: "phone.fill")
                    .font(.system(size: size * 0.36, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Color(hex: "30D158")).interactive(), in: .circle)
        .scaleEffect(isPressingCall ? 0.94 : 1.0)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressingCall = true }
                .onEnded { _ in isPressingCall = false }
        )
        .accessibilityLabel("Call")
    }

    private func deleteButton(size: CGFloat) -> some View {
        ZStack {
            Image(systemName: "delete.left.fill")
                .font(.system(size: size * 0.30, weight: .regular))
                .foregroundStyle(.secondary)
                .frame(width: size, height: size)
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            guard deleteRepeatTask == nil, !store.dialString.isEmpty else { return }
                            DTMFEngine.shared.hapticDelete()
                            withAnimation(.easeOut(duration: 0.14)) {
                                store.deleteLastDigit()
                            }
                            deleteRepeatTask = Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(420))
                                while !Task.isCancelled && !store.dialString.isEmpty {
                                    DTMFEngine.shared.hapticDelete()
                                    store.deleteLastDigit()
                                    try? await Task.sleep(for: .milliseconds(72))
                                }
                            }
                        }
                        .onEnded { _ in
                            deleteRepeatTask?.cancel()
                            deleteRepeatTask = nil
                        }
                )
        }
        .frame(width: size, height: size)
        .opacity(store.dialString.isEmpty ? 0 : 1)
        .scaleEffect(store.dialString.isEmpty ? 0.72 : 1.0)
        .allowsHitTesting(!store.dialString.isEmpty)
        .animation(.spring(response: 0.24, dampingFraction: 0.8), value: store.dialString.isEmpty)
        .accessibilityLabel("Delete")
    }
}
