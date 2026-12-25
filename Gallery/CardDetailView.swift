import SwiftUI
import UIKit
import AVFoundation

/// 全屏看一张卡：正放 / 倒放（包内 a、b 两组自带 -reverse.mp4，c 组没有）
struct CardDetailView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @State private var reversed = false
    @State private var player = AVPlayer()
    @State private var missingVideo = false
    @State private var loaded = false
    @State private var muted = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 40, height: 40)
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text(card.name).font(.headline)
                        Text(card.id + (reversed ? "-reverse" : ""))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        muted.toggle()
                        player.isMuted = muted
                    } label: {
                        Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 40, height: 40)
                    }
                    .foregroundStyle(muted ? .secondary : .primary)
                }
                .padding(.horizontal, 8)
                .padding(.top, 8)

                Spacer(minLength: 0)

                ZStack {
                    VideoLayer(player: player)
                        .opacity(missingVideo ? 0 : 1)
                    if missingVideo {
                        VStack(spacing: 10) {
                            Image(systemName: "film.slash")
                                .font(.system(size: 30))
                            Text(loaded
                                 ? "这个包里没带视频素材"
                                 : "加载中…")
                                .font(.system(size: 15, weight: .medium))
                            if loaded {
                                Text("（云端编译出的包不含 mp4，用 tools/pack-ipa.ps1 注入后重装即可）")
                                    .font(.system(size: 11))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(9.0 / 16.0, contentMode: .fit)
                .padding(.horizontal, 8)

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    if card.hasReverse {
                        Button {
                            reversed.toggle()
                            load()
                        } label: {
                            Label(reversed ? "切回正放" : "倒放",
                                  systemImage: reversed ? "arrow.uturn.backward" : "arrow.uturn.forward")
                                .font(.system(size: 14, weight: .medium))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .background(Color.white.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    } else {
                        Text("这张卡包里没有倒放版本")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 28)
                .padding(.top, 12)
            }
        }
        .onAppear { load() }
        .onDisappear { player.pause() }
    }

    private func load() {
        let id = reversed ? card.reverseId : card.id
        loaded = true
        guard let url = Library.videoURL(id) else {
            player.pause()
            player.replaceCurrentItem(with: nil)
            missingVideo = true
            return
        }
        missingVideo = false
        try? AVAudioSession.sharedInstance().setActive(true)
        player.isMuted = muted
        player.pause()
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.play()
    }
}

/// AVPlayerLayer 容器，循环播放
struct VideoLayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        v.player = player
        v.backgroundColor = .black
        context.coordinator.observe(player)
        return v
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        uiView.player = player
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private var token: NSObjectProtocol?

        func observe(_ player: AVPlayer) {
            guard token == nil else { return }
            token = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: nil,
                queue: .main) { [weak player] _ in
                    player?.seek(to: .zero)
                    player?.play()
                }
        }

        deinit {
            if let t = token { NotificationCenter.default.removeObserver(t) }
        }
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
        var player: AVPlayer? {
            get { playerLayer.player }
            set {
                playerLayer.player = newValue
                playerLayer.videoGravity = .resizeAspect
            }
        }
    }
}
