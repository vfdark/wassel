import SwiftUI
import UIKit

struct CameraTranslationView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel: CameraTranslationViewModel
    @State private var notice: String?
    @State private var confirmedRequest: String?

    private var isCanvasPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    // Production starts empty. Preview and DEBUG builds can inject sample text.
    init(initialText: String = "") {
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
                    onCopy: {
                        UIPasteboard.general.string = viewModel.recognizedText
                    },
                    onConfirm: {
                        guard viewModel.canConfirm else { return }
                        confirmedRequest = viewModel.recognizedText
                    },
                    onSave: { notice = "سنربط اختيار التصنيف والحفظ في الخطوة القادمة." },
                    onReset: {
                        viewModel.resetRequest(
                            automaticallyDismissUndo: !UIAccessibility.isVoiceOverRunning
                        )
                    },
                    onDelete: viewModel.deleteLastCharacter
                )
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .onAppear {
            if !isCanvasPreview, confirmedRequest == nil {
                viewModel.activateCamera()
            }
        }
        .onDisappear {
            viewModel.deactivateCamera()
        }
        .onChange(of: scenePhase) { _, phase in
            guard !isCanvasPreview else { return }
            if phase == .active, confirmedRequest == nil {
                viewModel.activateCamera()
            } else if phase == .background {
                viewModel.deactivateCamera()
            }
            // Do not cancel the permission request when its system alert
            // temporarily makes the app inactive.
        }
        .onChange(of: viewModel.cameraActionError) { _, error in
            if let error { notice = error }
        }
        .onChange(of: confirmedRequest) { _, request in
            guard !isCanvasPreview else { return }
            if request != nil {
                viewModel.deactivateCamera()
            } else if scenePhase == .active {
                viewModel.activateCamera()
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { confirmedRequest != nil },
            set: { if !$0 { confirmedRequest = nil } }
        )) {
            if let request = confirmedRequest {
                ConversationView(request: request, onNewRequest: {
                    viewModel.beginNewRequest()
                })
            }
        }
        // Temporary notices make unconnected navigation explicit, not silent.
        .alert("تجربة الواجهة", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )) {
            Button("حسنًا", role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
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
            .disabled(viewModel.cameraStatus != .running || viewModel.isSwitchingCamera)
            Spacer()
            roundButton("bookmark", label: "فتح المحفوظات") {
                notice = "سنربط هذا الزر بصفحة المحفوظات لاحقًا."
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
            } else {
                Label("ضع يديك بوضوح أمام الكاميرا", systemImage: "hand.raised")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(CommunicationColors.primary, in: Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 2)
            }
        }
        // Reserve space so the panel does not jump when Undo appears.
        .frame(minHeight: 48)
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
    CameraTranslationView(initialText: "أريد قهوة سوداء بدون سكر")
        .environment(\.layoutDirection, .rightToLeft)
}
