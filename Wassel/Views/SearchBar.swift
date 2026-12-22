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
        .background(Theme.blue, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.maroon.opacity(0.5)))
        .padding(.horizontal, 20)
    }
}

#Preview {
    SearchBar(prompt: "ابحث عن المحفوظ", text: .constant(""))
        .environment(\.layoutDirection, .rightToLeft)
}
