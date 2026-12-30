import SwiftUI

@main
struct WasselApp: App {
    private let phraseStore = PhraseStore()

    var body: some Scene {
        WindowGroup {
            ContentView(phraseStore: phraseStore)
        }
    }
}
