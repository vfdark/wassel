import SwiftUI

struct SaveAnimationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var current = 0
    @State private var showCard = false
    @State private var marked = false
    @State private var savedCount = 0
    @State private var replay = false

    private let burgundy = Color("Burgundy")
    private let lightBlue = Color(red: 0.82, green: 0.91, blue: 1)

    // Saved Phrases
    private let phrases: [(text: String, icon: String)] = [
        ("أريد قهوة سوداء بدون سكر", "cup.and.saucer.fill"),
        ("أريد قائمة الطعام", "fork.knife"),
        ("هل تمر الحافلة من هنا؟", "bus.fill")
    ]

    var body: some View {
        ZStack {
            // New Request
            HStack(spacing: 10) {
                Text(phrases[current].text)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Image(systemName: phrases[current].icon)
                    .foregroundStyle(burgundy)
                    .frame(width: 36, height: 36)
                    .background(lightBlue, in: RoundedRectangle(cornerRadius: 10))
            }
            .padding(.horizontal, 14)
            .frame(width: 260, height: 68)
            .background(.white, in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: burgundy.opacity(0.2), radius: 8, y: 4)
            .scaleEffect(showCard ? 1 : 0.5)
            .opacity(showCard ? 1 : 0)
            .offset(y: -65)

            // Saved List
            ForEach(phrases.indices, id: \.self) { index in
                savedRow(index)
                    .scaleEffect(replay && index == 0 ? 1.12 : 1)
                    .opacity(index < savedCount ? 1 : 0)
                    .offset(y: index < savedCount ? CGFloat(15 + index * 43) : -65)
            }

            // Big Bookmark
            Image(systemName: "bookmark.fill")
                .font(.system(size: 70))
                .foregroundStyle(burgundy)
                .shadow(color: .black.opacity(0.2), radius: 6, y: 4)
                .scaleEffect(marked ? 1 : 0.1)
                .opacity(marked ? 1 : 0)
                .offset(x: -112, y: -90)

            // Tap Hand
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 36))
                .foregroundStyle(burgundy)
                .opacity(replay ? 1 : 0)
                .offset(x: -130, y: 35)
        }
        .frame(width: 320, height: 260)
        .environment(\.layoutDirection, .leftToRight)
         .task(id: reduceMotion) {
            if reduceMotion {
                savedCount = phrases.count
                showCard = false
                marked = false
                replay = false} else {
                try? await play()
            }
        }
    }

    // Saved Row
    private func savedRow(_ index: Int) -> some View {
        let selected = replay && index == 0

        return HStack(spacing: 8) {
            Image(systemName: "bookmark.fill")
            Text(phrases[index].text)
                .font(.system(size: 13))
                .frame(maxWidth: .infinity, alignment: .trailing)
            Image(systemName: phrases[index].icon)
        }
        .foregroundStyle(selected ? .white : burgundy)
        .padding(.horizontal, 12)
        .frame(width: 230, height: 36)
        .background(selected ? burgundy : lightBlue, in: Capsule())
    }

    // Animation Loop
    private func play() async throws {
        while !Task.isCancelled {
            for index in phrases.indices {
                current = index
                withAnimation(.spring(duration: 0.4)) { showCard = true }
                try await Task.sleep(for: .seconds(0.6))
                withAnimation(.spring(duration: 0.5, bounce: 0.6)) { marked = true }
                try await Task.sleep(for: .seconds(0.8))
                withAnimation(.easeInOut(duration: 0.5)) {
                    savedCount = index + 1
                    showCard = false
                    marked = false
                }
                try await Task.sleep(for: .seconds(0.5))
            }

            // Quick Show
            withAnimation(.spring(duration: 0.4, bounce: 0.5)) { replay = true }
            try await Task.sleep(for: .seconds(1.8))

            // Reset
            withAnimation(.easeIn(duration: 0.3)) {
                replay = false
                savedCount = 0
            }
            try await Task.sleep(for: .seconds(0.5))
        }
    }
}

#Preview {
    SaveAnimationView()
}
