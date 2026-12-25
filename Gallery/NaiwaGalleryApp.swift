import SwiftUI
import AVFoundation

@main
struct NaiwaGalleryApp: App {
    init() {
        // 卡面视频要出声：playback 类别不受手机静音键影响
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [])
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}
