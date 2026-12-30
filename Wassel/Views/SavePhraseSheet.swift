import SwiftUI

struct SavePhraseSheet: View {
    @State private var vm: SavePhraseViewModel
    @State private var showAll = false
    @State private var showsSaveError = false
    private let onSaved: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight
    @ScaledMetric(relativeTo: .title) private var titleSize = 30.0
    @ScaledMetric(relativeTo: .title2) private var categoryTitleSize = 26.0
    @Environment(\.dismiss) private var dismiss

    init(text: String, store: PhraseStore, onSaved: @escaping () -> Void = {}) {
        self.onSaved = onSaved
        _vm = State(initialValue: SavePhraseViewModel(text: text, store: store))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("حفظ العبارة").font(.system(size: titleSize, weight: legibilityWeight == .bold ? .bold : .semibold)).accessibilityAddTraits(.isHeader)

                SelectableText(text: vm.text, style: .title2, alignment: .center)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .card(radius: 16)

                Text("التصنيف")
                    .font(.system(size: categoryTitleSize, weight: legibilityWeight == .bold ? .bold : .regular))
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
                .sensoryFeedback(.selection, trigger: vm.selected)

                Button {
                    guard vm.canSave else { return }
                    do {
                        try vm.save()
                        onSaved()
                        dismiss()
                    } catch {
                        showsSaveError = true
                    }
                } label: {
                    Text("حفظ")
                        .font(.system(size: titleSize, weight: legibilityWeight == .bold ? .bold : .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Theme.maroon, in: RoundedRectangle(cornerRadius: 14))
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
        .alert("تعذّر حفظ العبارة", isPresented: $showsSaveError) {
            Button("حسنًا", role: .cancel) {}
        } message: {
            Text("يُرجى المحاولة مرة أخرى. محفوظاتك الحالية ما تغيّرت.")
        }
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
                            store: PhraseStore(inMemory: true))
        }
}
