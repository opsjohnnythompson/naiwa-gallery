import AVFoundation
import Combine
import Foundation

/// 正/倒序播放状态机。
///
/// 统一时间轴：对外只用一个「正向时间」`forwardTime`（秒，0…正序时长）。
/// - 正序：直接播 `<base>.mp4`，rate = 1，forwardTime = player.currentTime
/// - 倒序（包内有 -reverse.mp4）：换播 `<base>-reverse.mp4`，rate 仍是 1，
///   reverse 时间 = 时长 - forwardTime，所以切换方向时落在同一时间点
/// - 倒序（没有 reverse 源，如 c 组）：暂停 + 1/30 秒逐帧 seek，锚点逻辑完全一致
final class ReelPlayer: ObservableObject {

    let player = AVPlayer()

    @Published private(set) var current: Reel?
    @Published private(set) var isReversed = false
    @Published private(set) var ready = false
    /// 正向时间锚点（秒）
    private(set) var forwardTime: Double = 0

    private var forwardDuration: Double = 1
    private var reverseDuration: Double = 1
    private var usesReverseVideo = false
    private var tracking = true
    private var timeObserver: Any?
    private var stepTimer: Timer?

    init() {
        player.actionAtItemEnd = .none
        player.isMuted = false
        player.preventsDisplaySleepDuringVideoPlayback = true

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.02, preferredTimescale: 600),
            queue: .main
        ) { [weak self] t in
            guard let self, self.tracking else { return }
            let s = t.seconds
            guard s.isFinite else { return }
            if self.isReversed, self.usesReverseVideo {
                self.forwardTime = min(self.reverseDuration, max(0, self.reverseDuration - s))
            } else if !self.isReversed {
                self.forwardTime = min(self.forwardDuration, max(0, s))
            }
        }

        NotificationCenter.default.addObserver(
            self, selector: #selector(handleEnd),
            name: .AVPlayerItemDidPlayToEndTime, object: nil)
    }

    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        NotificationCenter.default.removeObserver(self)
        stepTimer?.invalidate()
    }

    // MARK: - 选片

    func select(_ reel: Reel) {
        Task { await load(reel) }
    }

    private func load(_ reel: Reel) async {
        stopStepping()
        current = reel
        isReversed = false
        usesReverseVideo = false
        forwardTime = 0
        ready = false

        guard let url = reel.videoURL else { return }

        let asset = AVURLAsset(url: url)
        forwardDuration = max((try? await asset.load(.duration))?.seconds ?? 30, 0.1)

        if reel.hasReverse, let rurl = reel.reverseURL {
            let rasset = AVURLAsset(url: rurl)
            reverseDuration = max((try? await rasset.load(.duration))?.seconds ?? forwardDuration, 0.1)
        } else {
            reverseDuration = forwardDuration
        }

        let item = AVPlayerItem(asset: asset)
        player.replaceCurrentItem(with: item)
        await waitReady(item)
        await seek(to: 0)
        forwardTime = 0
        player.play()
        ready = true
    }

    // MARK: - 方向切换（关键：时间连续）

    /// 切换方向时严格保持时间连续，绝不复位到 0
    func setReversed(_ on: Bool) {
        guard let reel = current, on != isReversed else { return }
        Task { await switchDirection(to: on, reel: reel) }
    }

    /// 正序播到尾 / 倒序播到尾后循环，不丢时间轴
    func loopSameDirection() {
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            self?.player.play()
        }
    }

    private func switchDirection(to on: Bool, reel: Reel) async {
        // 切换前先抓当前正向时间（优先读 player 的真实时间）
        let s = player.currentTime().seconds
        let t: Double
        if isReversed, usesReverseVideo {
            t = max(0, reverseDuration - s)
        } else if isReversed {
            t = forwardTime
        } else {
            t = max(0, s)
        }

        stopStepping()

        if on, reel.hasReverse, let rurl = reel.reverseURL {
            let item = AVPlayerItem(url: rurl)
            player.pause()
            player.replaceCurrentItem(with: item)
            await waitReady(item)
            isReversed = true
            usesReverseVideo = true
            // reverse 视频是从尾播到头，所以目标时间 = 时长 - 正向时间
            let tr = max(0, min(reverseDuration, reverseDuration - t))
            await seek(to: tr)
            forwardTime = max(0, min(reverseDuration, reverseDuration - tr))
            player.play()
        } else if on {
            // 兼容方案：没有 reverse 源，用逐帧倒退（锚点仍然是同一个正向时间）
            player.pause()
            isReversed = true
            usesReverseVideo = false
            forwardTime = min(forwardDuration, max(0, t))
            startStepping()
        } else {
            guard let url = reel.videoURL else { return }
            let item = AVPlayerItem(url: url)
            player.pause()
            player.replaceCurrentItem(with: item)
            await waitReady(item)
            isReversed = false
            usesReverseVideo = false
            let tf = min(forwardDuration, max(0, t))
            await seek(to: tf)
            forwardTime = tf
            player.play()
        }
    }

    // MARK: - 面板

    func pauseForPanel() { player.pause() }

    func resumeAfterPanel() {
        guard ready else { return }
        if isReversed, !usesReverseVideo { startStepping(); return }
        player.play()
    }

    // MARK: - 内部

    private func seek(to seconds: Double) async {
        tracking = false
        let cm = CMTime(seconds: max(0, seconds), preferredTimescale: 600)
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
                cont.resume()
            }
        }
        tracking = true
    }

    private func waitReady(_ item: AVPlayerItem) async {
        for _ in 0..<200 {
            if item.status != .unknown { return }
            try? await Task.sleep(nanoseconds: 15_000_000)
        }
    }

    /// 没有 reverse 源时的逐帧倒退，1/30 秒一步，音轨静默（兼容方案）
    private func startStepping() {
        stopStepping()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            var next = self.forwardTime - 1.0 / 30.0
            if next <= 0 { next = self.forwardDuration }   // 循环回尾部
            self.forwardTime = next
            self.player.seek(
                to: CMTime(seconds: next, preferredTimescale: 600),
                toleranceBefore: .zero, toleranceAfter: .zero)
        }
        RunLoop.main.add(timer, forMode: .common)
        stepTimer = timer
    }

    private func stopStepping() {
        stepTimer?.invalidate()
        stepTimer = nil
    }

    @objc private func handleEnd() {
        guard ready else { return }
        verifyLoop()
    }

    /// 播到结尾：同一方向继续循环（正序回 0；倒序回到尾部重新倒放）
    private func verifyLoop() {
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            self?.player.play()
        }
    }
}
