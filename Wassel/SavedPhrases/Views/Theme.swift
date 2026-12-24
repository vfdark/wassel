import SwiftUI
import UIKit

enum Theme {
    static let maroon = Color(red: 0x6D / 255, green: 0x22 / 255, blue: 0x39 / 255)
    static let accent = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 1, green: 0.72, blue: 0.80, alpha: 1)
        }
        return UIColor(red: 0x6D / 255, green: 0x22 / 255, blue: 0x39 / 255, alpha: 1)
    })
    static let surface = Color(.secondarySystemBackground)
    static let background = CommunicationColors.background
}

extension View {
    func card(radius: CGFloat = 18, interactive: Bool = false) -> some View {
        communicationGlass(in: RoundedRectangle(cornerRadius: radius),
                           fallback: Theme.surface, interactive: interactive)
    }
}
