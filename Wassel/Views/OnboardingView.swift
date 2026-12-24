import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    @State private var currentPage: Int? = 0

    var body: some View {
        ZStack {
            // Background
            Color("Background")
                .ignoresSafeArea()

            VStack(spacing: 12) {
                // Skip Button
                Button("تخطي", action: onComplete)
                    .font(.system(size: 25))
                    .foregroundStyle(.burgundy)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32)

                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        // First Page
                        OnboardingPage(
                            image: "Bitmap",
                            title: "عبّر بإشارتك",
                            text: "استخدم لغة الإشارة أمام الكاميرا،\nوحوّل طلبك إلى نص تعرضه\nللشخص الآخر."
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(0)

                        // Second Page
                        OnboardingPage(
                            image: "Bitmap2",
                            title: "بدون ما تعيد",
                            text: "احفظ طلباتك المتكررة، واعرضها\nوقت تحتاجها بدون تسجيل جديد."
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(1)
                    }
                    .scrollTargetLayout()
                }
                // Scroll Style
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $currentPage)
                .scrollIndicators(.hidden)

                ZStack {
                    // Page Dots
                    HStack(spacing: 10) {
                        Circle()
                            .fill(currentPage == 0 ? Color.black : Color.gray.opacity(0.4))
                            .frame(width: 8, height: 8)

                        Circle()
                            .fill(currentPage == 1 ? Color.black : Color.gray.opacity(0.4))
                            .frame(width: 8, height: 8)
                    }

                    // Next Button
                    Button {
                        if currentPage == 0 {
                            // Animation Style
                            withAnimation(.easeInOut(duration: 0.5)) {
                                currentPage = 1
                            }
                        } else if currentPage == 1 {
                            onComplete()
                        }
                    } label: {
                        if currentPage == 0 {
                            Image(systemName: "chevron.forward")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color("Burgundy"), in: Circle())
                        } else {
                            Text("البدء")
                                .font(.system(size: 22))
                                .foregroundStyle(.white)
                                .frame(width: 70, height: 50)
                                .background(Color("Burgundy"), in: Capsule())
                        }
                    }
                    .accessibilityLabel(currentPage == 0 ? "التالي" : "البدء")
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 24)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// Page Template
struct OnboardingPage: View {
    let image: String
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 12) {
            // Page Image
            if image == "Bitmap" {
                SignAnimationView()
                    .padding(.vertical, 20)
            } else if image == "Bitmap2"  {

                    SaveAnimationView()
                        .padding(.vertical, 20)
                }
                else {
                Image(image)
                    .padding(.vertical, 40)
            }

            // Page Title
            Text(title)
                .font(.system(size: 34))
                .fontWeight(.medium)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Page Text
            Text(text)
                .font(.system(size: 22))
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()
        }
        .padding(.horizontal, 32)
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
