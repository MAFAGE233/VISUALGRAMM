import SwiftUI
import AVKit

@MainActor final class IntroPlayback: ObservableObject {
    enum Stage { case video, photos, menu }
    @Published var stage: Stage = .video
    @Published var photo = 0
    @Published var error: String?
    let video: AVPlayer
    private var music: AVAudioPlayer?
    private var endObserver: NSObjectProtocol?
    private var sequence: Task<Void, Never>?
    init() {
        if let url = Bundle.main.url(forResource: "21985214073508", withExtension: "mp4") {
            video = AVPlayer(url: url)
        } else { video = AVPlayer(); error = "Не найдено вступительное видео" }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: video.currentItem, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.showPhotos() }
        }
    }
    func start() {
        do { try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback); try AVAudioSession.sharedInstance().setActive(true) }
        catch { self.error = error.localizedDescription }
        video.play()
    }
    private func showPhotos() {
        guard stage == .video else { return }
        stage = .photos
        photo = 0
        if let url = Bundle.main.url(forResource: "Пистолетов - Новый Пират", withExtension: "mp3") {
            do {
                music = try AVAudioPlayer(contentsOf: url)
                music?.numberOfLoops = -1
                music?.prepareToPlay()
                music?.play()
            }
            catch { self.error = error.localizedDescription }
        }
        sequence = Task { [weak self] in
            for index in 0..<3 {
                guard let self, !Task.isCancelled else { return }
                self.photo = index
                do { try await Task.sleep(nanoseconds: 3_000_000_000) } catch { return }
            }
            self?.stage = .menu
        }
    }
    deinit {
        sequence?.cancel()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
    }
}

struct FullscreenVideo: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = false
        controller.videoGravity = .resizeAspectFill
        return controller
    }
    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}
}

@main struct IntroApp: App {
    var body: some Scene { WindowGroup { IntroScreen() } }
}

struct IntroScreen: View {
    @StateObject private var playback = IntroPlayback()
    @State private var settings = false
    @State private var playNotice = false
    private let photos = ["photo_2026-12-06_21-44-25", "photo_2026-12-06_21-44-38", "photo_2026-12-06_21-44-45"]
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black
                switch playback.stage {
                case .video: FullscreenVideo(player: playback.video)
                case .photos:
                    Image(photos[playback.photo]).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height).clipped()
                case .menu:
                    Image(photos[2]).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height).clipped()
                    Color.black.opacity(0.55)
                    VStack(spacing: 20) {
                        Button("Начать играть") { playNotice = true }
                        Button("Настройки") { settings = true }
                    }.font(.title2.bold()).buttonStyle(.borderedProminent).tint(.white.opacity(0.18)).foregroundStyle(.white)
                }
            }.frame(width: geometry.size.width, height: geometry.size.height)
        }.ignoresSafeArea().statusBarHidden()
            .task { playback.start() }
            .sheet(isPresented: $settings) {
                NavigationStack {
                    Form {
                        Text("Фотографии: по 3 секунды")
                        Text("Заполнение экрана с обрезкой краёв")
                        Text("Громкость регулируется кнопками iPhone")
                    }.navigationTitle("Настройки").toolbar { Button("Готово") { settings = false } }
                }
            }
            .alert("Начать играть", isPresented: $playNotice) { Button("OK", role: .cancel) {} } message: { Text("Игровой экран ещё не задан.") }
    }
}
