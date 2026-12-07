import SwiftUI
import AVKit

@MainActor final class OrientationDelegate: NSObject, UIApplicationDelegate {
    static var mask: UIInterfaceOrientationMask = .landscape
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask { Self.mask }
    static func set(_ portrait: Bool) {
        mask = portrait ? .portrait : .landscape
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
    }
}
@MainActor final class ClickerPlayer: ObservableObject {
    let player: AVPlayer
    @Published var clicks = 0
    @Published var won = false
    init() {
        player = AVPlayer(url: Bundle.main.url(forResource: "clicker", withExtension: "mp4")!)
        player.isMuted = true
    }
    func tap() {
        guard !won else { return }
        clicks += 1
        player.pause()
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        player.play()
        if clicks >= 100 { won = true }
    }
}
struct ClickerScreen: View {
    @StateObject private var game = ClickerPlayer()
    let back: () -> Void
    var body: some View {
        ZStack {
            FullscreenVideo(player: game.player, gravity: .resizeAspect)
                .padding(.top, 110)
                .padding(.bottom, 40)
                .allowsHitTesting(false)
            Color.clear.contentShape(Rectangle()).onTapGesture { game.tap() }
            VStack {
                HStack { Button("Меню", action: back); Spacer(); Text("\(game.clicks) / 100").monospacedDigit().bold() }
                Text("Кликай на придурка").font(.title2.bold())
                Text("Нажимай — видео запускается заново").font(.caption)
                Spacer()
                if game.won {
                    Text("Гарден лопнул и улетел за пончиками").font(.title.bold()).multilineTextAlignment(.center)
                        .padding().background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 20))
                    Button("Заново") { game.clicks = 0; game.won = false; game.player.pause(); game.player.seek(to: .zero) }
                }
            }.foregroundStyle(.white).padding(20)
        }.background(.black).onAppear { OrientationDelegate.set(true) }.onDisappear { game.player.pause(); OrientationDelegate.set(false) }
    }
}
