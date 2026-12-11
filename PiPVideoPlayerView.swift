import AVKit
import SwiftUI

struct PiPVideoPlayerView: UIViewControllerRepresentable {
    let videoURL: URL
    @Binding var startPiPTrigger: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.updatesNowPlayingInfoCenter = true

        let player = AVPlayer(url: videoURL)
        controller.player = player
        controller.delegate = context.coordinator
        context.coordinator.playerController = controller
        context.coordinator.currentURL = videoURL
        player.play()

        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if context.coordinator.currentURL != videoURL {
            context.coordinator.currentURL = videoURL
            let player = AVPlayer(url: videoURL)
            uiViewController.player = player
            player.play()
        }

        if context.coordinator.lastTrigger != startPiPTrigger {
            context.coordinator.lastTrigger = startPiPTrigger
            context.coordinator.togglePiP(for: uiViewController)
        }
    }

    final class Coordinator: NSObject, AVPlayerViewControllerDelegate {
        weak var playerController: AVPlayerViewController?
        var currentURL: URL?
        var lastTrigger = false
        private var pipController: AVPictureInPictureController?

        func togglePiP(for controller: AVPlayerViewController) {
            guard AVPictureInPictureController.isPictureInPictureSupported() else { return }

            if pipController == nil,
               let playerLayer = findPlayerLayer(in: controller.view) {
                pipController = AVPictureInPictureController(playerLayer: playerLayer)
            }

            if let pip = pipController {
                if pip.isPictureInPictureActive {
                    pip.stopPictureInPicture()
                } else {
                    pip.startPictureInPicture()
                }
            } else {
                // تلميح: يمكن للمستخدم أيضاً الضغط على زر PiP المدمج في مشغل AVPlayerViewController
                // أو الخروج من التطبيق مباشرة لتفعيل النافذة العائمة تلقائياً
            }
        }

        private func findPlayerLayer(in view: UIView) -> AVPlayerLayer? {
            if let layer = view.layer as? AVPlayerLayer {
                return layer
            }
            for sublayer in view.layer.sublayers ?? [] {
                if let playerLayer = sublayer as? AVPlayerLayer {
                    return playerLayer
                }
            }
            for subview in view.subviews {
                if let found = findPlayerLayer(in: subview) {
                    return found
                }
            }
            return nil
        }

        func playerViewController(
            _ playerViewController: AVPlayerViewController,
            restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
        ) {
            completionHandler(true)
        }
    }
}
