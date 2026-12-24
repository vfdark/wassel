import SwiftUI

struct SplashView: View {
    let onComplete: () -> Void

    var body: some View {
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
                .accessibilityLabel("وصل")
        }
        .task {
            do {
                try await Task.sleep(for: .seconds(3))
                onComplete()
            } catch {
                // The splash was removed before the delay completed.
            }
        }
    }
}

#Preview {
    SplashView(onComplete: {})
}
