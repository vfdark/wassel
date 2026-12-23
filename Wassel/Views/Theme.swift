import SwiftUI

enum Theme {
    static let maroon = Color(red: 0x6D / 255, green: 0x22 / 255, blue: 0x39 / 255)
    static let surface = Color.white
    static let background = Color(red: 0xFA / 255, green: 0xF9 / 255, blue: 0xF5 / 255)
}

extension View {
    func card(radius: CGFloat = 18) -> some View {
        background(Theme.surface, in: RoundedRectangle(cornerRadius: radius))
            .shadow(color: .black.opacity(0.07), radius: 8, y: 3)
    }
}
