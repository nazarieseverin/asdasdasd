import CoreMotion
import SwiftUI

/// Optional `*#0*#` hardware/LCD diagnostic menu (disabled by default to match real iOS error behavior,
/// toggleable in Mock Dialer Settings if desired).
struct DiagnosticMenuView: View {
    let onDismiss: () -> Void

    enum TestScreen: Identifiable {
        case red, green, blue, black, white, touch, sensors

        var id: String { String(describing: self) }
    }

    @State private var activeTest: TestScreen?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)
                LazyVGrid(columns: columns, spacing: 12) {
                    diagButton("RED") { activeTest = .red }
                    diagButton("GREEN") { activeTest = .green }
                    diagButton("BLUE") { activeTest = .blue }
                    diagButton("TOUCH") { activeTest = .touch }
                    diagButton("SENSOR") { activeTest = .sensors }
                    diagButton("VIBRATION") {
                        DTMFEngine.shared.hapticAction()
                    }
                    diagButton("TONE 1kHz") {
                        DTMFEngine.shared.playBriefTone(for: "5")
                    }
                    diagButton("BLACK") { activeTest = .black }
                    diagButton("WHITE") { activeTest = .white }
                }
                .padding()

                Spacer()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("HwModuleTest (*#0*#)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Exit") { onDismiss() }
                }
            }
            .fullScreenCover(item: $activeTest) { test in
                switch test {
                case .red: colorFillTest(.red)
                case .green: colorFillTest(.green)
                case .blue: colorFillTest(.blue)
                case .black: colorFillTest(.black)
                case .white: colorFillTest(.white)
                case .touch: TouchGridTestView { activeTest = nil }
                case .sensors: SensorTestView { activeTest = nil }
                }
            }
        }
    }

    private func diagButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 82)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
        }
    }

    private func colorFillTest(_ color: Color) -> some View {
        color
            .ignoresSafeArea()
            .onTapGesture {
                activeTest = nil
            }
    }
}

private struct TouchGridTestView: View {
    let onClose: () -> Void
    @State private var touchedCells: Set<Int> = []

    private let rows = 10
    private let cols = 6

    var body: some View {
        GeometryReader { geo in
            let cellW = geo.size.width / CGFloat(cols)
            let cellH = geo.size.height / CGFloat(rows)

            ZStack {
                Color.white.ignoresSafeArea()

                VStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0..<cols, id: \.self) { c in
                                let idx = r * cols + c
                                Rectangle()
                                    .fill(touchedCells.contains(idx) ? Color.green : Color.clear)
                                    .border(Color.gray.opacity(0.4), width: 0.5)
                                    .frame(width: cellW, height: cellH)
                            }
                        }
                    }
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let col = min(max(Int(value.location.x / cellW), 0), cols - 1)
                        let row = min(max(Int(value.location.y / cellH), 0), rows - 1)
                        touchedCells.insert(row * cols + col)
                        if touchedCells.count == rows * cols {
                            onClose()
                        }
                    }
            )
            .overlay(alignment: .topTrailing) {
                Button("Close") { onClose() }
                    .padding()
                    .buttonStyle(.glass)
            }
        }
    }
}

private struct SensorTestView: View {
    let onClose: () -> Void
    @State private var accelText = "0.00, 0.00, -1.00"
    @State private var gyroText = "0.00, 0.00, 0.00"
    private let motionManager = CMMotionManager()

    var body: some View {
        NavigationStack {
            List {
                Section("Accelerometer (G)") {
                    Text(accelText)
                        .font(.system(.body, design: .monospaced))
                }
                Section("Gyroscope (rad/s)") {
                    Text(gyroText)
                        .font(.system(.body, design: .monospaced))
                }
            }
            .navigationTitle("Sensor Test")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onClose() }
                }
            }
            .onAppear {
                if motionManager.isAccelerometerAvailable {
                    motionManager.accelerometerUpdateInterval = 0.1
                    motionManager.startAccelerometerUpdates(to: .main) { data, _ in
                        guard let d = data else { return }
                        accelText = String(format: "%.3f, %.3f, %.3f", d.acceleration.x, d.acceleration.y, d.acceleration.z)
                    }
                }
                if motionManager.isGyroAvailable {
                    motionManager.gyroUpdateInterval = 0.1
                    motionManager.startGyroUpdates(to: .main) { data, _ in
                        guard let d = data else { return }
                        gyroText = String(format: "%.3f, %.3f, %.3f", d.rotationRate.x, d.rotationRate.y, d.rotationRate.z)
                    }
                }
            }
            .onDisappear {
                motionManager.stopAccelerometerUpdates()
                motionManager.stopGyroUpdates()
            }
        }
    }
}
