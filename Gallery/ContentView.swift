import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            CardGridPage()
                .tabItem { Label("卡片", systemImage: "square.grid.3x3.fill") }
            SkinPage()
                .tabItem { Label("皮肤", systemImage: "circle.dashed") }
            LogoPage()
                .tabItem { Label("作品", systemImage: "app.badge") }
            AboutPage()
                .tabItem { Label("关于", systemImage: "info.circle") }
        }
    }
}

// MARK: - 卡片

struct CardGridPage: View {
    @State private var selected: Card?

    private let cols = [GridItem(.adaptive(minimum: 96), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 14) {
                    ForEach(Library.cards) { card in
                        Button { selected = card } label: {
                            CardCell(card: card)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .navigationTitle("卡片 · 29")
            .sheet(item: $selected) { card in
                CardDetailView(card: card)
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct CardCell: View {
    let card: Card

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.06))
                CarImage(name: card.id, contentMode: .fill, cornerRadius: 14)
            }
            .aspectRatio(1, contentMode: .fit)

            Text(card.name)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
            if !card.confirmed {
                Text("推断名")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - 皮肤

struct SkinPage: View {
    private let cols = [GridItem(.adaptive(minimum: 96), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 14) {
                    ForEach(Library.islandSkins) { item in
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().fill(Color.white.opacity(0.06))
                                CarImage(name: item.id, contentMode: .fit)
                                    .clipShape(Circle())
                            }
                            .aspectRatio(1, contentMode: .fit)
                            Text(item.name)
                                .font(.system(size: 12))
                        }
                    }
                }
                .padding(14)
            }
            .navigationTitle("灵动岛皮肤 · 10")
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 作品

struct LogoPage: View {
    private let cols = [GridItem(.adaptive(minimum: 96), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 14) {
                    ForEach(Library.logos) { item in
                        VStack(spacing: 6) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white.opacity(0.06))
                                CarImage(name: item.id, contentMode: .fit)
                                    .padding(8)
                            }
                            .aspectRatio(1, contentMode: .fit)
                            Text(item.name)
                                .font(.system(size: 11))
                                .lineLimit(1)
                        }
                    }
                }
                .padding(14)
            }
            .navigationTitle("作品家族 · 15")
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 关于

struct AboutPage: View {
    var body: some View {
        NavigationView {
            List {
                Section("这是什么") {
                    Text("奶蛙（naiwa）包内素材的本地图鉴。所有图片与视频都取自这台设备上的包体副本，只在本机浏览，不联网、不涉及任何购买或解锁。")
                        .font(.footnote)
                }
                Section("数据来源") {
                    statRow("卡片", "29 张 · 512×512")
                    statRow("灵动岛皮肤", "10 张 · 300×300")
                    statRow("作品 logo", "15 张")
                    statRow("视频", "51 个 · HEVC / 无音轨")
                }
                Section("怎么解码的") {
                    Text("图片在 Assets.car 里以 dmp2 记录 + bvx2（LZFSE）流存储。App 读取索引后，调用 iOS 的 compression_decode_buffer(COMPRESSION_LZFSE) 解出裸 BGRA，再交给 CGImage 渲染。")
                        .font(.footnote)
                }
                Section("准确性说明") {
                    Text("29 个中文卡名里有 7 个由包内 StoreKit 配置的 referenceName 实证（嘘、万有引力、相视一笑、负蛙、蛙不易、降临、呼叫奶家人），其余 22 个是语义推断，界面里标了「推断名」。")
                        .font(.footnote)
                }
                Section("版权") {
                    Text("素材版权归原作者。本 App 仅供本机个人研究、欣赏，请勿分发、上架或商用。")
                        .font(.footnote)
                }
            }
            .navigationTitle("关于")
        }
        .navigationViewStyle(.stack)
    }

    private func statRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
            Spacer()
            Text(v).foregroundColor(.secondary)
        }
        .font(.subheadline)
    }
}
