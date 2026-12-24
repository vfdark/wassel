import SwiftUI

struct SavedPhrasesView: View {
    @State private var vm: SavedPhrasesViewModel

    init(store: PhraseStore) { _vm = State(initialValue: SavedPhrasesViewModel(store: store)) }

    var body: some View {
        VStack(spacing: 16) {
            Header(title: "المحفوظات",
                   onEdit: vm.isEmpty ? nil : { vm.isEditing.toggle() })
            if vm.isEmpty { emptyState } else { content }
        }
        .background(Theme.background.ignoresSafeArea())
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .environment(\.layoutDirection, .rightToLeft)
        .tint(Theme.maroon)
    }

    @ViewBuilder private var content: some View {
        SearchBar(prompt: "ابحث عن المحفوظ", text: $vm.searchText)

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("الكل", "square.grid.2x2", nil)
                ForEach(vm.stripCategories) { chip($0.title, $0.icon, $0) }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
        }

        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                ForEach(vm.filtered) { phraseCard($0) }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 4)
        }
    }

    private func chip(_ title: String, _ icon: String, _ category: PhraseCategory?) -> some View {
        Button { vm.selected = category } label: {
            CategoryTile(title: title, icon: icon, isSelected: vm.selected == category).frame(width: 80)
        }
    }

    private func phraseCard(_ phrase: Phrase) -> some View {
        VStack(spacing: 18) {
            Image(systemName: phrase.category.icon)
                .font(.system(size: 46))
                .foregroundStyle(Theme.maroon)
                .frame(height: 56)
            Text(phrase.text)
                .font(.system(size: 19))
                .multilineTextAlignment(.center)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .frame(height: 170)
        .card(radius: 18)
        .overlay(alignment: .topLeading) {
            if vm.isEditing {
                Button { vm.delete(phrase) } label: {
                    Image(systemName: "minus.circle.fill").font(.title2)
                }
                .padding(8)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(.minimalCoffeeCardStackWithBookmark)
                .resizable().scaledToFit()
                .frame(width: 240)
                .padding(.bottom, 32)
            Text("لاتوجد عبارات محفوظة").font(.system(size: 30, weight: .semibold))
            Text("اضغط على علامة الحفظ لحفظ العبارة")
                .font(.system(size: 19)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Empty") {
    NavigationStack {
        SavedPhrasesView(store: PhraseStore(key: "previewEmpty"))
    }
}

#Preview("With phrases") {
    let store = PhraseStore(key: "previewFilled")
    store.add("هل تمر الحافلة من هنا؟", to: .transport)
    store.add("عندي موعد اليوم", to: .health)
    store.add("أريد قهوتي باردة", to: .cafe)
    store.add("كيف أستخدم هذا الجهاز؟", to: .sport)
    store.add("أريد قائمة الطعام", to: .restaurant)
    store.add("أريد قهوة بدون سكر", to: .cafe)
    return NavigationStack {
        SavedPhrasesView(store: store)
    }
}
