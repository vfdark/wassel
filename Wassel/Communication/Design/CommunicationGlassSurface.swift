import SwiftUI

struct CommunicationGlassSurface<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color
    let isInteractive: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    @ViewBuilder
    func body(content: Content) -> some View {
        // Requires the iOS 26 SDK to compile. Older OS versions use solid fill.
        // Respect system preferences instead of adding duplicate app settings.
        if #available(iOS 26.0, *), !reduceTransparency, contrast != .increased {
            content.glassEffect(
                .regular.tint(tint).interactive(isInteractive),
                in: shape
            )
        } else {
            content.background(tint, in: shape)
        }
    }
}

extension View {
    func communicationGlass<S: Shape>(
        in shape: S,
        tint: Color,
        interactive: Bool = false
    ) -> some View {
        modifier(CommunicationGlassSurface(
            shape: shape,
            tint: tint,
            isInteractive: interactive
        ))
    }
}
