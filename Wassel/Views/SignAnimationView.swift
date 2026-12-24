import SwiftUI

struct SignAnimationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var showCard = false
    @State private var showText = false
    @State private var showCheck = false

    private let burgundy = Color("Burgundy")
    private let lightBlue = Color(red: 0.76, green: 0.85, blue: 0.98)

    // Hand Poses
    private let poses: [(left: String, right: String, x: CGFloat, y: CGFloat, angle: Double)] = [
        ("hand.raised.fill", "hand.raised.fill", 22, 14, 0),
        ("hand.point.up.left.fill", "hand.raised.fill", 12, 4, 15),
        ("hand.thumbsup.fill", "hand.raised.fill", 18, 20, -10),
        ("hand.point.right.fill", "hand.point.right.fill", 26, 8, 20),
        ("hand.wave.fill", "hand.thumbsup.fill", 10, 16, -15)
    ]

    var body: some View {
        ZStack {
            // Back Circle
            Circle()
                .fill(Color(red: 0.92, green: 0.94, blue: 0.96))
                .frame(width: 220, height: 220)
                .offset(x: 30)

            // Camera Screen
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.white)
                    .stroke(burgundy, lineWidth: 2)
                RoundedRectangle(cornerRadius: 8)
                    .fill(lightBlue)
                    .padding(12)
                    .padding(.bottom, 8)
                Image(systemName: "viewfinder")
                    .resizable()
                    .fontWeight(.ultraLight)
                    .foregroundStyle(.white)
                    .frame(width: 125, height: 105)
                    .offset(y: -4)
                person
            }
            .frame(width: 170, height: 155)
            .offset(x: -45, y: -25)

            // Text Card
            card
                .offset(x: showCard ? 45 : 220, y: 65)
                .opacity(showCard ? 1 : 0)

            // Check Mark
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(burgundy.opacity(0.7), in: Circle())
                .scaleEffect(showCheck ? 1 : 0.1)
                .opacity(showCheck ? 1 : 0)
                .offset(x: 130, y: 32)
        }
        .frame(width: 320, height: 260)
        .environment(\.layoutDirection, .leftToRight)
         .task(id: reduceMotion) {
            if reduceMotion {
                showCard = true
                showText = true
                showCheck = true} else {
                try? await play()
            }
        }
    }

    // Person Shape
    private var person: some View {
        let pose = poses[step]

        return ZStack {
            Circle()
                .fill(burgundy)
                .frame(width: 30, height: 30)
                .offset(y: -28)
            UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30)
                .fill(burgundy)
                .frame(width: 76, height: 58)
                .offset(y: 28)

            // Left Hand
            hand(pose.left)
                .rotationEffect(.degrees(pose.angle))
                .offset(x: -pose.x, y: pose.y)

            // Right Hand
            hand(pose.right)
                .scaleEffect(x: -1)
                .rotationEffect(.degrees(-pose.angle))
                .offset(x: pose.x, y: 30 - pose.y)
        }
    }

    // Hand Shape
    private func hand(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 24))
            .foregroundStyle(.white)
            .shadow(color: burgundy, radius: 2)
            .contentTransition(.symbolEffect(.replace))
    }

    // Card Shape
    private var card: some View {
        HStack(spacing: 12) {
            VStack(alignment: .trailing, spacing: 10) {
                Capsule().frame(width: showText ? 100 : 0, height: 5)
                Capsule().frame(width: showText ? 75 : 0, height: 5)
            }
            .frame(width: 100, alignment: .trailing)
            Image(systemName: "cup.and.saucer")
                .foregroundStyle(burgundy)
                .frame(width: 36, height: 36)
                .background(lightBlue, in: RoundedRectangle(cornerRadius: 8))
        }
        .frame(width: 180, height: 70)
        .background(.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(burgundy, lineWidth: 2))
    }

    // Animation Loop
    private func play() async throws {
        while !Task.isCancelled {
            // Signing Motion
            for index in poses.indices {
                withAnimation(.easeInOut(duration: 0.35)) { step = index }
                try await Task.sleep(for: .seconds(0.45))
            }

            // Show Result
            withAnimation(.spring(duration: 0.5)) { showCard = true }
            try await Task.sleep(for: .seconds(0.5))
            withAnimation(.easeOut(duration: 0.6)) { showText = true }
            try await Task.sleep(for: .seconds(0.7))
            withAnimation(.spring(duration: 0.4, bounce: 0.6)) { showCheck = true }
            try await Task.sleep(for: .seconds(1.5))

            // Reset
            withAnimation(.easeIn(duration: 0.3)) {
                showCard = false
                showText = false
                showCheck = false
            }
            try await Task.sleep(for: .seconds(0.5))
        }
    }
}

#Preview {
    SignAnimationView()
}
