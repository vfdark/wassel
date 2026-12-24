import SwiftUI

struct SavedPhrasesView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var phraseToDelete: Phrase?
    @State private var vm: SavedPhrasesViewModel

    init(store: PhraseStore) { _vm = State(initialValue: SavedPhrasesViewModel(store: store)) }

    var body: some View {
        VStack(spacing: 16) {
            Header(title: "المحفوظات",
                   onEdit: vm.isEmpty ? nil : { vm.isEditing.toggle() })
            if vm.isEmpty { emptyState } else { content }
        }
        .background(Theme.background)
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .environment(\.layoutDirection, .rightToLeft)
        .tint(Theme.maroon)
        .alert("حذف العبارة؟", isPresented: Binding(
            get: { phraseToDelete != nil },
            set: { if !$0 { phraseToDelete = nil } }
        ), presenting: phraseToDelete) { phrase in
            Button("حذف", role: .destructive) { vm.delete(phrase) }
            Button("إلغاء", role: .cancel) {}
        } message: { phrase in
            Text(phrase.text)
        }
    }

    // One scroll view: the header stays fixed, everything below it scrolls.
    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                SearchBar(prompt: "ابحث عن المحفوظ", text: $vm.searchText)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip("الكل", "square.grid.2x2", nil)
                        ForEach(vm.stripCategories) { chip($0.title, $0.icon, $0) }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 4)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 16) {
                    ForEach(vm.filtered) { phraseCard($0) }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 4)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func chip(_ title: String, _ icon: String, _ category: PhraseCategory?) -> some View {
        Button { vm.selected = category } label: {
            CategoryTile(title: title, icon: icon, isSelected: vm.selected == category)
                .frame(width: dynamicTypeSize.isAccessibilitySize ? 150 : 80)
        }
        .buttonStyle(.plain)
    }

    private func phraseCard(_ phrase: Phrase) -> some View {
        VStack(spacing: 18) {
            Image(systemName: phrase.category.icon)
                .font(.system(size: 46))
                .foregroundStyle(Theme.maroon)
                .frame(height: 56)
            SelectableText(text: phrase.text, alignment: .center)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 170)
        .card(radius: 18)
        .overlay(alignment: .topLeading) {
            if vm.isEditing {
                Button { phraseToDelete = phrase } label: {
                    Image(systemName: "minus.circle.fill").font(.title2)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("حذف العبارة")
                .accessibilityHint(phrase.text)
            }
        }
    }

    private var emptyState: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(.minimalCoffeeCardStackWithBookmark)
                    .resizable().scaledToFit()
                    .frame(maxWidth: 240)
                    .accessibilityHidden(true)
                    .padding(.bottom, 32)
                Text("لاتوجد عبارات محفوظة").font(.title.weight(.semibold))
                Text("اضغط على علامة الحفظ لحفظ العبارة")
                    .font(.body).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 360)
        }
        .defaultScrollAnchor(.center, for: .alignment)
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
