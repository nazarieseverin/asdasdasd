import SwiftUI

@main
struct Phone27App: App {
    @State private var store = PhoneStore()

    var body: some Scene {
        WindowGroup {
            RootTabView(store: store)
                .tint(.blue)
        }
    }
}
