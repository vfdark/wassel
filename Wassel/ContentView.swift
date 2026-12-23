import SwiftUI

struct ContentView: View {
    var body: some View {
        CameraTranslationView()
            .environment(\.layoutDirection, .rightToLeft)
    }
}
