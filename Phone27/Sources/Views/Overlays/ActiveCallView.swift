import Combine
import SwiftUI

struct ActiveCallView: View {
    let session: ActiveCallSession
    let onEnd: (Int) -> Void

    @State private var elapsedSeconds: Int = 0
    @State private var isConnected = false
    @State private var isMuted = false
    @State private var isSpeaker = false
    @State private var isShowingKeypad = false
    @State private var inCallDTMFText = ""

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    private var timerText: String {
        if !isConnected {
            return "calling \(session.subtitle)…"
        }
        let mins = elapsedSeconds / 60
        let secs = elapsedSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    var body: some View {
        ZStack {
            // Contact Poster Background
            LinearGradient(
                colors: [
                    session.palette.topColor,
                    session.palette.bottomColor,
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(session.palette.accentColor.opacity(0.22))
                .blur(radius: 90)
                .frame(width: 340, height: 340)
                .offset(y: -140)

            VStack(spacing: 0) {
                // Top Status + Contact Name
                HStack {
                    Spacer()
                    Button {
                        // Contact info button aesthetic
                    } label: {
                        Image(systemName: "info")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                    .glassEffect(.clear.interactive(), in: .circle)
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)

                if isShowingKeypad {
                    Text(inCallDTMFText.isEmpty ? session.displayName : inCallDTMFText)
                        .font(.system(size: 34, weight: .regular))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(.white)
                        .padding(.top, 24)
                        .padding(.horizontal, 28)
                } else {
                    VStack(spacing: 6) {
                        Text(timerText)
                            .font(.subheadline.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.75))

                        Text(session.displayName)
                            .font(.system(size: 36, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 24)

                        if session.displayName != session.formattedNumber {
                            Text(session.formattedNumber)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                    .padding(.top, 18)
                }

                Spacer()

                if isShowingKeypad {
                    inCallKeypad
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    inCallControlsGrid
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isConnected = true
                }
            }
        }
        .onReceive(timer) { _ in
            if isConnected {
                elapsedSeconds += 1
            }
        }
    }

    private var inCallControlsGrid: some View {
        GlassEffectContainer(spacing: 22) {
            VStack(spacing: 22) {
                HStack(spacing: 28) {
                    callControlButton(
                        icon: isSpeaker ? "speaker.wave.3.fill" : "speaker.wave.2.fill",
                        label: "Audio",
                        isActive: isSpeaker
                    ) {
                        DTMFEngine.shared.hapticDelete()
                        isSpeaker.toggle()
                    }

                    callControlButton(
                        icon: "video.fill",
                        label: "FaceTime",
                        isActive: false
                    ) {
                        DTMFEngine.shared.hapticDelete()
                    }

                    callControlButton(
                        icon: isMuted ? "mic.slash.fill" : "mic.fill",
                        label: "Mute",
                        isActive: isMuted
                    ) {
                        DTMFEngine.shared.hapticDelete()
                        isMuted.toggle()
                    }
                }

                HStack(spacing: 28) {
                    callControlButton(
                        icon: "plus",
                        label: "Add",
                        isActive: false
                    ) {
                        DTMFEngine.shared.hapticDelete()
                    }

                    // Red End Button (Bottom Center — exact iOS 17–27 placement)
                    VStack(spacing: 8) {
                        Button {
                            DTMFEngine.shared.hapticAction()
                            onEnd(elapsedSeconds)
                        } label: {
                            Image(systemName: "phone.down.fill")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 76, height: 76)
                                .background(Color(hex: "FF3B30"), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.tint(.red).interactive(), in: .circle)

                        Text("End")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }

                    callControlButton(
                        icon: "circle.grid.3x3.fill",
                        label: "Keypad",
                        isActive: isShowingKeypad
                    ) {
                        DTMFEngine.shared.hapticDelete()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            isShowingKeypad = true
                        }
                    }
                }
            }
        }
        .padding(.bottom, 44)
    }

    private func callControlButton(
        icon: String,
        label: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 8) {
            Button(action: action) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(isActive ? .black : .white)
                    .frame(width: 76, height: 76)
                    .background(
                        isActive ? Color.white.opacity(0.88) : Color.clear,
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .glassEffect(
                isActive ? .regular.tint(.white).interactive() : .regular.interactive(),
                in: .circle
            )

            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
        }
    }

    private var inCallKeypad: some View {
        VStack(spacing: 16) {
            GlassEffectContainer(spacing: 18) {
                VStack(spacing: 14) {
                    ForEach(DialerKeySpec.rows.indices, id: \.self) { rowIdx in
                        HStack(spacing: 22) {
                            ForEach(DialerKeySpec.rows[rowIdx]) { spec in
                                DialerKeyButton(
                                    spec: spec,
                                    size: 74,
                                    glassClarity: 0.3,
                                    onTapDown: { digit in
                                        inCallDTMFText.append(digit)
                                    },
                                    onLongPressReplace: { _ in }
                                )
                            }
                        }
                    }
                }
            }

            HStack(spacing: 28) {
                Color.clear.frame(width: 76, height: 76)

                Button {
                    DTMFEngine.shared.hapticAction()
                    onEnd(elapsedSeconds)
                } label: {
                    Image(systemName: "phone.down.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 76, height: 76)
                        .background(Color(hex: "FF3B30"), in: Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(.red).interactive(), in: .circle)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isShowingKeypad = false
                    }
                } label: {
                    Text("Hide")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.white)
                        .frame(width: 76, height: 76)
                }
                .buttonStyle(.plain)
                .glassEffect(.clear.interactive(), in: .circle)
            }
            .padding(.top, 4)
        }
        .padding(.bottom, 42)
    }
}
