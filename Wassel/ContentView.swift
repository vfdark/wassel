import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showsSplash = true
    @State private var pendingWidgetURL: URL?
    let phraseStore: PhraseStore

    var body: some View {
        Group {
            if showsSplash {
                SplashView { showsSplash = false }
            } else if hasCompletedOnboarding {
                CameraTranslationView(phraseStore: phraseStore, widgetURL: $pendingWidgetURL)
            } else {
                OnboardingView { hasCompletedOnboarding = true }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onOpenURL { url in
            guard url.scheme == "wassel", url.host == "phrase" else { return }
            pendingWidgetURL = url
        }
    }
}
