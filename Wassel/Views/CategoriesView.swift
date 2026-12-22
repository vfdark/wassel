import SwiftUI

struct CategoriesView: View {
    var onSelect: (PhraseCategory) -> Void = { _ in }
    @State private var vm = CategoriesViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Header(title: "كل التصنيفات")
            SearchBar(prompt: "ابحث عن التصنيف", text: $vm.searchText)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {   // leading = right in RTL
                    Text("تصنيفات اخرى").font(.system(size: 28))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 16) {
                        ForEach(vm.results) { category in
                            Button {
                                onSelect(category)
                                dismiss()
                            } label: {
                                CategoryTile(title: category.title, icon: category.icon, height: 100)
                            }
                        }
                    }
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 8)
            }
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
