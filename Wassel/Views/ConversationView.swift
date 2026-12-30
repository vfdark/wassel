import SwiftUI
import AVFoundation

struct ConversationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel: ConversationViewModel
    @FocusState private var replyIsFocused: Bool

    private let onNewRequest: () -> Void
    private let phraseStore: PhraseStore
    private let speakRequestOnAppear: Bool
    @State private var showsSaveSheet = false
    @State private var didSavePhrase = false
    @State private var showsSavedBanner = false
    @State private var didSpeakRequestOnAppear = false
    @State private var sentCount = 0
    @State private var showsHandoverPopup = true

    init(
        request: String,
        initialReply: String? = nil,
        phraseStore: PhraseStore,
        speakRequestOnAppear: Bool = false,
        onNewRequest: @escaping () -> Void = {}
    ) {
        _viewModel = StateObject(wrappedValue: ConversationViewModel(
            request: request, initialReply: initialReply
        ))
        self.phraseStore = phraseStore
        self.speakRequestOnAppear = speakRequestOnAppear
        self.onNewRequest = onNewRequest
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .onTapGesture { replyIsFocused = false }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        RequestCard(
                            text: viewModel.request,
                            isSpeaking: viewModel.isSpeaking,
                            isSaved: phraseStore.contains(viewModel.request),
                            onSave: {
                                replyIsFocused = false
                                viewModel.stopSpeech()
                                do {
                                    if try phraseStore.remove(viewModel.request) {
                                        showsSavedBanner = false
                                    } else {
                                        showsSaveSheet = true
                                    }
                                } catch {
                                    viewModel.notice = "تعذّر إلغاء حفظ العبارة. يُرجى المحاولة مرة أخرى."
                                }
                            },
                            onSpeak: viewModel.toggleRequestSpeech
                        )
                        .simultaneousGesture(TapGesture().onEnded { replyIsFocused = false })

                        VStack(alignment: .leading, spacing: 12) {
                            Label {
                                Text("رد الشخص الآخر")
                                    .foregroundStyle(Color(.label))
                            } icon: {
                                Image(systemName: "person")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundStyle(Color("Burgundy"))
                            }
                            .font(.title3.weight(.medium))
                            .frame(maxWidth: .infinity, alignment: .leading)

                            if viewModel.showsReplyEditor {
                                replyEditor
                            } else {
                                receivedReply
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 16)
                }
                .scrollDismissesKeyboard(.interactively)
                // Tapping anywhere outside the reply hides the keyboard.
                .contentShape(Rectangle())
                .onTapGesture { replyIsFocused = false }
                .onChange(of: replyIsFocused) { _, focused in
                    guard focused else { return }
                    // Keep the send button above the keyboard.
                    Task {
                        try? await Task.sleep(for: .seconds(0.35))
                        withAnimation { proxy.scrollTo("replyControls", anchor: .bottom) }
                    }
                }
                .onChange(of: viewModel.replyDraft) { _, _ in
                    // Dictation has no keyboard caret to keep the latest line visible.
                    if viewModel.isDictating { proxy.scrollTo("replyControls", anchor: .bottom) }
                }
            }
        }
        .background(CommunicationColors.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !replyIsFocused { newRequestButton }
        }
        .savedFeedback(isShown: $showsSavedBanner)
        .sensoryFeedback(.impact, trigger: sentCount)
        .allowsHitTesting(!showsHandoverPopup)
        .accessibilityHidden(showsHandoverPopup)
        .overlay {
            if showsHandoverPopup {
                handoverPopup
                    .transition(.opacity)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            guard speakRequestOnAppear, !didSpeakRequestOnAppear else { return }
            didSpeakRequestOnAppear = true
            viewModel.toggleRequestSpeech()
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { _ in
            viewModel.cancelDictation()
        }
        .onDisappear { viewModel.stopSpeech() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { viewModel.stopSpeech() }
        }
        .sheet(isPresented: $showsSaveSheet, onDismiss: {
            if didSavePhrase {
                didSavePhrase = false
                showsSavedBanner = true
            }
        }) {
            SavePhraseSheet(text: viewModel.request, store: phraseStore) { didSavePhrase = true }
        }
        .alert("تنبيه", isPresented: Binding(
            get: { viewModel.notice != nil },
            set: { if !$0 { viewModel.notice = nil } }
        )) {
            Button("حسنًا", role: .cancel) { viewModel.notice = nil }
        } message: {
            Text(viewModel.notice ?? "")
        }
    }

    
    private var handoverPopup: some View {
        ZStack {

            // Dimmed background
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            // Popup content
            VStack(spacing: 8) {

                // Illustration
                Image("HandoverIllustration")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 260, height: 180)
                    .accessibilityHidden(true)

                // Confirmation button
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showsHandoverPopup = false
                    }
                } label: {
                    Text("فهمت!")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 160, height: 44)
                        .background(
                            Color("Burgundy"),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                }
                .buttonStyle(.plain)

            }
            .padding(20)
            .frame(maxWidth: 320)
            .background(
                CommunicationColors.background,
                in: RoundedRectangle(cornerRadius: 22)
            )
            .overlay(alignment: .topLeading) {

                // Close button
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showsHandoverPopup = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color("Burgundy"))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("إغلاق")
            }
            .padding(.horizontal, 20)
            .accessibilityAddTraits(.isModal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var header: some View {
        ZStack {
            Text("المحادثة")
                .accessibilityAddTraits(.isHeader)
                .font(.title2.bold())
                .foregroundStyle(Color(.label))

            HStack {
                Spacer()
                Button {
                    viewModel.stopSpeech()
                    dismiss()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .communicationGlass(
                            in: Circle(),
                            tint: CommunicationColors.primary,
                            interactive: true
                        )
                        .shadow(color: .black.opacity(0.14), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("الرجوع للكاميرا")
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .frame(minHeight: 48)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var replyEditor: some View {
        VStack(spacing: 0) {
            // Grow with the draft. Only the conversation itself should scroll.
            TextField("كتابة الرد هنا...", text: $viewModel.replyDraft, axis: .vertical)
                .font(.body)
                .foregroundStyle(Color(.label))
                .tint(CommunicationColors.primary)
                .fixedSize(horizontal: false, vertical: true)
                .focused($replyIsFocused)
                .disabled(viewModel.isDictating)
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
                .contentShape(Rectangle())
                .onTapGesture { if !viewModel.isDictating { replyIsFocused = true } }
                .accessibilityLabel("رد الشخص الآخر")

            HStack {
                Button {
                    viewModel.sendReply()
                    sentCount += 1
                    replyIsFocused = false
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(CommunicationColors.primary, in: Circle())
                        .opacity(viewModel.canSendReply ? 1 : 0.4)
                        .frame(width: 44, height: 44)
                }
                .disabled(!viewModel.canSendReply)
                .accessibilityLabel("إرسال الرد")

                Spacer()

                if viewModel.isDictating {
                    Text(viewModel.isFinishing ? "جارٍ إنهاء الإملاء…" : "جارٍ الإملاء…")
                        .font(.caption)
                        .foregroundStyle(CommunicationColors.primary)
                }
                Button {
                    replyIsFocused = false
                    viewModel.toggleDictation()
                } label: {
                    Image(systemName: viewModel.isDictating ? "stop.circle.fill" : "mic")
                        .foregroundStyle(viewModel.isDictating ? Color.red : Theme.accent)
                        .conversationControlGlass()
                }
                .disabled(viewModel.isFinishing)
                .accessibilityLabel(viewModel.isDictating ? "إيقاف الإملاء" : "إملاء الرد صوتيًا")
            }
            .buttonStyle(.plain)
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
            .id("replyControls")
        }
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(CommunicationColors.primary, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.10), radius: 4, x: 0, y: 2)
    }

    private var receivedReply: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    viewModel.editReply()
                    replyIsFocused = true
                } label: {
                    EditIcon(compact: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("تعديل الرد")
                Spacer()
            }
            .environment(\.layoutDirection, .leftToRight)

            SelectableText(text: viewModel.submittedReply ?? "", style: .title2,
                           weight: .semibold, alignment: .center)
                .frame(maxWidth: .infinity, minHeight: 100)
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
        }
        .padding(4)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.10), radius: 4, x: 0, y: 2)
    }

    private var newRequestButton: some View {
        Button {
            replyIsFocused = false
            viewModel.stopSpeech()
            onNewRequest()
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "video")
                Text("طلب آخر")
            }
            .font(.title3.weight(.medium))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .communicationGlass(
                in: RoundedRectangle(cornerRadius: 18),
                tint: CommunicationColors.primary,
                interactive: true
            )
            .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(CommunicationColors.background)
    }
}

#Preview("Compose a reply") {
    ConversationView(request: "أريد قهوة سوداء بدون سكر", phraseStore: PhraseStore(inMemory: true))
}

#Preview("Received reply") {
    ConversationView(
        request: "أريد قهوة سوداء بدون سكر",
        initialReply: "أكيد، تفضّل.",
        phraseStore: PhraseStore(inMemory: true)
    )
}
