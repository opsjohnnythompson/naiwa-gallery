import Foundation

/// 一张卡：id 与 mp4 文件名同源；confirmed 表示中文名有 storekit referenceName 实证
struct Card: Identifiable, Hashable {
    let id: String          // a1-glimpse
    let name: String        // 中文名
    let confirmed: Bool     // true = 实证，false = 语义推断
    let hasReverse: Bool    // 包内是否存在 -reverse.mp4

    var title: String { name }
    var reverseId: String { id + "-reverse" }
}

/// 皮肤 / logo 这类只需要 id + 名字的条目
struct SimpleItem: Identifiable, Hashable {
    let id: String
    let name: String
}

enum Library {
    /// a 组 10 张、b 组 12 张都有 -reverse.mp4；c 组 7 张没有
    static let cards: [Card] = [
        Card(id: "a1-glimpse",     name: "惊鸿一瞥",     confirmed: false, hasReverse: true),
        Card(id: "a2-turtle",      name: "龟速前进",     confirmed: false, hasReverse: true),
        Card(id: "a3-angel",        name: "神圣",         confirmed: false, hasReverse: true),
        Card(id: "a4-meditation",  name: "嘘",           confirmed: true,  hasReverse: true),
        Card(id: "a5-flexible",    name: "收放自如",     confirmed: false, hasReverse: true),
        Card(id: "a6-pass",        name: "路过",         confirmed: false, hasReverse: true),
        Card(id: "a7-pet",         name: "宠物",         confirmed: false, hasReverse: true),
        Card(id: "a8-taiji",       name: "太极",         confirmed: false, hasReverse: true),
        Card(id: "a9-glimpse6",    name: "惊鸿六瞥",     confirmed: false, hasReverse: true),
        Card(id: "a10-ancient",    name: "上古友谊",     confirmed: false, hasReverse: true),
        Card(id: "b1-police",      name: "相视一笑",     confirmed: true,  hasReverse: true),
        Card(id: "b2-apple",       name: "万有引力",     confirmed: true,  hasReverse: true),
        Card(id: "b3-egg",         name: "破壳",         confirmed: false, hasReverse: true),
        Card(id: "b4-sad",         name: "负蛙",         confirmed: true,  hasReverse: true),
        Card(id: "b5-legend",      name: "传说",         confirmed: false, hasReverse: true),
        Card(id: "b6-born",        name: "虔诚",         confirmed: false, hasReverse: true),
        Card(id: "b7-arrive",      name: "降临",         confirmed: true,  hasReverse: true),
        Card(id: "b8-birthday",    name: "两岁生日",     confirmed: false, hasReverse: true),
        Card(id: "b9-bug",         name: "画个虫虫",     confirmed: false, hasReverse: true),
        Card(id: "b10-blocks",     name: "积木",         confirmed: false, hasReverse: true),
        Card(id: "b11-family",     name: "呼叫奶家人",   confirmed: true,  hasReverse: true),
        Card(id: "b12-sink",       name: "沉溺",         confirmed: false, hasReverse: true),
        Card(id: "c1-rain",        name: "蛙不易",       confirmed: true,  hasReverse: false),
        Card(id: "c2-kid",         name: "忧郁童年",     confirmed: false, hasReverse: false),
        Card(id: "c3-drink",       name: "优雅",         confirmed: false, hasReverse: false),
        Card(id: "c4-study",       name: "学习使我快乐", confirmed: false, hasReverse: false),
        Card(id: "c5-work",        name: "兢兢业业",     confirmed: false, hasReverse: false),
        Card(id: "c6-reunion",     name: "重逢",         confirmed: false, hasReverse: false),
        Card(id: "c7-spellbook",   name: "魔法书",       confirmed: false, hasReverse: false),
    ]

    /// 灵动岛皮肤（car 里只有 lg@3x 一套，300x300）
    static let islandSkins: [SimpleItem] = [
        SimpleItem(id: "island-glimpse-lg@3x", name: "惊鸿一瞥"),
        SimpleItem(id: "island-arrive-lg@3x",  name: "降临"),
        SimpleItem(id: "island-crown-lg@3x",   name: "王冠"),
        SimpleItem(id: "island-taiji-lg@3x",   name: "太极"),
        SimpleItem(id: "island-family-lg@3x",  name: "奶家人"),
        SimpleItem(id: "island-apple-lg@3x",   name: "万有引力"),
        SimpleItem(id: "island-muse-lg@3x",    name: "缪斯"),
        SimpleItem(id: "island-divine-lg@3x",  name: "神圣"),
        SimpleItem(id: "island-police-lg@3x",  name: "相视一笑"),
        SimpleItem(id: "island-egg-lg@3x",     name: "破壳"),
    ]

    /// 兄弟作品 logo + 1 张 Pro 标识
    static let logos: [SimpleItem] = [
        SimpleItem(id: "友谊纪logo",     name: "友谊纪"),
        SimpleItem(id: "追忆纪logo",     name: "追忆纪"),
        SimpleItem(id: "沉思纪logo",     name: "沉思纪"),
        SimpleItem(id: "蝶藏logo",       name: "蝶藏"),
        SimpleItem(id: "浪花logo",       name: "浪花"),
        SimpleItem(id: "炉火logo",       name: "炉火"),
        SimpleItem(id: "星轨logo",       name: "星轨"),
        SimpleItem(id: "雨落logo",       name: "雨落"),
        SimpleItem(id: "萌宠奶蛙logo",   name: "萌宠奶蛙"),
        SimpleItem(id: "奶蛙时代logo",   name: "奶蛙时代"),
        SimpleItem(id: "奶蛙之眼logo",   name: "奶蛙之眼"),
        SimpleItem(id: "奶蛙奏乐logo",   name: "奶蛙奏乐"),
        SimpleItem(id: "奶蛙表情包logo", name: "奶蛙表情包"),
        SimpleItem(id: "我的刀盾logo",   name: "我的刀盾"),
        SimpleItem(id: "Pro logo",       name: "Pro 标识"),
    ]

    static func videoURL(_ id: String) -> URL? {
        Bundle.main.url(forResource: id, withExtension: "mp4")
    }
}
