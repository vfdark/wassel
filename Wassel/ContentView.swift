import SwiftUI

struct ContentView: View {
    @State private var store = PhraseStore()
    @State private var showSave = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Button("حفظ عبارة") { showSave = true }
                NavigationLink("المحفوظات") {
                    SavedPhrasesView(store: store)
                }
            }
            .sheet(isPresented: $showSave) {
                SavePhraseSheet(text: "أريد قهوة سوداء بدون سكر", store: store)
            }
        }
    }
}

#Preview {
    ContentView()
}
