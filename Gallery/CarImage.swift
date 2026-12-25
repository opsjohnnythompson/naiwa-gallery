import SwiftUI

/// 异步解码 car 图（LZFSE 解码放后台，避免卡主线程）
struct CarImage: View {
    let name: String
    var contentMode: ContentMode = .fill
    var cornerRadius: CGFloat = 0

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            } else if failed {
                placeholder
            } else {
                ProgressView()
                    .controlSize(.small)
                    .opacity(0.5)
            }
        }
        .task(id: name) { await load() }
    }

    private var placeholder: some View {
        VStack(spacing: 4) {
            Image(systemName: "questionmark.square.dashed")
                .font(.system(size: 18))
            Text("无法解码")
                .font(.system(size: 10))
        }
        .foregroundStyle(.secondary)
    }

    private func load() async {
        guard image == nil, !failed else { return }
        let key = name
        guard CarReader.shared.hasImage(key) else {
            failed = true
            return
        }
        let decoded = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            CarReader.shared.image(key)
        }.value
        if let decoded {
            image = decoded
        } else {
            failed = true
        }
    }
}
