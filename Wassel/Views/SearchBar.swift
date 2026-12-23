import SwiftUI

struct SearchBar: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.maroon)
                .scaleEffect(x: -1)
            TextField("", text: $text,
                      prompt: Text(prompt).foregroundStyle(.black.opacity(0.85)))
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.black.opacity(0.1)))
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        .padding(.horizontal, 20)
    }
}

#Preview {
    SearchBar(prompt: "ابحث عن المحفوظ", text: .constant(""))
        .environment(\.layoutDirection, .rightToLeft)
}
