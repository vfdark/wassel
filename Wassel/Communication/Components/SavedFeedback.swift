import SwiftUI

struct SavedFeedback: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var isShown: Bool
    var message: String

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if isShown {
                    Label(message, systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding()
                        .communicationGlass(
                            in: Capsule(),
                            tint: CommunicationColors.primary,
                            interactive: false
                        )
                        .transition(reduceMotion ? .identity : .move(edge: .top).combined(with: .opacity))
                        .task {
                            AccessibilityNotification.Announcement(message).post()
                            try? await Task.sleep(for: .seconds(2))
                            if !Task.isCancelled { isShown = false }
                        }
                }
            }
            .animation(reduceMotion ? nil : .spring, value: isShown)
            .sensoryFeedback(.success, trigger: isShown) { _, shown in shown }
    }
}

extension View {
    func savedFeedback(isShown: Binding<Bool>, message: String = "تم حفظ العبارة") -> some View {
        modifier(SavedFeedback(isShown: isShown, message: message))
    }
}
