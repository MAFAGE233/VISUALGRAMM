import SwiftUI
import AVKit

@MainActor final class IntroPlayback: ObservableObject {
    enum Stage { case video, loading, photos, menu, game }
    @Published var loadingProgress = 0.0
    private var started = false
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
            Task { @MainActor in self?.showLoading() }
        }
    }
    func start() {
        guard !started else { return }
        started = true
        do { try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback); try AVAudioSession.sharedInstance().setActive(true) }
        catch { self.error = error.localizedDescription }
        video.play()
    }
    private func showLoading() {
        guard stage == .video else { return }
        stage = .loading
        sequence = Task { [weak self] in
            for step in 1...30 {
                do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
                self?.loadingProgress = Double(step) / 30.0
            }
            self?.startMusic()
            self?.stage = .menu
        }
    }
    func showPhotos() {
        guard stage == .menu else { return }
        stage = .photos
        photo = 0
        startMusic()
        sequence = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
            self?.stage = .game
        }
    }
    private func startMusic() {
        guard music == nil else { return }
        if let url = Bundle.main.url(forResource: "intro-song", withExtension: "mp3") {
            do {
                music = try AVAudioPlayer(contentsOf: url)
                music?.numberOfLoops = -1
                music?.prepareToPlay()
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                guard music?.play() == true else { error = "Не удалось запустить музыку"; return }
            }
            catch { self.error = error.localizedDescription }
        } else { error = "В приложении отсутствует intro-song.mp3" }
    }
    deinit {
        sequence?.cancel()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
    }
}

struct FullscreenVideo: UIViewControllerRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity = .resizeAspectFill
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = false
        controller.videoGravity = gravity
        return controller
    }
    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.videoGravity = gravity
    }
}

@main struct IntroApp: App {
    @UIApplicationDelegateAdaptor(OrientationDelegate.self) var orientationDelegate
    var body: some Scene { WindowGroup { IntroScreen() } }
}

struct IntroScreen: View {
    @StateObject private var playback = IntroPlayback()
    @State private var settings = false
    private let photos = ["photo_2026-12-06_21-44-25", "photo_2026-12-06_21-44-38", "photo_2026-12-06_21-44-45"]
    func resourceImage(_ name: String, ext: String) -> UIImage {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext), let image = UIImage(contentsOfFile: url.path) else { return UIImage() }
        return image
    }
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black
                switch playback.stage {
                case .video: FullscreenVideo(player: playback.video)
                case .loading:
                    VStack(spacing: 24) {
                        Text("GTA VI").font(.system(size: 52, weight: .black))
                        Text("Xbox Emulator ").font(.headline)
                        ProgressView(value: playback.loadingProgress).tint(.white)
                        Text("Загрузка…")
                    }.foregroundStyle(.white).padding(40)
                case .photos:
                    Image(uiImage: resourceImage("gamestarting", ext: "jpg")).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height).clipped()
                    VStack { Spacer(); ProgressView().tint(.white); Text("Прогрузка мира…").foregroundStyle(.white).padding() }
                case .game:
                    ClickerScreen { playback.stage = .menu }
                case .menu:
                    Image(uiImage: resourceImage("menu-background", ext: "jpg")).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height).clipped()
                    Color.black.opacity(0.55)
                    VStack(spacing: 20) {
                        Button("Начать играть") { playback.showPhotos() }
                        Button("Настройки") { settings = true }
                    }.font(.title2.bold()).buttonStyle(.borderedProminent).tint(.white.opacity(0.18)).foregroundStyle(.white)
                }
            }.frame(width: geometry.size.width, height: geometry.size.height)
        }.ignoresSafeArea().statusBarHidden()
            .task { OrientationDelegate.set(false); playback.start() }
            .alert("Ошибка ресурсов", isPresented: Binding(get: { playback.error != nil }, set: { if !$0 { playback.error = nil } })) {
                Button("OK") { playback.error = nil }
            } message: { Text(playback.error ?? "") }
            .sheet(isPresented: $settings) {
                NavigationStack {
                    Form {
                        Text("Фотографии: по 3 секунды")
                        Text("Заполнение экрана с обрезкой краёв")
                        Text("Громкость регулируется кнопками iPhone")
                    }.navigationTitle("Настройки").toolbar { Button("Готово") { settings = false } }
                }
            }
    }
}
