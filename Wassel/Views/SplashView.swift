import SwiftUI

struct SplashView: View {
    let onComplete: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var handIsDocked = false
    @State private var wordReveal: CGFloat = 0
    @State private var showsFullLogo = false
    @State private var isTurningPage = false
    @State private var pageAngle: Double = 0

    private let logoWidth: CGFloat = 280
    private let logoHeight: CGFloat = 280 * 205 / 300

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color("Burgundy"), Color("SplashBlue")],
                center: .center,
                startRadius: 40,
                endRadius: 600
            )
            .ignoresSafeArea()

            Group {
                if reduceMotion || (showsFullLogo && !isTurningPage) {
                    // Use the complete wordmark at rest.
                    logo
                } else {
                    animatedLogo
                }
            }
            // Logo artwork has physical positions independent of the app's Arabic layout.
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("وصل")
        }
        .task(id: reduceMotion) { await playSplash() }
    }

    private var animatedLogo: some View {
        ZStack {
            if isTurningPage {
                logo
                    .mask(LogoMask(part: .logoBelowPage).fill(style: FillStyle(eoFill: true)))
                logo
                    .mask(LogoMask(part: .page))
                    .rotation3DEffect(
                        .degrees(pageAngle),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: UnitPoint(x: 92.5 / 300, y: 156.0 / 205),
                        perspective: 0.48
                    )
            } else {
                logo
                    .mask(LogoMask(part: .letters))
                    .mask(RightToLeftReveal(progress: wordReveal))
                logo
                    .mask(LogoMask(part: .hand))
                    .scaleEffect(handIsDocked ? 1 : 1.65, anchor: UnitPoint(x: 0.85, y: 148.5 / 205))
                    .offset(
                        x: handIsDocked ? 0 : -0.35 * logoWidth,
                        y: handIsDocked ? 0 : (0.5 - 148.5 / 205) * logoHeight
                    )
            }
        }
    }

    private var logo: some View {
        Image("wasl-splash-vector")
            .resizable()
            .frame(width: logoWidth, height: logoHeight)
    }

    private func playSplash() async {
        do {
            if reduceMotion {
                try await Task.sleep(for: .seconds(1))
            } else {
                handIsDocked = false
                wordReveal = 0
                showsFullLogo = false
                isTurningPage = false
                pageAngle = 0
                try await Task.sleep(for: .seconds(1))

                withAnimation(.easeInOut(duration: 0.65)) { handIsDocked = true }
                try await Task.sleep(for: .seconds(0.65))

                withAnimation(.easeInOut(duration: 1.1)) { wordReveal = 1 }
                try await Task.sleep(for: .seconds(1.15))
                showsFullLogo = true
                try await Task.sleep(for: .seconds(0.25))

                isTurningPage = true
                withAnimation(.easeInOut(duration: 0.3)) { pageAngle = 42 }
                try await Task.sleep(for: .seconds(0.3))
                withAnimation(.easeInOut(duration: 0.35)) { pageAngle = 0 }
                try await Task.sleep(for: .seconds(0.4))
                isTurningPage = false
                try await Task.sleep(for: .seconds(1.4))
            }
            onComplete()
        } catch {
            // Leaving the splash or changing Reduce Motion cancels the sequence.
        }
    }
}

private struct RightToLeftReveal: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // Begin at the seam between the hand and the letters.
        let rightEdge = rect.width * 221 / 300
        let width = rightEdge * progress
        return Path(CGRect(x: rect.minX + rightEdge - width, y: rect.minY,
                           width: width, height: rect.height))
    }
}

// Coordinates follow the artwork in the original 300 × 205 asset.
private struct LogoMask: Shape {
    enum Part { case hand, letters, logoBelowPage, page }
    let part: Part

    func path(in rect: CGRect) -> Path {
        let seam: [CGPoint] = [
            .init(x: 221, y: 0), .init(x: 221, y: 125), .init(x: 219, y: 138),
            .init(x: 215, y: 151), .init(x: 212, y: 162), .init(x: 212, y: 205)
        ]
        // Follow the gap between the pages up to their actual meeting point.
        let page: [CGPoint] = [
            .init(x: 0, y: 115), .init(x: 92.5, y: 115), .init(x: 92.5, y: 156.5),
            .init(x: 89, y: 154.5), .init(x: 84, y: 151), .init(x: 78, y: 148),
            .init(x: 70, y: 144), .init(x: 62, y: 142), .init(x: 52, y: 140),
            .init(x: 43, y: 141), .init(x: 32, y: 144), .init(x: 21, y: 149),
            .init(x: 0, y: 155)
        ]
        let edge: CGFloat = part == .hand ? 300 : 0
        let outline = seam + [.init(x: edge, y: 205), .init(x: edge, y: 0)]

        func polygon(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points.map {
                CGPoint(x: rect.minX + $0.x * rect.width / 300,
                        y: rect.minY + $0.y * rect.height / 205)
            })
            path.closeSubpath()
            return path
        }

        if part == .page { return polygon(page) }
        if part == .logoBelowPage {
            var result = Path(rect)
            result.addPath(polygon(page))
            return result
        }
        return polygon(outline)
    }
}

#Preview {
    SplashView(onComplete: {})
}
