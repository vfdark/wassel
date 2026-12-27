import SwiftUI

@main struct MyApp: App {
    private let phraseStore = PhraseStore()

    var body: some Scene {
        WindowGroup {
            ContentView(phraseStore: phraseStore)
        }
    }
}
