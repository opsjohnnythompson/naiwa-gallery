import Foundation

/// 一个视频条目：正序 = `<base>.mp4`，倒序 = `<base>-reverse.mp4`
struct Reel: Identifiable, Hashable {
    let id: String          // 唯一键（缩略图名 = thumb-<id>.png）
    let name: String        // 显示名（缩略图自带文字，界面不再重复放）
    let base: String        // 视频基名
    let group: ReelGroup
    let hasReverse: Bool

    var thumbName: String { "thumb-" + id }

    var videoURL: URL? { Bundle.main.url(forResource: base, withExtension: "mp4") }
    var reverseURL: URL? { Bundle.main.url(forResource: base + "-reverse", withExtension: "mp4") }
}

enum ReelGroup: String, CaseIterable {
    case action = "动作"
    case scene  = "场景"
}

enum Catalog {
    static let reels: [Reel] = [
        // 动作（包内都带 -reverse.mp4）
        Reel(id: "a9-glimpse6",  name: "惊鸿六瞥", base: "a9-glimpse6",  group: .action, hasReverse: true),
        Reel(id: "a10-ancient",  name: "上古友谊", base: "a10-ancient",  group: .action, hasReverse: true),
        Reel(id: "a5-flexible",  name: "收放自如", base: "a5-flexible",  group: .action, hasReverse: true),
        Reel(id: "a8-taiji",     name: "太极",     base: "a8-taiji",     group: .action, hasReverse: true),
        Reel(id: "a2-turtle",    name: "龟速前进", base: "a2-turtle",    group: .action, hasReverse: true),

        // 场景
        Reel(id: "b11-family",        name: "呼叫奶家人", base: "b11-family",       group: .scene, hasReverse: true),
        Reel(id: "b12-sink",          name: "沉溺",       base: "b12-sink",         group: .scene, hasReverse: true),
        Reel(id: "b7-arrive",         name: "降临",       base: "b7-arrive",        group: .scene, hasReverse: true),
        Reel(id: "b1-police",         name: "相视一笑",   base: "b1-police",        group: .scene, hasReverse: true),
        Reel(id: "b2-apple",          name: "万有引力",   base: "b2-apple",         group: .scene, hasReverse: true),
        Reel(id: "c6-reunion",        name: "重逢",       base: "c6-reunion",       group: .scene, hasReverse: false),
        Reel(id: "c7-spellbook",      name: "魔法书",     base: "c7-spellbook",     group: .scene, hasReverse: false),
        Reel(id: "c5-work",           name: "兢兢业业",   base: "c5-work",          group: .scene, hasReverse: false),
        Reel(id: "b8-birthday",       name: "两岁生日",   base: "b8-birthday",      group: .scene, hasReverse: true),
        Reel(id: "a7-pet",            name: "陪伴",       base: "a7-pet",           group: .scene, hasReverse: true),
        Reel(id: "b9-bug",            name: "校园时光",   base: "b9-bug",           group: .scene, hasReverse: true),
        Reel(id: "b8-birthday-gift",  name: "礼物时刻",   base: "b8-birthday",      group: .scene, hasReverse: true),
        Reel(id: "b10-blocks",        name: "积木时光",   base: "b10-blocks",       group: .scene, hasReverse: true),
    ]

    static func reels(in group: ReelGroup) -> [Reel] {
        reels.filter { $0.group == group }
    }
}
