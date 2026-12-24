import SwiftUI
import UIKit

enum CommunicationColors {
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemBackground
            : UIColor(red: 250 / 255.0, green: 249 / 255.0, blue: 245 / 255.0, alpha: 1)
    })

    static let surface = Color(
        red: 190 / 255.0,
        green: 216 / 255.0,
        blue: 252 / 255.0
    )

    static let primary = Color(
        red: 100 / 255.0,
        green: 39 / 255.0,
        blue: 57 / 255.0
    )
}

