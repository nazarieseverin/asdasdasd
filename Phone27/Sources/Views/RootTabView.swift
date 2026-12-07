import SwiftUI

struct RootTabView: View {
    @Bindable var store: PhoneStore

    var body: some View {
        ZStack {
            Group {
                if store.layoutMode == .unified {
                    UnifiedPhoneTabView(store: store)
                } else {
                    ClassicPhoneTabView(store: store)
                }
            }

            if store.isPerformingMMIRequest {
                MMIProgressHUD()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: store.isPerformingMMIRequest)
        .sheet(item: $store.activePresentation) { presentation in
            switch presentation {
            case .deviceInfo:
                DeviceInfoSheet(store: store) {
                    store.activePresentation = nil
                    if store.dialString == "*#06#" {
                        store.clearDialString()
                    }
                }

            case .fieldTest:
                FieldTestView(store: store) {
                    store.activePresentation = nil
                }

            case .mmiResult(let response):
                MMIResultOverlay(response: response) {
                    store.activePresentation = nil
                }

            case .samsungDiagnostic:
                DiagnosticMenuView {
                    store.activePresentation = nil
                }

            case .mockSettings:
                MockSettingsSheet(store: store)
            }
        }
        .sheet(item: $store.selectedContactForDetail) { contact in
            ContactDetailSheet(store: store, contact: contact)
        }
        .sheet(
            isPresented: Binding(
                get: { store.pendingAddNumber != nil },
                set: { if !$0 { store.pendingAddNumber = nil } }
            )
        ) {
            AddContactSheet(store: store, initialNumber: store.pendingAddNumber ?? "")
        }
        .fullScreenCover(item: $store.activeCallSession) { session in
            ActiveCallView(session: session) { duration in
                store.endActiveCall(duration: duration)
            }
        }
    }
}

private struct UnifiedPhoneTabView: View {
    @Bindable var store: PhoneStore

    var body: some View {
        TabView(selection: $store.selectedUnifiedTab) {
            Tab("Calls", systemImage: "phone.fill", value: UnifiedTab.calls) {
                CallsTabView(store: store)
            }

            Tab("Contacts", systemImage: "person.crop.circle.fill", value: UnifiedTab.contacts) {
                ContactsTabView(store: store)
            }

            Tab("Keypad", systemImage: "circle.grid.3x3.fill", value: UnifiedTab.keypad) {
                KeypadView(store: store)
            }

            Tab(value: UnifiedTab.search, role: .search) {
                SearchTabView(store: store)
            } label: {
                Label("Search", systemImage: "magnifyingglass")
            }
        }
        .tabViewSearchActivation(.searchTabSelection)
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

private struct ClassicPhoneTabView: View {
    @Bindable var store: PhoneStore

    var body: some View {
        TabView(selection: $store.selectedClassicTab) {
            Tab("Favorites", systemImage: "star.fill", value: ClassicTab.favorites) {
                FavoritesTabView(store: store)
            }

            Tab("Recents", systemImage: "clock.fill", value: ClassicTab.recents) {
                RecentsTabView(store: store)
            }

            Tab("Contacts", systemImage: "person.crop.circle.fill", value: ClassicTab.contacts) {
                ContactsTabView(store: store)
            }

            Tab("Keypad", systemImage: "circle.grid.3x3.fill", value: ClassicTab.keypad) {
                KeypadView(store: store)
            }

            Tab("Voicemail", systemImage: "recordingtape", value: ClassicTab.voicemail) {
                VoicemailTabView(store: store)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
