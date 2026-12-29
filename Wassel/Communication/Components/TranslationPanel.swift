import SwiftUI

struct TranslationPanel: View {
    @Binding var text: String
    @ScaledMetric(relativeTo: .title3) private var textHeight = 76
    @FocusState private var isTyping: Bool
    let isSaved: Bool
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
                control(isSaved ? "bookmark.fill" : "bookmark",
                        label: isSaved ? "إلغاء حفظ العبارة" : "حفظ العبارة",
                        highlighted: isSaved, action: onSave)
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
        Group {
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
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            #else
            ScrollView {
                SelectableText(text: text, style: .title3)
                    .padding(.vertical, 10)
            }
            #endif
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .frame(height: textHeight)
        .foregroundStyle(CommunicationColors.primary)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func control(
        _ symbol: String,
        label: String,
        expands: Bool = false,
        highlighted: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .frame(maxWidth: expands ? .infinity : nil, minHeight: 50)
                .frame(width: expands ? nil : 50)
                .foregroundStyle(highlighted ? Color.white : CommunicationColors.primary)
                .opacity(hasText ? 1 : 0.45)
                .background(highlighted ? CommunicationColors.primary : Color(.systemBackground),
                            in: RoundedRectangle(cornerRadius: 13))
                .contentShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(highlighted ? .isSelected : [])
        .disabled(!hasText)
    }
}
