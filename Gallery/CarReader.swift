import UIKit
import Compression

/// Assets.car 里的一条 rendition 记录（由 Windows 侧的 car_parse.py 解析后导出）
struct Rendition: Decodable {
    let name: String
    let w: Int
    let h: Int
    let off: Int      // dmp2 记录起始偏移
    let clen: Int     // 载荷字节数
    let rawlen: Int   // 解压后应有的字节数 = w * h * 4
}

/// 读 naiwa.car，用系统 LZFSE 解码 bvx2 流，还原成 UIImage
final class CarReader {
    static let shared = CarReader()

    private let car: Data
    private let items: [Rendition]
    private var byName: [String: Rendition] = [:]
    private var cache: [String: UIImage] = [:]
    private let lock = NSLock()

    private init() {
        if let u = Bundle.main.url(forResource: "naiwa", withExtension: "car"),
           let d = try? Data(contentsOf: u, options: .mappedIfSafe) {
            car = d
        } else {
            car = Data()
        }

        if let u = Bundle.main.url(forResource: "assets_index", withExtension: "json"),
           let d = try? Data(contentsOf: u),
           let list = try? JSONDecoder().decode([Rendition].self, from: d) {
            items = list
        } else {
            items = []
        }

        var m: [String: Rendition] = [:]
        for r in items { m[r.name] = r }
        byName = m
    }

    func image(_ name: String) -> UIImage? {
        lock.lock()
        defer { lock.unlock() }
        if let hit = cache[name] { return hit }

        guard let r = byName[name],
              let payload = payload(of: r),
              let raw = decode(payload, need: r.rawlen),
              let img = Self.makeImage(raw, w: r.w, h: r.h)
        else { return nil }

        cache[name] = img
        return img
    }

    func hasImage(_ name: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return byName[name] != nil
    }

    // MARK: - 载荷切片

    private func payload(of r: Rendition) -> Data? {
        let start = r.off + 16          // 跳过 dmp2 头（16 字节）
        guard start >= 0, r.clen > 0, start + r.clen <= car.count else { return nil }
        return car.subdata(in: start..<(start + r.clen))
    }

    // MARK: - 解码

    /// 先按"整段一个流"解；长度不够时再按 bvx2 magic 逐段拼
    private func decode(_ payload: Data, need: Int) -> Data? {
        if let one = Self.lzfse(payload, cap: need), one.count == need {
            return one
        }

        var out = Data(capacity: need)
        for s in Self.magicOffsets(payload) {
            let remain = need - out.count
            if remain <= 0 { break }
            guard s < payload.count else { continue }
            let sub = payload.subdata(in: s..<payload.count)
            if let chunk = Self.lzfse(sub, cap: remain), !chunk.isEmpty {
                out.append(chunk)
            }
        }
        return out.count == need ? out : nil
    }

    private static func magicOffsets(_ d: Data) -> [Int] {
        var res: [Int] = []
        let n = d.count
        d.withUnsafeBytes { (buf: UnsafeRawBufferPointer) in
            guard let base = buf.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
            var i = 0
            while i + 4 <= n {
                if base[i] == 0x62, base[i + 1] == 0x76, base[i + 2] == 0x78, base[i + 3] == 0x32 {
                    res.append(i)
                    i += 4
                } else {
                    i += 1
                }
            }
        }
        return res
    }

    private static func lzfse(_ src: Data, cap: Int) -> Data? {
        guard cap > 0, src.count > 0 else { return nil }
        var out = Data(count: cap)
        let n = out.withUnsafeMutableBytes { (dst: UnsafeMutableRawBufferPointer) -> Int in
            src.withUnsafeBytes { (s: UnsafeRawBufferPointer) -> Int in
                guard let dp = dst.baseAddress, let sp = s.baseAddress else { return 0 }
                return compression_decode_buffer(
                    dp.assumingMemoryBound(to: UInt8.self), cap,
                    sp.assumingMemoryBound(to: UInt8.self), src.count,
                    nil, COMPRESSION_LZFSE)
            }
        }
        guard n > 0 else { return nil }
        return out.prefix(n)
    }

    // MARK: - 裸 BGRA -> UIImage

    private static func makeImage(_ raw: Data, w: Int, h: Int) -> UIImage? {
        guard w > 0, h > 0, raw.count >= w * h * 4 else { return nil }
        let cs = CGColorSpaceCreateDeviceRGB()
        let info = CGBitmapInfo(rawValue:
            CGImageAlphaInfo.premultipliedFirst.rawValue
            | CGBitmapInfo.byteOrder32Little.rawValue)
        guard let provider = CGDataProvider(data: raw as CFData),
              let cg = CGImage(
                width: w, height: h,
                bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: w * 4,
                space: cs, bitmapInfo: info,
                provider: provider, decode: nil,
                shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }
        return UIImage(cgImage: cg)
    }
}
