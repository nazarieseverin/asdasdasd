import SwiftUI
import UIKit

struct DeviceInfoSheet: View {
    @Bindable var store: PhoneStore
    let onDismiss: () -> Void

    @State private var copiedLabel: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    identifierCard(title: "EID", value: store.eid, barcodeValue: store.eid)
                    identifierCard(title: "IMEI", value: store.imei1, barcodeValue: store.imei1)
                    identifierCard(title: "IMEI2", value: store.imei2, barcodeValue: store.imei2)
                    identifierCard(title: "MEID", value: store.meid, barcodeValue: store.meid)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Device Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Device Info")
                        .font(.headline)
                        .onLongPressGesture(minimumDuration: 0.6) {
                            DTMFEngine.shared.hapticAction()
                            store.activePresentation = .mockSettings
                        }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    if let copiedLabel {
                        Text("Copied \(copiedLabel)")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                            .transition(.opacity)
                    }

                    Button {
                        onDismiss()
                    } label: {
                        Text("Dismiss")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.glass)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 10)
                }
                .background(.ultraThinMaterial.opacity(0.6))
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func identifierCard(title: String, value: String, barcodeValue: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.system(.subheadline, design: .monospaced))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.trailing)
                    .textSelection(.enabled)
            }

            if let uiImage = BarcodeGenerator.code128Image(from: barcodeValue) {
                Image(uiImage: uiImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 62)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            UIPasteboard.general.string = value
            DTMFEngine.shared.hapticDelete()
            withAnimation { copiedLabel = title }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation {
                    if copiedLabel == title { copiedLabel = nil }
                }
            }
        }
    }
}
