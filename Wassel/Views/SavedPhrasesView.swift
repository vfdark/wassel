import SwiftUI

struct SavedPhrasesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let onNewRequest: () -> Void
    @State private var openedPhrase: Phrase?
    @State private var returnsToCamera = false
    @State private var showsDeleteError = false
    @State private var phraseToDelete: Phrase?
    @State private var vm: SavedPhrasesViewModel

    init(store: PhraseStore, onNewRequest: @escaping () -> Void = {}) {
        _vm = State(initialValue: SavedPhrasesViewModel(store: store))
        self.onNewRequest = onNewRequest
    }

    var body: some View {
        VStack(spacing: 16) {
            Header(title: "المحفوظات",
                   onEdit: vm.isEmpty ? nil : { vm.isEditing.toggle() })
            if vm.store.isReadOnly {
                Text("تعذّر فتح التخزين. المحفوظات القديمة متاحة للقراءة فقط.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
            }
            if vm.isEmpty { emptyState } else { content }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Link(destination: URL(string: "https://abiding-crafter-ec8.notion.site/448655c6cd2c81818a9ff9a390e8e9d1")!) {
                Text("سياسة الخصوصية")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.maroon)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .background(Theme.background)
        }
        .background(Theme.background.ignoresSafeArea())
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .environment(\.layoutDirection, .rightToLeft)
        .tint(Theme.maroon)
        .onChange(of: vm.stripCategories) { _, categories in
            if let selected = vm.selected, !categories.contains(selected) { vm.selected = nil }
        }
        .fullScreenCover(item: $openedPhrase, onDismiss: {
            if returnsToCamera {
                returnsToCamera = false
                onNewRequest()
                dismiss()
            }
        }) { phrase in
            ConversationView(request: phrase.text, phraseStore: vm.store, onNewRequest: {
                returnsToCamera = true
            })
        }
        .alert("حذف العبارة؟", isPresented: Binding(
            get: { phraseToDelete != nil },
            set: { if !$0 { phraseToDelete = nil } }
        ), presenting: phraseToDelete) { phrase in
            Button("حذف", role: .destructive) {
                do { try vm.delete(phrase) } catch { showsDeleteError = true }
            }
            Button("إلغاء", role: .cancel) {}
        } message: { phrase in
            Text(phrase.text)
        }
        .alert("تعذّر حذف العبارة", isPresented: $showsDeleteError) {
            Button("حسنًا", role: .cancel) {}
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
        Group {
            if vm.isEditing {
                phraseCardContent(phrase, isSelectable: true)
            } else {
                Button { openedPhrase = phrase } label: {
                    phraseCardContent(phrase, isSelectable: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(phrase.text)
                .accessibilityHint("فتح المحادثة")
            }
        }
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

    private func phraseCardContent(_ phrase: Phrase, isSelectable: Bool) -> some View {
        VStack(spacing: 18) {
            Image(systemName: phrase.category.icon)
                .font(.system(size: 46))
                .foregroundStyle(colorScheme == .dark ? Theme.accent : Theme.maroon)
                .frame(height: 56)
            if isSelectable {
                SelectableText(text: phrase.text, alignment: .center)
            } else {
                Text(phrase.text)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 170)
        .card(radius: 18)
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }

    private var emptyState: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(.minimalCoffeeCardStackWithBookmark)
                    .resizable().scaledToFit()
                    .frame(maxWidth: 240)
                    .accessibilityHidden(true)
                    .padding(.bottom, 32)
                Text("لا توجد عبارات محفوظة").font(.title.weight(.semibold))
                Text("علامة الحفظ تضيف العبارة هنا")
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
        SavedPhrasesView(store: PhraseStore(inMemory: true))
    }
}

#Preview("With phrases") {
    let store = PhraseStore(inMemory: true)
    try? store.add("هل تمر الحافلة من هنا؟", to: .transport)
    try? store.add("عندي موعد اليوم", to: .health)
    try? store.add("أريد قهوتي باردة", to: .cafe)
    try? store.add("كيف أستخدم هذا الجهاز؟", to: .sport)
    try? store.add("أريد قائمة الطعام", to: .restaurant)
    try? store.add("أريد قهوة بدون سكر", to: .cafe)
    return NavigationStack {
        SavedPhrasesView(store: store)
    }
}
