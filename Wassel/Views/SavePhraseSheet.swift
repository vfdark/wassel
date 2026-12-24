import SwiftUI

struct SavePhraseSheet: View {
    @State private var vm: SavePhraseViewModel
    @State private var showAll = false
    @Environment(\.dismiss) private var dismiss
    private let onSaved: () -> Void

    init(text: String, store: PhraseStore, onSaved: @escaping () -> Void = {}) {
        _vm = State(initialValue: SavePhraseViewModel(text: text, store: store))
        self.onSaved = onSaved
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("حفظ العبارة").font(.system(size: 30, weight: .semibold))

            Text(vm.text)
                .font(.system(size: 24))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 72)
                .card(radius: 16)

            Text("اختر تصنيفا")
                .font(.system(size: 26))
                .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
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
            .sensoryFeedback(.selection, trigger: vm.selected)

            Button {
                vm.save()
                onSaved()
                dismiss()
            } label: {
                Text("حفظ")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Theme.maroon, in: RoundedRectangle(cornerRadius: 14))
            }
            .disabled(!vm.canSave)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
        .frame(maxHeight: .infinity, alignment: .top)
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
