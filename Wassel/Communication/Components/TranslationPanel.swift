import SwiftUI

struct TranslationPanel: View {
    @Binding var text: String
    @FocusState private var isTyping: Bool
    let onCopy: () -> Void
    let onConfirm: () -> Void
    let onSave: () -> Void
    let onReset: () -> Void
    let onDelete: () -> Void

    private var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 10) {
            textArea
            HStack(spacing: 8) {
                control("checkmark", label: "تأكيد الطلب", expands: true, action: onConfirm)
                control("bookmark", label: "حفظ العبارة", action: onSave)
                control("arrow.counterclockwise", label: "مسح النص كاملًا", action: onReset)
                control("delete.left.fill", label: "حذف آخر حرف", action: onDelete)
            }
            // Match the approved visual order independently of Arabic layout.
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(12)
        .communicationGlass(
            in: RoundedRectangle(cornerRadius: 28),
            tint: CommunicationColors.primary
        )
        .shadow(color: .black.opacity(0.14), radius: 5, x: 0, y: 3)
    }

    private var textArea: some View {
        HStack(spacing: 4) {
            Button(action: onCopy) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 20))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("نسخ النص")
            .disabled(!hasText)

            #if DEBUG
            TextField("اكتبي طلبك للتجربة", text: $text, axis: .vertical)
                .lineLimit(1...2)
                .focused($isTyping)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("تم") { isTyping = false }
                    }
                }
                .font(.title3)
                .foregroundStyle(Color(.label))
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.trailing, 12)
            #else
            ScrollView {
                Text(text)
                    .font(.title3)
                    .foregroundStyle(Color(.label))
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            .padding(.trailing, 12)
            #endif
        }
        // Physical placement: Copy stays LEFT even when the app is RTL.
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: 76)
        .foregroundStyle(CommunicationColors.primary)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func control(
        _ symbol: String,
        label: String,
        expands: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .frame(maxWidth: expands ? .infinity : nil, minHeight: 50)
                .frame(width: expands ? nil : 50)
                .foregroundStyle(CommunicationColors.primary)
                .opacity(hasText ? 1 : 0.45)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 13))
                .contentShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .disabled(!hasText)
    }
}
