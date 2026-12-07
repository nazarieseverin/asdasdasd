import SwiftUI

struct AmbientBackdrop: View {
    let style: BackdropStyle
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        switch style {
        case .system:
            Color(uiColor: .systemBackground)
                .ignoresSafeArea()

        case .softAmbient:
            ZStack {
                Color(uiColor: .systemBackground)
                RadialGradient(
                    colors: colorScheme == .dark
                        ? [Color(hex: "1B2E46").opacity(0.65), Color.clear]
                        : [Color(hex: "C8E4FF").opacity(0.65), Color.clear],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 460
                )
                RadialGradient(
                    colors: colorScheme == .dark
                        ? [Color(hex: "1B3B2B").opacity(0.55), Color.clear]
                        : [Color(hex: "D5F5E3").opacity(0.6), Color.clear],
                    center: .bottomTrailing,
                    startRadius: 20,
                    endRadius: 440
                )
            }
            .ignoresSafeArea()

        case .darkDepth:
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(hex: "0C1320"), Color(hex: "06080D"), Color(hex: "0D1B17")]
                    : [Color(hex: "EDF4FA"), Color(hex: "F8FAFC"), Color(hex: "EAF6EF")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }
}
