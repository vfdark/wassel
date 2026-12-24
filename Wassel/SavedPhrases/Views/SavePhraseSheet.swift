import SwiftUI

struct SavePhraseSheet: View {
    @State private var vm: SavePhraseViewModel
    @State private var showAll = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    init(text: String, store: PhraseStore) {
        _vm = State(initialValue: SavePhraseViewModel(text: text, store: store))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("حفظ العبارة").font(.title.weight(.semibold)).accessibilityAddTraits(.isHeader)

                SelectableText(text: vm.text, style: .title2, alignment: .center)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .card(radius: 16)

                Text("اختر تصنيفا")
                    .font(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: dynamicTypeSize.isAccessibilitySize ? 1 : 3), spacing: 8) {
                    ForEach(vm.quickCategories) { category in
                        Button { vm.selected = category } label: {
                            CategoryTile(title: category.title, icon: category.icon,
                                         height: 114, isSelected: vm.selected == category)
                        }
                    }
                    Button { showAll = true } label: {
                        CategoryTile(title: "مزيد", icon: "more", height: 114)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    vm.save()
                    dismiss()
                } label: {
                    Text("حفظ")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .communicationGlass(in: RoundedRectangle(cornerRadius: 14),
                                            tint: Theme.maroon, interactive: true)
                }
                .buttonStyle(.plain)
                .opacity(vm.canSave ? 1 : 0.55)
                .disabled(!vm.canSave)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 16)
        }
        .background(Theme.background.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .tint(Theme.maroon)
        .presentationDetents([.height(620), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(40)
        .presentationBackground(Theme.background)
        .sheet(isPresented: $showAll) {
            NavigationStack { CategoriesView { vm.selected = $0 } }
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

// Preview only: shows the sheet over an empty dimmed screen
#Preview {
    Theme.background
        .ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            SavePhraseSheet(text: "أريد قهوة سوداء بدون سكر",
                            store: PhraseStore(key: "previewSheet"))
        }
}
