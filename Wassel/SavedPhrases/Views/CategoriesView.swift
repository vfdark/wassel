import SwiftUI

struct CategoriesView: View {
    var onSelect: (PhraseCategory) -> Void = { _ in }
    @State private var vm = CategoriesViewModel()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 31) {
            Header(title: "كل التصنيفات")
            SearchBar(prompt: "ابحث عن التصنيف", text: $vm.searchText)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {   // leading = right in RTL
                    Text("تصنيفات اخرى").font(.title2).accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: dynamicTypeSize.isAccessibilitySize ? 1 : 3), spacing: 16) {
                        ForEach(vm.results) { category in
                            Button {
                                onSelect(category)
                                dismiss()
                            } label: {
                                CategoryTile(title: category.title, icon: category.icon, height: 100)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 35)
                .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.top, 8)
        .background(Theme.background)
        .toolbar(.hidden, for: .automatic)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    CategoriesView()
}
