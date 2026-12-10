import SwiftUI
import AVFoundation
import PhotosUI
import CoreImage

struct QRScannerView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss

    @State private var scannedCode: String? = nil
    @State private var selectedPhotoItem: PhotosPickerItem? = nil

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
                    } else {
                        QRCameraPreview { code in
                            handleCode(code)
                        }
                    }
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
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.Common.cancel(languageManager)) { dismiss() }
                }
            }
        }
    }

    private func handleCode(_ code: String) {
        guard scannedCode == nil else { return }
        scannedCode = code
        onCodeScanned(code)
        dismiss()
    }

    private func decodeQRFromGallery(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data),
              let ciImage = CIImage(image: uiImage),
              let detector = CIDetector(
                ofType: CIDetectorTypeQRCode,
                context: nil,
                options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
              ) else {
            return
        }
        let features = detector.features(in: ciImage)
        if let qr = features.first as? CIQRCodeFeature, let msg = qr.messageString {
            handleCode(msg)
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

        override func viewDidLoad() {
            super.viewDidLoad()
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

            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if session.isRunning {
                session.stopRunning()
            }
        }

        func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            if let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
               let value = obj.stringValue {
                session.stopRunning()
                onScanned?(value)
            }
        }
    }
}
