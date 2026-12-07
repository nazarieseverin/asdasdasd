import SwiftUI

struct ContactAvatarView: View {
    let initials: String
    let palette: PosterPalette
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [palette.topColor, palette.bottomColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.75)

            Text(initials)
                .font(.system(size: size * 0.39, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}
