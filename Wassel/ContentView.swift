import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showsSplash = true

    var body: some View {
        Group {
            if showsSplash {
                SplashView { showsSplash = false }
            } else if hasCompletedOnboarding {
                CameraTranslationView()
            } else {
                OnboardingView { hasCompletedOnboarding = true }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
