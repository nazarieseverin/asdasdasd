import SwiftUI

struct MMIProgressHUD: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                Text("Please wait…")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 22)
            .glassEffect(.regular, in: .rect(cornerRadius: 22))
        }
    }
}

struct MMIResultOverlay: View {
    let response: MMIResponse
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer(minLength: 16)

                VStack(spacing: 14) {
                    Image(systemName: response.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(response.isError ? .orange : .green)

                    Text(response.title)
                        .font(.title3.weight(.semibold))
                        .multilineTextAlignment(.center)

                    Text(response.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    if !response.rows.isEmpty {
                        Divider()
                            .padding(.vertical, 4)

                        VStack(spacing: 10) {
                            ForEach(response.rows.indices, id: \.self) { idx in
                                let row = response.rows[idx]
                                HStack {
                                    Text(row.0)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(row.1)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                    }
                }
                .padding(22)
                .frame(maxWidth: .infinity)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                )
                .padding(.horizontal, 20)

                Spacer()

                Button {
                    onDismiss()
                } label: {
                    Text("Dismiss")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.glass)
                .padding(.horizontal, 28)
                .padding(.bottom, 22)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(response.code)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}
