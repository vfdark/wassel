import SwiftUI

struct ResetUndoBanner: View {
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Text("تم مسح النص")
                .font(.subheadline)
            Spacer(minLength: 8)
            Button("تراجع", action: onUndo)
                .font(.subheadline.bold())
                .frame(minWidth: 60, minHeight: 44)
                .accessibilityLabel("التراجع عن مسح النص")
        }
        .foregroundStyle(CommunicationColors.primary)
        .padding(.horizontal, 16)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(CommunicationColors.primary.opacity(0.35), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.10), radius: 4, x: 0, y: 2)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
