import AVFoundation
import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var reel = ReelPlayer()
    @State private var panelOpen = false
    @State private var sfx: AVAudioPlayer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VideoSurface(player: reel.player)
                .ignoresSafeArea()

            // 左半屏 = 正序，右半屏 = 倒序（面板打开时整层失效，避免误触）
            GeometryReader { geo in
                HStack(spacing: 0) {
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: geo.size.width / 2)
                        .onTapGesture { reel.setReversed(false) }
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { reel.setReversed(true) }
                }
            }
            .allowsHitTesting(!panelOpen)
            .ignoresSafeArea()

            VStack {
                HStack {
                    Text(reel.isReversed ? "倒序" : "正序")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.ultraThinMaterial, in: Capsule())
                        .opacity(reel.ready ? 1 : 0)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                Spacer()
            }

            VStack {
                Spacer()
                Button { openPanel() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.on.rectangle")
                        Text("卡包")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 13)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
                }
                .padding(.bottom, 32)
            }
            .opacity(panelOpen ? 0 : 1)
            .allowsHitTesting(!panelOpen)

            if panelOpen {
                CardPackPanel(onPick: pick, onClose: closePanel)
                    .zIndex(2)
            }
        }
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
        .onAppear {
            if reel.current == nil, let first = Catalog.reels.first {
                reel.select(first)
            }
        }
    }

    private func openPanel() {
        reel.pauseForPanel()
        withAnimation(.easeInOut(duration: 0.22)) { panelOpen = true }
    }

    private func closePanel() {
        withAnimation(.easeInOut(duration: 0.2)) { panelOpen = false }
        reel.resumeAfterPanel()
    }

    private func pick(_ item: Reel) {
        playChangeSound()
        withAnimation(.easeInOut(duration: 0.22)) { panelOpen = false }
        reel.select(item)
    }

    private func playChangeSound() {
        guard let url = Bundle.main.url(forResource: "change", withExtension: "mp3") else { return }
        sfx = try? AVAudioPlayer(contentsOf: url)
        sfx?.prepareToPlay()
        sfx?.play()
    }
}

// MARK: - 全屏视频层

struct VideoSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerContainerView {
        let v = PlayerContainerView()
        v.backgroundColor = .black
        v.player = player
        return v
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {
        uiView.player = player
    }
}

final class PlayerContainerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    var player: AVPlayer? {
        get { playerLayer.player }
        set {
            playerLayer.player = newValue
            playerLayer.videoGravity = .resizeAspectFill   // 铺满整屏，不留白边
        }
    }
}

// MARK: - 卡包面板

struct CardPackPanel: View {
    let onPick: (Reel) -> Void
    let onClose: () -> Void

    @State private var shown = false

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { onClose() }

                VStack(spacing: 0) {
                    header
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            ForEach(ReelGroup.allCases, id: \.self) { group in
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(group.rawValue)
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(Color(white: 0.35))
                                    LazyVGrid(columns: columns, spacing: 10) {
                                        ForEach(Catalog.reels(in: group)) { item in
                                            Button { onPick(item) } label: { cell(item) }
                                                .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 30)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height * 0.78, alignment: .top)
                .background(Color(white: 0.98))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .offset(y: shown ? 0 : geo.size.height * 0.9)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onEnded { v in if v.translation.height > 70 { onClose() } }
                )
            }
            .onAppear {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.88)) { shown = true }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("🐣")
                .font(.system(size: 19))
                .frame(width: 40, height: 40)
                .background(Color.black.opacity(0.05), in: Circle())
            Text("奶蛙图鉴")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)
            Text("· \(Catalog.reels.count) 段")
                .font(.system(size: 13))
                .foregroundStyle(Color(white: 0.45))
            Spacer()
            Button { onClose() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(white: 0.4))
                    .frame(width: 34, height: 34)
                    .background(Color.black.opacity(0.05), in: Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private func cell(_ item: Reel) -> some View {
        Color.clear
            .aspectRatio(4.0 / 5.0, contentMode: .fit)
            .overlay(
                Group {
                    if let ui = thumb(item) {
                        Image(uiImage: ui).resizable().scaledToFill()
                    } else {
                        Color.gray.opacity(0.25)
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.07), lineWidth: 0.5)
            )
    }

    private func thumb(_ item: Reel) -> UIImage? {
        guard let path = Bundle.main.path(forResource: item.thumbName, ofType: "png") else { return nil }
        return UIImage(contentsOfFile: path)
    }
}
