import SwiftUI

struct DialerKeySpec: Identifiable {
    let digit: String
    let letters: String
    let longPressOutput: String?

    var id: String { digit }

    static let rows: [[DialerKeySpec]] = [
        [
            DialerKeySpec(digit: "1", letters: "", longPressOutput: nil),
            DialerKeySpec(digit: "2", letters: "ABC", longPressOutput: nil),
            DialerKeySpec(digit: "3", letters: "DEF", longPressOutput: nil)
        ],
        [
            DialerKeySpec(digit: "4", letters: "GHI", longPressOutput: nil),
            DialerKeySpec(digit: "5", letters: "JKL", longPressOutput: nil),
            DialerKeySpec(digit: "6", letters: "MNO", longPressOutput: nil)
        ],
        [
            DialerKeySpec(digit: "7", letters: "PQRS", longPressOutput: nil),
            DialerKeySpec(digit: "8", letters: "TUV", longPressOutput: nil),
            DialerKeySpec(digit: "9", letters: "WXYZ", longPressOutput: nil)
        ],
        [
            DialerKeySpec(digit: "*", letters: "", longPressOutput: ","),
            DialerKeySpec(digit: "0", letters: "+", longPressOutput: "+"),
            DialerKeySpec(digit: "#", letters: "", longPressOutput: ";")
        ]
    ]
}

struct DialerKeyButton: View {
    let spec: DialerKeySpec
    let size: CGFloat
    let glassClarity: Double
    let onTapDown: (String) -> Void
    let onLongPressReplace: (String) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isTouchDown = false
    @State private var flashOpacity: Double = 0
    @State private var longPressTask: Task<Void, Never>?
    @State private var triggeredLongPress = false

    private var keyGlass: Glass {
        let base: Glass = glassClarity < 0.25 ? .clear : .regular
        let tintColor: Color = colorScheme == .dark
            ? Color.white.opacity(0.05 + glassClarity * 0.22)
            : Color(uiColor: .secondarySystemFill).opacity(0.45 + glassClarity * 0.45)
        return base.tint(tintColor).interactive()
    }

    var body: some View {
        ZStack {
            // Subtle iOS-accurate glass backing + optical glow pulse on touch release
            Circle()
                .fill(
                    (colorScheme == .dark ? Color.white : Color.black)
                        .opacity(flashOpacity)
                )

            VStack(spacing: spec.digit == "0" ? -2 : 0) {
                if spec.digit == "*" {
                    Image(systemName: "asterisk")
                        .font(.system(size: size * 0.30, weight: .semibold))
                        .frame(height: size * 0.45)
                } else if spec.digit == "#" {
                    Image(systemName: "number")
                        .font(.system(size: size * 0.31, weight: .regular))
                        .frame(height: size * 0.45)
                } else {
                    Text(spec.digit)
                        .font(.system(size: size * 0.45, weight: .regular))
                        .tracking(-0.5)
                        .lineLimit(1)
                }

                if spec.digit == "0" {
                    Text("+")
                        .font(.system(size: size * 0.19, weight: .medium))
                        .foregroundStyle(.secondary)
                        .offset(y: -2)
                } else if !spec.letters.isEmpty {
                    Text(spec.letters)
                        .font(.system(size: size * 0.125, weight: .bold))
                        .tracking(1.8)
                        .foregroundStyle(.secondary)
                        .offset(y: -3)
                } else if spec.digit == "1" {
                    // Keeps "1" vertically aligned with "2 ABC" and "3 DEF" just like iOS
                    Text(" ")
                        .font(.system(size: size * 0.125, weight: .bold))
                        .offset(y: -3)
                }
            }
            .foregroundStyle(.primary)
            .offset(y: (spec.digit == "*" || spec.digit == "#") ? 0 : 1)
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .glassEffect(keyGlass, in: .circle)
        .scaleEffect(isTouchDown ? 1.04 : 1.0)
        .animation(.spring(response: 0.18, dampingFraction: 0.72), value: isTouchDown)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let inBounds = hypot(
                        value.location.x - size / 2,
                        value.location.y - size / 2
                    ) <= size * 0.72

                    if !isTouchDown && inBounds {
                        beginPress()
                    } else if isTouchDown && !inBounds {
                        endPress()
                    }
                }
                .onEnded { _ in
                    endPress()
                }
        )
        .accessibilityLabel(Text(spec.digit))
        .accessibilityHint(Text(spec.letters))
    }

    private func beginPress() {
        isTouchDown = true
        triggeredLongPress = false
        withAnimation(.linear(duration: 0.02)) {
            flashOpacity = colorScheme == .dark ? 0.34 : 0.18
        }

        DTMFEngine.shared.startTone(for: spec.digit)
        onTapDown(spec.digit)

        if let longChar = spec.longPressOutput {
            longPressTask?.cancel()
            longPressTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled, isTouchDown else { return }
                triggeredLongPress = true
                DTMFEngine.shared.hapticAction()
                onLongPressReplace(longChar)
            }
        }
    }

    private func endPress() {
        guard isTouchDown else { return }
        isTouchDown = false
        longPressTask?.cancel()
        longPressTask = nil

        DTMFEngine.shared.stopTone()
        withAnimation(.easeOut(duration: 0.28)) {
            flashOpacity = 0
        }
    }
}
