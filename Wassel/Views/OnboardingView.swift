import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var currentPage: Int? = 0

    var body: some View {
        ZStack {
            // Background
            CommunicationColors.background
                .ignoresSafeArea()

            VStack(spacing: 12) {
                // Skip Button
                Button(action: onComplete) {
                    Text("تخطي")
                        .font(.callout.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .communicationGlass(in: Capsule(), interactive: true)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                    .buttonStyle(.plain)
                    .foregroundStyle(colorScheme == .dark ? Theme.accent : Theme.maroon)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32)

                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        // First Page
                        OnboardingPage(
                            image: "Bitmap",
                            title: "عبّر بإشارتك",
                            text: "استخدم لغة الإشارة أمام الكاميرا، وحوّل طلبك إلى نص تعرضه للشخص الآخر."
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(0)

                        // Second Page
                        OnboardingPage(
                            image: "Bitmap2",
                            title: "بدون ما تعيد",
                            text: "احفظ طلباتك المتكررة، واعرضها وقت تحتاجها بدون تسجيل جديد."
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(1)

                        OnboardingPage(
                            image: "Widget",
                            title: "محفوظاتك بلمسة",
                            text: "أضف أداة «وصل» لشاشتك الرئيسية عشان توصل لطلباتك أسرع. اضغط على الطلب لعرضه أو على السماعة لنطقه.",
                            isActive: currentPage == 2
                        )
                        .containerRelativeFrame(.horizontal)
                        .id(2)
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
                        ForEach(0..<3) { index in
                            Circle()
                                .fill(currentPage == index ? Color.primary : Color.gray.opacity(0.4))
                                .frame(width: 8, height: 8)
                        }
                    }

                    .accessibilityHidden(true)

                    // Next Button
                    Button {
                        if currentPage != 2 {
                            // Animation Style
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) {
                                currentPage = (currentPage ?? 0) + 1
                            }
                        } else {
                            onComplete()
                        }
                    } label: {
                        if currentPage != 2 {
                            Image(systemName: "chevron.forward")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .communicationGlass(in: Circle(), tint: Theme.maroon, interactive: true)
                        } else {
                            Text("البدء")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .frame(minWidth: 70, minHeight: 50)
                                .communicationGlass(in: Capsule(), tint: Theme.maroon, interactive: true)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(currentPage != 2 ? "التالي" : "البدء")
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
    var isActive = true

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                switch image {
                case "Bitmap":
                    SignAnimationView()
                        .accessibilityHidden(true)
                        .padding(.vertical, 20)
                case "Bitmap2":
                    SaveAnimationView()
                        .accessibilityHidden(true)
                        .padding(.vertical, 20)
                case "Widget":
                    WidgetAnimationView(isActive: isActive)
                        .accessibilityHidden(true)
                        .padding(.vertical, 20)
                default:
                    Image(image)
                        .accessibilityHidden(true)
                        .padding(.vertical, 40)
                }

                Text(title)
                    .font(.largeTitle.weight(.medium))
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(text)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)
        }
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
