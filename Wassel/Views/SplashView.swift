import SwiftUI

struct SplashView: View {
    @State private var showOnboarding = false

    var body: some View {
        if showOnboarding {
            OnboardingView()
        } else {
            ZStack {
                RadialGradient(
                    colors: [Color("Burgundy"), Color("SplashBlue")],
                    center: .center,
                    startRadius: 40,
                    endRadius: 600
                )
                .ignoresSafeArea()

                Image("wasl-white-transparent")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 280)
            }
            .task {
                try? await Task.sleep(for: .seconds(3))
                showOnboarding = true
            }
        }
    }
}

#Preview {
    SplashView()
}
