import SwiftUI
import AVFoundation
import PhotosUI
import CoreImage

struct QRScannerView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var scannedCode: String? = nil
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var errorMessage: String? = nil
    @State private var cameraAuthStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    let onCodeScanned: (String) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack {
                    if !UIImagePickerController.isSourceTypeAvailable(.camera) {
                        VStack(spacing: 14) {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.system(size: 56))
                                .foregroundStyle(AppColors.brandPrimary)
                            Text(L10n.QR.scannerSubtitle(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(AppColors.bgApp)
                    } else if cameraAuthStatus == .denied || cameraAuthStatus == .restricted {
                        VStack(spacing: 14) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(AppColors.textMuted)
                            Text(L10n.QR.scannerSubtitle(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            Button {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    openURL(url)
                                }
                            } label: {
                                Text("Open Settings")
                                    .font(AppTypography.buttonSecondary)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                                    .background(Capsule().fill(AppColors.brandPrimary))
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(AppColors.bgApp)
                    } else if cameraAuthStatus == .authorized {
                        QRCameraPreview { code in
                            handleCode(code)
                        }
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(AppColors.bgApp)
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.error)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(L10n.QR.selectFromGallery(languageManager), systemImage: "photo.on.rectangle")
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.brandPrimary))
                }
                .padding(16)
                .background(AppColors.bgApp)
                .onChange(of: selectedPhotoItem) { _, newItem in
                    Task { await decodeQRFromGallery(newItem) }
                }
            }
            .navigationTitle(L10n.QR.scannerTitle(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if cameraAuthStatus == .notDetermined {
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    cameraAuthStatus = granted ? .authorized : .denied
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.Common.cancel(languageManager)) { dismiss() }
                }
            }
        }
    }

    @MainActor
    private func handleCode(_ code: String) {
        guard scannedCode == nil else { return }
        scannedCode = code
        onCodeScanned(code)
        dismiss()
    }

    private func decodeQRFromGallery(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        errorMessage = nil

        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data),
              let ciImage = CIImage(image: uiImage) else {
            errorMessage = L10n.Common.genericError(languageManager)
            return
        }

        let context = CIContext()
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: context,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        let features = detector?.features(in: ciImage) ?? []
        if let qr = features.first as? CIQRCodeFeature,
           let msg = qr.messageString,
           !msg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            await handleCode(msg)
        } else {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }
}

private struct QRCameraPreview: UIViewControllerRepresentable {
    let onScanned: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.onScanned = onScanned
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}

    final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var onScanned: ((String) -> Void)?
        private let session = AVCaptureSession()
        private var previewLayer: AVCaptureVideoPreviewLayer?
        private var isConfigured = false

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            checkPermissionAndStart()
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.bounds
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if session.isRunning {
                session.stopRunning()
            }
        }

        private func checkPermissionAndStart() {
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized:
                configureSessionIfNeeded()
            case .notDetermined:
                AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                    if granted {
                        DispatchQueue.main.async {
                            self?.configureSessionIfNeeded()
                        }
                    }
                }
            default:
                break
            }
        }

        private func configureSessionIfNeeded() {
            guard !isConfigured else {
                DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                    self?.session.startRunning()
                }
                return
            }
            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                return
            }
            session.addInput(input)

            let output = AVCaptureMetadataOutput()
            if session.canAddOutput(output) {
                session.addOutput(output)
                output.setMetadataObjectsDelegate(self, queue: .main)
                output.metadataObjectTypes = [.qr]
            }

            let preview = AVCaptureVideoPreviewLayer(session: session)
            preview.videoGravity = .resizeAspectFill
            preview.frame = view.bounds
            view.layer.addSublayer(preview)
            self.previewLayer = preview
            isConfigured = true

            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }

        nonisolated func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            guard let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let value = obj.stringValue else {
                return
            }
            Task { @MainActor [weak self] in
                self?.session.stopRunning()
                self?.onScanned?(value)
            }
        }
    }
}
