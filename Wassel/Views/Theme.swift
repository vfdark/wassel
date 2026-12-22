import SwiftUI

enum Theme {
    static let maroon = Color(red: 0x6D / 255, green: 0x22 / 255, blue: 0x39 / 255)
    static let blue = Color(red: 0xD2 / 255, green: 0xE7 / 255, blue: 0xFF / 255)
    static let background = Color(red: 0xFA / 255, green: 0xF9 / 255, blue: 0xF5 / 255)
}

extension View {
    func card(radius: CGFloat = 16) -> some View {
        background(Theme.blue, in: RoundedRectangle(cornerRadius: radius))
            .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
    }
}
