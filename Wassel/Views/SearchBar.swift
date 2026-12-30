import SwiftUI

struct SearchBar: View {
    let prompt: String
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            TextField("", text: $text)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    if text.isEmpty {
                        Text(prompt)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .submitLabel(.search)
                .focused($isFocused)
                .onSubmit { isFocused = false }
                .accessibilityLabel(prompt)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("مسح البحث")
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(minHeight: 48)
        .communicationGlass(in: Capsule(), fallback: Theme.surface)
        .padding(.horizontal, 20)
    }
}

#Preview {
    SearchBar(prompt: "ابحث عن المحفوظ", text: .constant(""))
        .environment(\.layoutDirection, .rightToLeft)
}
