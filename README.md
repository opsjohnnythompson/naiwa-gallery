# 奶蛙图鉴（NaiwaGallery）

用 naiwa 包内素材做的**本地图鉴 App**：29 张卡 + 10 套灵动岛皮肤 + 15 张作品 logo + 51 个视频（含倒放版）。
不联网、不涉及购买或解锁，纯粹是本机浏览。

> 素材版权属于原作者。仅供本机个人研究、欣赏，**请勿分发、上架或商用**。

---

## 一、工程结构

```
naiwa-gallery/
├─ project.yml                     # XcodeGen 工程描述（Mac/GitHub Actions 用）
├─ .github/workflows/build.yml     # 云端编译出 unsigned ipa
├─ Gallery/
│  ├─ NaiwaGalleryApp.swift
│  ├─ ContentView.swift            # 卡片 / 皮肤 / 作品 / 关于 四页
│  ├─ CardDetailView.swift         # 全屏播放，正放 ⇄ 倒放切换
│  ├─ CarReader.swift              # 读 naiwa.car + 系统 LZFSE 解码
│  ├─ Models.swift                 # 29 张卡与中文名对照
│  └─ Resources/                   # 147 MB 素材
│     ├─ naiwa.car                 # 16.7 MB（原名 Assets.car，改名避免被当 asset catalog）
│     ├─ assets_index.json         # 58 条记录：name/w/h/off/clen
│     └─ *.mp4                     # 51 个，HEVC，无音轨
```

## 二、它怎么把图拿出来

`Assets.car` 里的图片不是 PNG，是 **`dmp2` 记录 + `bvx2`（LZFSE）流**：

1. `assets_index.json` 给出每条记录的 `off`（记录起点）和 `clen`（载荷长度）
2. App 取 `car[off+16 ..< off+16+clen]` —— 跳过 16 字节的 `dmp2` 头（magic + flags + w + h + clen）
3. 调 `compression_decode_buffer(COMPRESSION_LZFSE)` 解出裸 **BGRA 预乘 alpha** 像素
4. 交给 `CGImage`（`premultipliedFirst | byteOrder32Little`）直接渲染，不需要反解预乘

**为什么不在电脑上解**：Windows 没有 LZFSE 解码器（npm 那个包要 node-gyp 编译，本机没有 C 工具链），而 **iOS 系统自带**这个解码器，交给设备解最省事也最不容易错。

> 索引里是 58 条，不是 63：4 条载荷为 `\x00\x00\x00\x00`（不是 bvx2 流）和 1 条 `笑力.png` 属另一种编码，无法用 LZFSE 解，已跳过。核心的 29 张卡面 + 10 皮肤 + 15 logo 全在。

## 三、怎么把它变成能装的 ipa（Windows 全程可做）

### 1. 推到 GitHub

```powershell
cd C:\Users\makai\Desktop\naiwa-gallery
git init
git add -A
git commit -m "奶蛙图鉴初版"
git branch -M main
git remote add origin https://github.com/<你的用户名>/naiwa-gallery.git
git push -u origin main
```

仓库约 150 MB（单文件最大 7.3 MB，没超过 GitHub 100 MB 限制）。

### 2. 云编译（免费，不用 Mac）

推上去后，GitHub → 仓库 → **Actions** 页会自动跑 `build-ipa`，约 3–5 分钟。
跑完在 **Artifacts** 里下载 `NaiwaGallery-unsigned-ipa`，解压得到 `NaiwaGallery-unsigned.ipa`。

工作流做三件事：`brew install xcodegen` → `xcodegen generate` → `xcodebuild`（关掉签名）→ 把 `.app` 塞进 `Payload/` 再 zip。

### 3. 注入视频并重打包（必须做，且在签名之前）

仓库里**不含 51 个 mp4**（省掉 130 MB，仓库只剩 16 MB），所以云端编译出来的 ipa 打开卡片会没有视频。拿到 unsigned ipa 后跑一次：

```powershell
cd C:\Users\makai\Desktop\naiwa-gallery
.\tools\pack-ipa.ps1 -IpaPath "C:\Users\makai\Desktop\NaiwaGallery-unsigned.ipa"
```

脚本做五步：解包 → 删掉旧 `_CodeSignature`（若有）→ 往 `Payload/NaiwaGallery.app/` 根目录拷 51 个 mp4 → 校验 → 重新 zip 成 `NaiwaGallery-full.ipa`（147 MB）。

实测跑通一次：注入 51 个 mp4，产出 147.3 MB，zip 内 55 个条目、`Payload` 外无杂项。

> ⚠️ 顺序不能反：**先注入、后签名**。签过名的包再改内容会立刻失效，Sideloadly 会报签名错误。

### 4. 本机签名安装（Windows）

用 **Sideloadly**（免费，支持 Windows）：

1. 装 iTunes（微软商店版）和 Sideloadly
2. iPhone 用数据线连电脑，信任此电脑
3. Sideloadly 里选那个 unsigned ipa，填你的 Apple ID
4. 点 Start，等它签名并安装

免费 Apple ID 的限制：**7 天要重新签一次**，最多同时 3 个自签 App；付费开发者账号（688 元/年）是 1 年。

装完首次打开：设置 → 通用 → VPN与设备管理 → 信任你的开发者证书。

### 5. 想改内容怎么办

- 加/减卡片：改 `Gallery/Models.swift` 里的 `Library.cards`
- 换视频：直接替换 `Gallery/Resources/` 里的 mp4（文件名要和 `id` 对上）
- 重新生成索引：Windows 上跑 `gen_app_index.py`（在逆向工作目录里）

## 四、已知限制

| 项 | 情况 |
|---|---|
| 中文卡名 | 7 个实证（storekit referenceName），22 个是语义推断，界面标了「推断名」 |
| 5 张图缺失 | `笑力` 横幅 + 4 条无名称记录（1741×602、1741×551、332×222×2），编码不是 bvx2 |
| App 图标 | 没做图标，装上显示默认空白图标 |
| 视频方向 | 卡面视频是竖屏 1440×2560 / 1792×3184，iPhone 上按 9:16 容器等比显示 |
| 签名 | unsigned ipa 不能直接装，必须过 Sideloadly/AltStore 这类工具 |

## 五、如果编译报错

可能性最高的两处：

1. **XcodeGen 版本差异**：`brew install xcodegen` 装的是最新版，`project.yml` 里的 `buildPhase: resources` 语法若报错，改成把 `Gallery/Resources` 整个目录手动拖进 Xcode 工程（勾选 "Create folder references"）。
2. **deployment target**：工程设的是 iOS 15.0；若你只想在 iOS 17+ 上用，可以改高，代码里没有低于 15 的 API。
