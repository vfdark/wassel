import SwiftUI

struct FirstUsePopup<Illustration: View>: View {
    @Binding var dismissed: Bool
    @ViewBuilder let illustration: () -> Illustration

    var body: some View {
        ZStack {

            // Dimmed background
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            // Popup content
            VStack(spacing: 8) {

                illustration()

                // Confirmation button
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        dismissed = true
                    }
                } label: {
                    Text("فهمت!")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 160, height: 44)
                        .background(
                            Color("Burgundy"),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                }
                .buttonStyle(.plain)

            }
            .padding(20)
            .frame(maxWidth: 320)
            .background(
                CommunicationColors.background,
                in: RoundedRectangle(cornerRadius: 22)
            )
            .overlay(alignment: .topLeading) {

                // Close button
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        dismissed = true
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color("Burgundy"))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("إغلاق")
            }
            .padding(.horizontal, 20)
            .accessibilityAddTraits(.isModal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct GuideHighlight: View {
    var body: some View {
        let sky = Color(red: 0.84, green: 0.93, blue: 1)
        Path { path in
            path.move(to: CGPoint(x: 34, y: 103))
            path.addCurve(to: CGPoint(x: 8, y: 66),
                          control1: CGPoint(x: 11, y: 103), control2: CGPoint(x: -4, y: 89))
            path.addCurve(to: CGPoint(x: 105, y: 3),
                          control1: CGPoint(x: 20, y: 40), control2: CGPoint(x: 63, y: 3))
            path.addCurve(to: CGPoint(x: 202, y: 66),
                          control1: CGPoint(x: 147, y: 3), control2: CGPoint(x: 190, y: 40))
            path.addCurve(to: CGPoint(x: 176, y: 103),
                          control1: CGPoint(x: 214, y: 89), control2: CGPoint(x: 199, y: 103))
            path.closeSubpath()
        }
        .fill(LinearGradient(colors: [sky.opacity(0.42), sky.opacity(0.7), sky],
                             startPoint: .top, endPoint: .bottom))
        .blur(radius: 3)
        .frame(width: 210, height: 108)
    }
}
