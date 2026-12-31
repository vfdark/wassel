import SwiftUI

enum OnboardingWalkthrough: Int, CaseIterable {
    case camera, conversation, savedPhrases

    var title: String {
        switch self {
        case .camera: "من الإشارة إلى النص"
        case .conversation: "تبادل الحديث"
        case .savedPhrases: "احفظ عبارتك وارجع لها"
        }
    }

    var description: String {
        switch self {
        case .camera:
            "وصل يساعد الأشخاص الصم على التواصل مع من لا يعرف لغة الإشارة. أدِّ إحدى الإشارات المدعومة أمام الكاميرا، ثم اختر الكلمات التي تكوّن طلبك."
        case .conversation:
            "اعرض الطلب أو شغّل نطقه. يقدر الشخص الآخر يكتب الرد أو يمليه صوتيًا، ثم يرسله ليظهر لك كنص."
        case .savedPhrases:
            "احفظ العبارات المتكررة تحت تصنيف، ثم افتحها من المحفوظات لبدء محادثة جديدة."
        }
    }

    var frames: [WalkthroughFrame] {
        switch self {
        case .camera:
            [
                .init("WalkthroughCameraWaiting", crop: 0.50...0.96,
                      caption: "أدِّ إشارة أمام الكاميرا. اضغط على الشريط لمشاهدة ظهور الاقتراحات.",
                      action: .init("متابعة إلى الكلمات المقترحة", x: 0.50, y: 0.899, width: 0.64, height: 0.037)),
                .init("WalkthroughCameraSuggestions", crop: 0.555...0.957,
                      caption: "تظهر الكلمات المقترحة فوق الطلب. اضغط على كلمة لإضافتها.",
                      action: .init("اختيار كلمة من الاقتراحات", x: 0.842, y: 0.704, width: 0.17, height: 0.052)),
                .init("WalkthroughCameraSuggestions", crop: 0.752...0.957,
                      caption: "بعد تكوين الطلب، اضغط علامة الصح لفتح المحادثة.",
                      action: .init("تأكيد الطلب", x: 0.285, y: 0.905, width: 0.42, height: 0.06)),
                .init("WalkthroughConversation", crop: 0.073...0.462,
                      caption: "يظهر طلبك في بطاقة المحادثة.")
            ]
        case .conversation:
            [
                .init("WalkthroughHandover", crop: 0.354...0.681,
                      caption: "أعطِ الجوال للشخص الآخر واضغط «فهمت!».",
                      action: .init("فهمت", x: 0.50, y: 0.624, width: 0.40, height: 0.054)),
                .init("WalkthroughConversation", crop: 0.071...0.485,
                      caption: "اضغط رمز السماعة عشان يسمع الطرف الآخر الطلب.",
                      action: .init("محاكاة ضغط رمز السماعة", x: 0.244, y: 0.202, width: 0.09, height: 0.043)),
                .init("WalkthroughConversation", crop: 0.464...0.734,
                      caption: "اضغط خانة الرد للكتابة، أو رمز الميكروفون للإملاء.",
                      action: .init("فتح خانة الرد", x: 0.65, y: 0.572, width: 0.59, height: 0.096),
                      alternateAction: .init("محاكاة إملاء الرد", x: 0.13, y: 0.696, width: 0.09, height: 0.041)),
                .init("WalkthroughReplyKeyboard", crop: 0.608...0.99,
                      caption: "اكتب الرد في لوحة المفاتيح.",
                      action: .init("محاكاة كتابة الرد", x: 0.50, y: 0.824, width: 0.85, height: 0.18)),
                .init("WalkthroughReplyDraft", crop: 0.462...0.741,
                      caption: "بعد كتابة الرد أو إملائه، اضغط سهم الإرسال.",
                      action: .init("إرسال الرد", x: 0.87, y: 0.696, width: 0.095, height: 0.044)),
                .init("WalkthroughReplySent", crop: 0.444...0.963,
                      caption: "يظهر الرد كنص. وللرجوع للكاميرا اضغط «طلب آخر».")
            ]
        case .savedPhrases:
            [
                .init("WalkthroughConversation", crop: 0.072...0.462,
                      caption: "من بطاقة الطلب، اضغط علامة الحفظ.",
                      action: .init("فتح حفظ العبارة", x: 0.135, y: 0.202, width: 0.091, height: 0.042)),
                .init("WalkthroughSaveSheet", crop: 0.269...0.873,
                      caption: "اختر تصنيفًا للعبارة. هنا اخترنا «معارف».",
                      action: .init("اختيار تصنيف معارف", x: 0.50, y: 0.718, width: 0.28, height: 0.125)),
                .init("WalkthroughSaveCategory", crop: 0.269...0.873,
                      caption: "بعد اختيار التصنيف، اضغط «حفظ».",
                      action: .init("حفظ العبارة", x: 0.50, y: 0.833, width: 0.89, height: 0.063)),
                .init("WalkthroughSavedConfirmation", crop: 0.06...0.454,
                      caption: "تظهر رسالة «تم حفظ العبارة». ارجع لشاشة الكاميرا.",
                      action: .init("الرجوع لشاشة الكاميرا", x: 0.898, y: 0.108, width: 0.12, height: 0.05)),
                .init("WalkthroughCameraWaiting", crop: 0.072...0.409,
                      caption: "علامة الحفظ أعلى يمين الكاميرا تفتح «المحفوظات».",
                      action: .init("فتح المحفوظات", x: 0.90, y: 0.105, width: 0.12, height: 0.05)),
                .init("WalkthroughSavedPhrases", crop: 0.068...0.554,
                      caption: "ابحث عن العبارة أو اختر تصنيفها، ثم اضغط على بطاقتها.",
                      action: .init("فتح عبارة السلام عليكم", x: 0.735, y: 0.443, width: 0.42, height: 0.188)),
                .init("WalkthroughConversation", crop: 0.073...0.462,
                      caption: "ترجع العبارة المحفوظة إلى شاشة المحادثة مباشرة.")
            ]
        }
    }
}

struct WalkthroughFrame {
    struct Action {
        let label: String
        let rect: CGRect

        init(_ label: String, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
            self.label = label
            rect = CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height)
        }
    }

    let image: String
    let crop: ClosedRange<CGFloat>
    let caption: String
    let action: Action?
    let alternateAction: Action?

    init(_ image: String, crop: ClosedRange<CGFloat>, caption: String, action: Action? = nil,
         alternateAction: Action? = nil) {
        self.image = image
        self.crop = crop
        self.caption = caption
        self.action = action
        self.alternateAction = alternateAction
    }
}

struct OnboardingWalkthroughPage: View {
    let demo: OnboardingWalkthrough
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var step = 0
    @State private var playback = Playback.automatic

    private enum Playback { case automatic, playing, paused }
    private var isLastStep: Bool { step == demo.frames.count - 1 }
    private var isPlaying: Bool {
        isActive && !isLastStep
            && (playback == .playing || (playback == .automatic && !reduceMotion && !voiceOverEnabled))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                let frame = demo.frames[step]
                VStack(spacing: 8) {
                    WalkthroughScreenshot(frame: frame, advance: advance)
                        .id(step)
                        .transition(reduceMotion ? .identity : .opacity)

                    HStack(alignment: .top, spacing: 10) {
                        Text(frame.caption)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 5)

                        Button(action: togglePlayback) {
                            Image(systemName: isPlaying ? "pause.fill" : isLastStep ? "arrow.counterclockwise" : "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(width: 44, height: 44)
                                .communicationGlass(in: Circle(), interactive: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isPlaying ? "إيقاف العرض مؤقتًا" : isLastStep ? "إعادة العرض" : "تشغيل العرض")
                    }
                    .frame(minHeight: 63, alignment: .top)
                }
                .padding(.vertical, 10)

                Text(demo.title)
                    .font(.largeTitle.weight(.medium))
                    .accessibilityAddTraits(.isHeader)

                Text(demo.description)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 410)
            .padding(.horizontal, 32)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
        }
        .task(id: isPlaying) {
            guard isPlaying else { return }
            while !isLastStep {
                do {
                    try await Task.sleep(for: .seconds(3))
                    try Task.checkCancellation()
                } catch {
                    return
                }
                show(step + 1)
            }
            playback = .paused
        }
    }

    private func togglePlayback() {
        if isPlaying {
            playback = .paused
        } else {
            if isLastStep { show(0) }
            playback = .playing
        }
    }

    private func advance(by count: Int = 1) {
        guard !isLastStep else { return }
        playback = .paused
        show(min(step + count, demo.frames.count - 1))
    }

    private func show(_ index: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            step = index
        }
    }
}

private struct WalkthroughScreenshot: View {
    let frame: WalkthroughFrame
    let advance: (Int) -> Void

    private let imageAspect = 1206.0 / 2622.0

    var body: some View {
        GeometryReader { geometry in
            let cropHeight = frame.crop.upperBound - frame.crop.lowerBound
            let imageWidth = min(geometry.size.width, geometry.size.height * imageAspect / cropHeight)
            let imageHeight = imageWidth / imageAspect
            let viewportHeight = imageHeight * cropHeight
            let radius = RoundedRectangle(cornerRadius: 20)

            ZStack(alignment: .topLeading) {
                Image(frame.image)
                    .resizable()
                    .frame(width: imageWidth, height: imageHeight)
                    .offset(y: -imageHeight * frame.crop.lowerBound)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                if let action = frame.action {
                    hotspot(action, width: imageWidth, height: imageHeight) { advance(1) }
                }
                if let alternateAction = frame.alternateAction {
                    hotspot(alternateAction, width: imageWidth, height: imageHeight) { advance(2) }
                }
            }
            .frame(width: imageWidth, height: viewportHeight, alignment: .topLeading)
            .clipShape(radius)
            .overlay { radius.strokeBorder(.primary.opacity(0.13)).allowsHitTesting(false) }
            .shadow(color: .black.opacity(0.11), radius: 8, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Screenshots and their button coordinates are measured from the physical left.
            .environment(\.layoutDirection, .leftToRight)
        }
        .frame(height: 310)
    }

    private func hotspot(_ action: WalkthroughFrame.Action, width: CGFloat, height: CGFloat,
                         perform: @escaping () -> Void) -> some View {
        let rect = action.rect
        let outline = RoundedRectangle(cornerRadius: 11)
        return Button(action: perform) {
            outline
                .strokeBorder(.white.opacity(0.95), lineWidth: 2)
                .padding(1)
                .overlay { outline.strokeBorder(Theme.maroon, lineWidth: 2) }
                .frame(width: rect.width * width, height: rect.height * height)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: rect.midX * width, y: (rect.midY - frame.crop.lowerBound) * height)
        .accessibilityLabel(action.label)
    }
}
