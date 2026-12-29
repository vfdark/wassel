import SwiftUI

struct CommunicationGlassSurface<S: InsettableShape>: ViewModifier {
    let shape: S
    let tint: Color?
    let fallback: Color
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
            content.background(fallback, in: shape)
                .overlay {
                    if contrast == .increased {
                        shape.strokeBorder(.primary.opacity(0.7), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}

extension View {
    func conversationControlGlass() -> some View {
        font(.system(size: 18, weight: .medium))
            .frame(width: 34, height: 34)
            .communicationGlass(in: RoundedRectangle(cornerRadius: 11),
                                fallback: Color(.secondarySystemBackground), interactive: true)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }

    func communicationGlass<S: InsettableShape>(
        in shape: S,
        tint: Color? = nil,
        fallback: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(CommunicationGlassSurface(
            shape: shape,
            tint: tint,
            fallback: fallback ?? tint ?? Color(.systemBackground),
            isInteractive: interactive
        ))
    }
}
