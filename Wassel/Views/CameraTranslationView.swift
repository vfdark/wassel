import SwiftUI
import UIKit

struct CameraTranslationView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel: CameraTranslationViewModel
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    @State private var notice: String?
    @State private var shouldSpeakOpenedPhrase = false
    @Binding private var widgetURL: URL?
    private let phraseStore: PhraseStore
    @State private var phraseToSave: String?
    @State private var didSavePhrase = false
    @State private var showsSavedBanner = false
    @State private var destination: Destination?
    @State private var showsSavedPhrases = false
    @State private var hasCapture = false

    private enum Destination: Identifiable, Hashable {
        case conversation(String)

        var id: Self { self }
    }

    // The panel appears only after a sign is captured.
    private var showsPanel: Bool {
        #if targetEnvironment(simulator)
        true    // no camera here, so keep typing available for testing
        #else
        !viewModel.recognizedText.isEmpty
        #endif
    }

    @AppStorage("didDismissCameraGuide") private var didDismissCameraGuide = false

    private var canRunCamera: Bool {
        didDismissCameraGuide && !isCanvasPreview && !showsSavedPhrases
            && destination == nil && phraseToSave == nil && scenePhase == .active
    }

    private var isCanvasPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    // Production starts empty. Preview and DEBUG builds can inject sample text.
    init(
        initialText: String = "",
        phraseStore: PhraseStore,
        widgetURL: Binding<URL?> = .constant(nil)
    ) {
        self.phraseStore = phraseStore
        _widgetURL = widgetURL
        _viewModel = StateObject(wrappedValue:
            CameraTranslationViewModel(initialText: initialText)
        )
    }

    var body: some View {
        NavigationStack {
            cameraScreen
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $showsSavedPhrases) {
                    SavedPhrasesView(store: phraseStore, onNewRequest: viewModel.beginNewRequest)
                }
        }
    }

    private var cameraScreen: some View {
        ZStack {
            cameraBackground

            VStack(spacing: 0) {
                topControls
                signingGuide
                statusArea
                    .padding(.bottom, 18)
                if showsPanel {
                    TranslationPanel(
                        text: requestText,
                        isSaved: phraseStore.contains(viewModel.recognizedText),
                        onConfirm: {
                            guard viewModel.canConfirm else { return }
                            destination = .conversation(viewModel.recognizedText)
                        },
                        onSave: {
                            guard viewModel.canConfirm else { return }
                            do {
                                if try phraseStore.remove(viewModel.recognizedText) {
                                    showsSavedBanner = false
                                } else {
                                    phraseToSave = viewModel.recognizedText
                                }
                            } catch {
                                notice = "تعذّر إلغاء حفظ العبارة. يُرجى المحاولة مرة أخرى."
                            }
                        },
                        onReset: {
                            viewModel.resetRequest(
                                automaticallyDismissUndo: !UIAccessibility.isVoiceOverRunning && !switchControlEnabled
                            )
                        },
                        onDelete: viewModel.deleteLastCharacter
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .animation(.easeInOut(duration: 0.3), value: showsPanel)
        .animation(.easeInOut(duration: 0.2), value: viewModel.handsInView)
        .onChange(of: viewModel.predictedSigns) { _, signs in
            if !signs.isEmpty { hasCapture = true }
        }
        .onChange(of: viewModel.recognizedText) { _, text in
            // Reset, delete all, or a new request: wait for a new sign.
            if text.isEmpty { hasCapture = false }
        }
        .savedFeedback(isShown: $showsSavedBanner)
        .allowsHitTesting(didDismissCameraGuide)
        .accessibilityHidden(!didDismissCameraGuide)
        .overlay {
            if !didDismissCameraGuide && destination == nil && widgetURL == nil {
                FirstUsePopup(dismissed: $didDismissCameraGuide) {
                    VStack(spacing: 10) {
                        ZStack {
                            GuideHighlight()
                            SignFrame().stroke(style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .frame(width: 132, height: 94)
                            Image(systemName: "hand.raised")
                                .font(.system(size: 58, weight: .medium))
                        }
                        .frame(width: 210, height: 108)
                        .accessibilityHidden(true)
                        Text("خلّ يدك داخل الإطار").font(.title3.bold())
                        Text("ثبّت الجوال أمامك وابدأ بالإشارة. لما يصير الإطار أخضر، تكون يدك واضحة للكاميرا.")
                            .font(.body).foregroundStyle(Color.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Theme.accent)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 16)
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            if let widgetURL {
                openWidgetPhrase(from: widgetURL)
            }
            if canRunCamera { viewModel.activateCamera() }
        }
        .onChange(of: widgetURL) { _, url in
            guard let url else { return }
            openWidgetPhrase(from: url)
        }
        .onDisappear { viewModel.deactivateCamera() }
        .onChange(of: canRunCamera) { _, canRun in
            // Permission alerts temporarily make the scene inactive.
            if canRun {
                viewModel.activateCamera()
            } else if scenePhase == .background || showsSavedPhrases || destination != nil || phraseToSave != nil {
                viewModel.deactivateCamera()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { viewModel.deactivateCamera() }
        }
        .onChange(of: viewModel.cameraActionError) { _, error in
            if let error { notice = error }
        }
        .fullScreenCover(item: $destination, onDismiss: {
            shouldSpeakOpenedPhrase = false
        }) { destination in
            switch destination {
            case .conversation(let request):
                ConversationView(
                    request: request,
                    phraseStore: phraseStore,
                    speakRequestOnAppear: shouldSpeakOpenedPhrase,
                    onNewRequest: {
                    viewModel.beginNewRequest()
                })
            }
        }
        .sheet(isPresented: Binding(
            get: { phraseToSave != nil },
            set: { if !$0 { phraseToSave = nil } }
        ), onDismiss: {
            if didSavePhrase {
                didSavePhrase = false
                showsSavedBanner = true
            }
        }) {
            if let phraseToSave {
                SavePhraseSheet(text: phraseToSave, store: phraseStore) { didSavePhrase = true }
            }
        }
        .alert("تنبيه", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )) {
            Button("حسنًا", role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
    }

    private func openWidgetPhrase(from url: URL) {
        guard let phraseID = UUID(uuidString: url.lastPathComponent),
              let phrase = phraseStore.phrases.first(where: { $0.id == phraseID }) else {
            widgetURL = nil
            return
        }

        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        shouldSpeakOpenedPhrase = components?.queryItems?.contains {
            $0.name == "speak" && $0.value == "1"
        } == true
        destination = .conversation(phrase.text)
        widgetURL = nil
    }

    private var requestText: Binding<String> {
        #if DEBUG
        Binding(get: { viewModel.recognizedText }, set: viewModel.editTestRequest)
        #else
        .constant(viewModel.recognizedText)
        #endif
    }

    // Shows where to sign: white while waiting, green once hands are visible.
    private var signingGuide: some View {
        let isVisible = viewModel.cameraStatus == .running
            && !viewModel.isSwitchingCamera
            && viewModel.recognitionIsReady
            && viewModel.predictedSigns.isEmpty

        return Color.clear
            .frame(maxWidth: .infinity, minHeight: 20, maxHeight: .infinity)
            .overlay {
                SignFrame()
                    .stroke(
                        viewModel.handsInView ? Color.green : Color.white,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 3)
                    .padding(.vertical, 16)
                    .opacity(isVisible ? 1 : 0)
            }
            .layoutPriority(-1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var topControls: some View {
        HStack {
            roundButton("camera.rotate", label: "تبديل الكاميرا") {
                Task { await viewModel.flipCamera() }
            }
            .accessibilityAction(named: Text("تكبير الصورة")) { viewModel.zoomCamera(by: 1.25) }
            .accessibilityAction(named: Text("تصغير الصورة")) { viewModel.zoomCamera(by: 0.8) }
            .disabled(viewModel.cameraStatus != .running || viewModel.isSwitchingCamera)
            Spacer()
            roundButton("bookmark", label: "فتح المحفوظات") {
                showsSavedPhrases = true
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: - Preview and Permission States

    private var cameraBackground: some View {
        ZStack {
            CommunicationColors.background
            if !isCanvasPreview {
                CameraPreview(
                    session: viewModel.cameraService.session,
                    isFrontCamera: viewModel.isFrontCamera,
                    onZoom: viewModel.zoomCamera
                )
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    Task { await viewModel.flipCamera() }
                }
                .accessibilityHidden(true)
                // Keep the preview always on screen. Hiding it with .opacity left the
                // UIKit host at alpha 0 on device, so the camera stayed black.

                // Cover the preview only while the camera isn't running yet.
                if viewModel.cameraStatus != .running {
                    CommunicationColors.background
                        .transition(.opacity)
                }
            }

            // The overlay is centered above the translation controls.
            VStack(spacing: 14) {
                if isCanvasPreview {
                    Text("يُرجى تجربة الكاميرا على iPhone حقيقي")
                } else {
                    switch viewModel.cameraStatus {
                    case .denied:
                        Text("يُرجى السماح بالوصول للكاميرا من الإعدادات لاستخدام لغة الإشارة.")
                        Button("فتح الإعدادات", action: openAppSettings)
                            .buttonStyle(.borderedProminent)
                            .foregroundStyle(.white)
                    case .restricted:
                        Text("الوصول للكاميرا مقيّد على هذا الجهاز.")
                    case .failed(let message):
                        Text(message)
                        Button("إعادة المحاولة") { viewModel.activateCamera() }
                            .buttonStyle(.borderedProminent)
                            .foregroundStyle(.white)
                    case .requestingPermission:
                        Text("نحتاج إذنك لاستخدام الكاميرا")
                    case .idle, .starting:
                        ProgressView("جارٍ تشغيل الكاميرا")
                    case .running:
                        EmptyView()
                    }
                }
            }
            .font(.body)
            .multilineTextAlignment(.center)
            .foregroundStyle(CommunicationColors.primary)
            .tint(CommunicationColors.primary)
            .padding(.horizontal, 42)
            .padding(.bottom, 120)
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.cameraStatus)
        .ignoresSafeArea()
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private var statusArea: some View {
        ZStack {
            if viewModel.canUndoReset {
                ResetUndoBanner(onUndo: viewModel.undoReset)
            } else if viewModel.cameraStatus == .running && !viewModel.isSwitchingCamera {
                if viewModel.recognitionFailed {
                    recognitionHint("تعذّر تشغيل موديل الإشارة", icon: "exclamationmark.triangle")
                } else if !viewModel.recognitionIsReady {
                    recognitionHint("جارٍ تجهيز التعرّف على الإشارة", icon: "hand.raised")
                } else if !viewModel.predictedSigns.isEmpty {
                    recognitionSuggestions
                } else if viewModel.handsInView {
                    // Hands are visible: the model is collecting frames for a sign.
                    capturingHint
                } else {
                    recognitionHint(
                        hasCapture || !viewModel.recognizedText.isEmpty
                            ? "يُرجى إظهار اليدين بوضوح أمام الكاميرا"
                            : "يُرجى أداء الإشارة داخل الإطار",
                        icon: "hand.raised"
                    )
                }
            }
        }
        // Reserve space so the panel does not jump when Undo appears.
        .frame(minHeight: 48)
    }

    private func arabic(_ signs: [String]) -> String {
        TranslationManager.shared?.display(signs) ?? signs.joined(separator: " ")
    }

    private var recognitionSuggestions: some View {
        let prediction = viewModel.predictedSigns

        return VStack(alignment: .leading, spacing: 8) {

            HStack(spacing: 8) {
                Button {
                    viewModel.applySigns(prediction)
                } label: {
                    Label(
                        arabic(prediction),
                        systemImage: "plus.circle"
                    )
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity,
                           minHeight: 44,
                           alignment: .leading)
                }
                .accessibilityHint("إضافة الإشارات المتعرّف عليها إلى الطلب")
                Spacer(minLength: 8)
                Button {
                    viewModel.dismissSuggestions()
                    if viewModel.recognizedText.isEmpty { hasCapture = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("إخفاء الاقتراحات")
            }

            if !viewModel.suggestedSigns.isEmpty {

                Divider()
                    .overlay(Color.white.opacity(0.3))

                Text("الكلمات المقترحة")
                    .font(.footnote.weight(.medium))

                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.suggestedSigns, id: \.self) { sign in

                            Button {
                                viewModel.applySigns([sign])
                            } label: {
                                Text(arabic([sign]))
                                    .font(.body.weight(.medium))
                                    .padding(.horizontal, 14)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .background(
                                        Color.white.opacity(0.16),
                                        in: RoundedRectangle(cornerRadius: 12)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(
                                                Color.white.opacity(0.35),
                                                lineWidth: 1
                                            )
                                    }
                            }
                            .accessibilityHint("إضافة هذه الإشارة إلى الطلب")
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .foregroundStyle(.white)
        .buttonStyle(.plain)
        .padding(12)
        .communicationGlass(
            in: RoundedRectangle(cornerRadius: 16),
            tint: CommunicationColors.primary
        )
    }

    private var capturingHint: some View {
        Label {
            Text("جارٍ التقاط الإشارة…")
        } icon: {
            Image(systemName: "hand.wave.fill")
                .symbolEffect(.wiggle, options: .repeat(.continuous))
        }
        .font(.caption)
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(CommunicationColors.primary, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 2)
        .accessibilityLabel("جارٍ التقاط الإشارة")
    }

    private func recognitionHint(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(CommunicationColors.primary, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 2)
    }

    private func roundButton(
        _ symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .communicationGlass(
                    in: Circle(),
                    tint: CommunicationColors.primary,
                    interactive: true
                )
                .shadow(color: .black.opacity(0.16), radius: 4, x: 0, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// Four rounded corners, like a camera viewfinder.
private struct SignFrame: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(28, rect.width / 4, rect.height / 4)
        let arm = min(24, rect.width / 4, rect.height / 4)
        let corners: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: rect.minX, y: rect.minY), 1, 1),
            (CGPoint(x: rect.maxX, y: rect.minY), -1, 1),
            (CGPoint(x: rect.minX, y: rect.maxY), 1, -1),
            (CGPoint(x: rect.maxX, y: rect.maxY), -1, -1)
        ]
        var path = Path()
        for (corner, dx, dy) in corners {
            path.move(to: CGPoint(x: corner.x, y: corner.y + dy * (r + arm)))
            path.addLine(to: CGPoint(x: corner.x, y: corner.y + dy * r))
            path.addQuadCurve(to: CGPoint(x: corner.x + dx * r, y: corner.y), control: corner)
            path.addLine(to: CGPoint(x: corner.x + dx * (r + arm), y: corner.y))
        }
        return path
    }
}

#Preview("Interactive text controls") {
    CameraTranslationView(initialText: "أريد قهوة سوداء بدون سكر", phraseStore: PhraseStore(inMemory: true))
        .environment(\.layoutDirection, .rightToLeft)
}
