import SwiftUI

struct RequestCard: View {
    let text: String
    let isSpeaking: Bool
    var isSaved: Bool = false
    let onSave: () -> Void
    let onSpeak: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                Button(action: onSave) {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(isSaved ? "تم حفظ الطلب" : "حفظ الطلب")

                Button(action: onSpeak) {
                    Image(systemName: isSpeaking ? "stop.fill" : "speaker.wave.2")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(isSpeaking ? "إيقاف نطق الطلب" : "نطق الطلب")
                Spacer()
            }
            // Match the approved top-left card actions independently of RTL.
            .environment(\.layoutDirection, .leftToRight)
            .font(.system(size: 22))
            .foregroundStyle(CommunicationColors.primary)
            .buttonStyle(.plain)

            SelectableText(text: text, style: .title2, weight: .semibold)
                .frame(maxWidth: .infinity, minHeight: 155, alignment: .center)
                .padding(.horizontal, 10)
                .padding(.bottom, 16)
                .environment(\.layoutDirection, .rightToLeft)
        }
        .padding(12)
        .communicationGlass(in: RoundedRectangle(cornerRadius: 24),
                            tint: CommunicationColors.surface,
                            fallback: Color(.secondarySystemBackground))
    }
}
