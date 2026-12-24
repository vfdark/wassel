import SwiftUI

struct SavedFeedback: ViewModifier {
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
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .task {
                            AccessibilityNotification.Announcement(message).post()
                            try? await Task.sleep(for: .seconds(2))
                            isShown = false
                        }
                }
            }
            .animation(.spring, value: isShown)
            .sensoryFeedback(.success, trigger: isShown) { _, shown in shown }
    }
}

extension View {
    func savedFeedback(isShown: Binding<Bool>, message: String = "تم حفظ العبارة") -> some View {
        modifier(SavedFeedback(isShown: isShown, message: message))
    }
}
