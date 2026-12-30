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

    private enum Destination: Identifiable, Hashable {
        case conversation(String)
        case savedPhrases

        var id: Self { self }
    }

    private var canRunCamera: Bool {
        !isCanvasPreview && destination == nil && phraseToSave == nil && scenePhase == .active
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
        ZStack {
            cameraBackground

            VStack(spacing: 0) {
                topControls
                Spacer(minLength: 20)
                statusArea
                    .padding(.bottom, 18)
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
                            notice = "تعذّر إلغاء حفظ العبارة. حاولي مرة أخرى."
                        }
                    },
                    onReset: {
                        viewModel.resetRequest(
                            automaticallyDismissUndo: !UIAccessibility.isVoiceOverRunning && !switchControlEnabled
                        )
                    },
                    onDelete: viewModel.deleteLastCharacter
                )
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .savedFeedback(isShown: $showsSavedBanner)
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
            } else if scenePhase == .background || destination != nil || phraseToSave != nil {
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
            case .savedPhrases:
                SavedPhrasesView(store: phraseStore, onNewRequest: viewModel.beginNewRequest)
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
        .alert("تجربة الواجهة", isPresented: Binding(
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
                destination = .savedPhrases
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
                .opacity(viewModel.cameraStatus == .running ? 1 : 0)
                .accessibilityHidden(true)
            }

            // The overlay is centered above the translation controls.
            VStack(spacing: 14) {
                if isCanvasPreview {
                    Text("جرّبي الكاميرا على iPhone حقيقي")
                } else {
                    switch viewModel.cameraStatus {
                    case .denied:
                        Text("اسمحي بالوصول للكاميرا من الإعدادات لاستخدام لغة الإشارة.")
                        Button("فتح الإعدادات", action: openAppSettings)
                            .buttonStyle(.borderedProminent)
                    case .restricted:
                        Text("الوصول للكاميرا مقيّد على هذا الجهاز.")
                    case .failed(let message):
                        Text(message)
                        Button("حاول مرة أخرى") { viewModel.activateCamera() }
                            .buttonStyle(.borderedProminent)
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
                } else {
                    recognitionHint("ضع يديك بوضوح أمام الكاميرا", icon: "hand.raised")
                }
            }
        }
        // Reserve space so the panel does not jump when Undo appears.
        .frame(minHeight: 48)
    }

    private var recognitionSuggestions: some View {
        let prediction = viewModel.predictedSigns
        return VStack(alignment: .leading, spacing: 4) {
            Button {
                viewModel.applySigns(prediction)
            } label: {
                Label(prediction.joined(separator: " ").replacingOccurrences(of: "_", with: " "),
                      systemImage: "plus.circle")
                    .frame(minHeight: 44)
            }
            .accessibilityHint("إضافة الإشارات المتعرّف عليها إلى الطلب")

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(viewModel.suggestedSigns, id: \.self) { sign in
                        Button {
                            viewModel.applySigns([sign])
                        } label: {
                            Text(sign.replacingOccurrences(of: "_", with: " "))
                                .padding(.horizontal, 10)
                                .frame(minHeight: 44)
                        }
                        .accessibilityHint("إضافة هذه الإشارة إلى الطلب")
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .buttonStyle(.plain)
        .padding(.horizontal, 12)
        .communicationGlass(in: RoundedRectangle(cornerRadius: 16), tint: CommunicationColors.primary)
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
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

#Preview("Interactive text controls") {
    CameraTranslationView(initialText: "أريد قهوة سوداء بدون سكر", phraseStore: PhraseStore(inMemory: true))
        .environment(\.layoutDirection, .rightToLeft)
}
