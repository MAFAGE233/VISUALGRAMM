import SwiftUI
import AVFoundation

struct QRScanner: UIViewControllerRepresentable {
    let result: (String) -> Void
    func makeUIViewController(context: Context) -> ScannerController { ScannerController(result: result) }
    func updateUIViewController(_ controller: ScannerController, context: Context) {}
    static func dismantleUIViewController(_ controller: ScannerController, coordinator: ()) { controller.stop() }
}
final class ScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "wallet.camera")
    private var preview: AVCaptureVideoPreviewLayer?
    private let result: (String) -> Void
    private var delivered = false
    init(result: @escaping (String) -> Void) { self.result = result; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
            guard let self else { return }
            if allowed { self.configure() }
            else { DispatchQueue.main.async { self.showMessage("Разрешите камеру в настройках iPhone или введите адрес вручную.") } }
        }
    }
    private func configure() {
        queue.async { [weak self] in
            guard let self else { return }
            guard let camera = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: camera),
                  self.session.canAddInput(input) else {
                DispatchQueue.main.async { self.showMessage("Камера недоступна") }; return
            }
            self.session.beginConfiguration()
            self.session.addInput(input)
            let output = AVCaptureMetadataOutput()
            guard self.session.canAddOutput(output) else { self.session.commitConfiguration(); return }
            self.session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
            self.session.commitConfiguration()
            DispatchQueue.main.async {
                let layer = AVCaptureVideoPreviewLayer(session: self.session)
                layer.videoGravity = .resizeAspectFill
                self.preview = layer
                self.view.layer.insertSublayer(layer, at: 0)
                layer.frame = self.view.bounds
            }
            self.session.startRunning()
        }
    }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); preview?.frame = view.bounds }
    func stop() { queue.async { [weak self] in self?.session.stopRunning() } }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !delivered, let code = objects.first as? AVMetadataMachineReadableCodeObject, let value = code.stringValue else { return }
        delivered = true
        stop()
        result(String(value.prefix(2048)))
    }
    private func showMessage(_ text: String) {
        let label = UILabel()
        label.text = text; label.textColor = .white; label.numberOfLines = 0; label.textAlignment = .center
        label.frame = view.bounds.insetBy(dx: 24, dy: 80); label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(label)
    }
}
