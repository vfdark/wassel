import SwiftUI

struct WidgetAnimationView: View {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    private let ink = Color("Burgundy")
    private let sky = Color(red: 0.82, green: 0.91, blue: 1)

    private var placed: Bool { step >= 2 }
    private var zoom: Bool { step >= 4 }

    var body: some View {
        ZStack {
            phone
            if !placed {
                VStack(spacing: 12) {
                    Capsule().fill(.gray.opacity(0.4)).frame(width: 28, height: 3)
                    Text("وصل").font(.system(size: 14, weight: .bold))
                    Spacer()
                }
                .padding(.top, 8)
                .frame(width: 162, height: 180)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 23))
                .offset(y: 72)
                .transition(.move(edge: .bottom))
            }
            widget
                .frame(width: 248)
                .environment(\.layoutDirection, .rightToLeft)
                .scaleEffect(zoom ? 1 : step == 1 ? 0.66 : 0.57)
                .offset(y: zoom ? -22 : placed ? -88 : step == 1 ? 40 : 79)
                .overlay {
                    if !reduceMotion && (step == 1 || step == 2 || step == 4) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 28))
                            .shadow(color: .white, radius: 2)
                            .offset(x: zoom ? -101 : 0, y: zoom ? 24 : placed ? -70 : 58)
                    }
                }
        }
        .frame(width: 280, height: 342)
        .clipped()
        .foregroundStyle(ink)
        .environment(\.layoutDirection, .leftToRight)
        .task(id: isActive && !reduceMotion) {
            step = reduceMotion ? 4 : 0
            guard isActive && !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds([1200, 850, 950, 1500, 1250, 1700][step]))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.65, bounce: 0.12)) {
                    step = (step + 1) % 6
                }
            }
        }
    }

    private var phone: some View {
        VStack(spacing: 0) {
            HStack(spacing: 3) {
                Text("9:41").fontWeight(.bold)
                Spacer()
                Capsule().fill(.black).frame(width: 47, height: 13)
                Spacer()
                Image(systemName: "wifi")
                Image(systemName: "battery.100")
            }
            .font(.system(size: 8))
            .padding(.horizontal, 14)
            .padding(.top, 7)
            Spacer().frame(height: placed ? 101 : 16)
            Text("وصل").font(.system(size: 10, weight: .medium)).opacity(placed && !zoom ? 1 : 0)
            icons(["envelope.fill","calendar","camera.fill","cloud.sun.fill"])
                .padding(.top, 9)
            icons(["music.note","heart.fill","clock.fill","map.fill"])
                .padding(.top, 12)
            Spacer()
            HStack(spacing: 4) {
                Circle().frame(width: 4, height: 4)
                Circle().frame(width: 4, height: 4).opacity(0.4)
            }
            .padding(.bottom, 10)
            icons(["phone.fill","safari.fill","message.fill","gearshape.fill"])
                .padding(6)
                .background(.white.opacity(0.32), in: RoundedRectangle(cornerRadius: 15))
            Capsule().frame(width: 52, height: 2).padding(.vertical, 6)
        }
        .foregroundStyle(.white)
        .frame(width: 162, height: 324)
        .background(LinearGradient(colors: [.indigo, .purple.opacity(0.65), ink, .indigo],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 27))
        .overlay(RoundedRectangle(cornerRadius: 27).strokeBorder(.black, lineWidth: 4))
        .shadow(color: ink.opacity(0.18), radius: 6, y: 4)
    }

    private func icons(_ symbols: [String]) -> some View {
        HStack(spacing: 10) {
            ForEach(symbols.indices, id: \.self) { i in
                Image(systemName: symbols[i])
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 25, height: 25)
                    .background([Color.blue, .pink, .green, .orange][i].gradient,
                                in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private var widget: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: "bookmark.fill")
                Text("المحفوظات").bold()
                Spacer()
                Circle().fill(.green).frame(width: 7, height: 7)
            }
            ForEach(["حليب", "أريد قهوة"], id: \.self) { phrase in
                let playing = !reduceMotion && step == 5 && phrase == "أريد قهوة"
                HStack {
                    Image(systemName: "cup.and.saucer.fill")
                    Text(phrase).foregroundStyle(.black)
                    Spacer()
                    Image(systemName: "speaker.wave.2.fill")
                        .symbolEffect(.variableColor, isActive: playing)
                        .scaleEffect(playing ? 1.3 : 1)
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(playing ? sky : sky.opacity(0.32), in: Capsule())
            }
        }
        .font(.system(size: 15))
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: ink.opacity(0.12), radius: 8, y: 4)
    }
}
