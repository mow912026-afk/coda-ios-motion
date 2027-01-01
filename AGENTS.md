# Coda iOS 定制项目 · 模型交接说明（AGENTS.md）

任何模型（豆包、千问、Codex 等）接手本仓库的 Coda iOS 定制开发前，**先完整读完本文件**。本文件优先级高于你凭通用 SwiftUI 习惯形成的默认写法。

## 1. 仓库性质与精确基线（改错基线 = 白干）

- 本仓库 `mow912026-afk/coda-ios-motion` 是**配方仓库**（存 `.github/workflows/build-ios-v2.yml`、`patches/`、`scripts/`），**不是完整源码树**。
- CI 编译的源码树是这样叠出来的（不可跳步、不可乱序）：
  1. 上游 `Wow-CaiCai/Coda` 固定 commit `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（tar.gz 解压后 `git init -q`）。
  2. 先打 `patches/01-v2-motion.patch`（sha256 `91227f699aa68bebdb6306daf9776f71e0b5a4c811f7ecc299e469402dc7f13b`）。
  3. 再打 13 个带 sha256 强校验的补丁（Build 13 workflow 起含 `FIX11`，顺序与 workflow 一致）：
     - `v2.1-inc`：从历史提交 `9ca0eb3255577ccd85a148a7a433270207996ee1` 的 `patches-v2.1/manifest.txt` 拉 12 个分片拼接（sha256 `b8c421c4…272ee6f`）。
     - `fix-round-1`、`fix-round-2`、`fix-round-3`：同从上述历史提交 `patches-v2.1/` raw 拉取（不在当前分支 `patches/` 目录里！）。
     - `fix-round-4`、`fix-round-5`、`fix-round-7`、`fix-round-7b`、`fix-round-8`、`fix-round-9`、`fix-round-10`、`fix-round-11`：当前分支 `patches/` 内文件。
     - `fix-round-6`：当前分支 `patches/fix-round-6.part-aa` + `part-ab` + `part-ac` 三段拼接。
- **远端 `patches/fix-round-8.patch` 以 31,253 字节版本为准**：sha256 必须是 `cc4016e471603c6ee7f0ee96ca8da5bdaf225c6dc2f46a99db3566ae28b25a37`（与 workflow `FIX8_SHA` 一致）。它比分段间少一空行的版本多一个空行，但 `git apply` 后源码树零差异。**严禁用本地重存或重新格式化的 `fix-round-8.patch` 去覆盖它**（会导致 sha256 不符）。
- Build 10 定稿指纹（`preflight.sh` 输出，用来证明你的本地源码树与线上 CI 编译的 Build 10 完全一致）：
  - 文件数：`868`
  - `content_digest`：`49e0aa938e714783c762ac0e655ae46cdaca5d859910d10efcbac12217c18b32`
  - `git write-tree`：`9e7b8347ffeb0c5574199e38e428e386187b2d09`
  - 对应源码内容 = Build 10 装机版 `0.1.8 (12)`（commit `ed01fac48687c00ae05bb64810f3936f1dd6f686`，CI run `52932851814` / `#12` SUCCESS）。
- Build 11 装机定稿指纹（Build 12 推送时的基线，`preflight.sh` 实测）：
  - 文件数：`868`
  - `content_digest`：`3c5b61389ad6b54602a0c22182618df43af3be78c30f1fa74e1a7a153d51d906`
  - `git write-tree`：`1b617f035deedf24fd12a39a4a2c0c51c4608d7e`
  - 对应源码内容 = Build 11 装机版 `0.1.8 (13)`（专辑页 A 方案，触发 commit `6a028f1d25dc0828d6cd41ef9fc09c9089cf5005`，CI run `52965804533` / `run_number=13` SUCCESS）。
  - **注意两个编号别混**：留档目录/文件名里的 `Build` 是**定制代次**，而 `CFBundleVersion` / `EXPECTED_IOS_BUILD` 是包内 build 号 = `run_number`（Build 12 代次 12、包内 build 号 14；Build 11 代次 11、包内 build 号 13；Build 10 代次 10、包内 build 号 12；Build 14 代次 14、包内 build 号 17）。
- Build 12 配方指纹（在 Build 11 基线上叠加 `patches/fix-round-10.patch` 后，`preflight.sh` 与 CI Fetch 步骤实测一致）：
  - `patches/fix-round-10.patch`：47,028 B，sha256 `455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`。
  - 叠加后源码树 `content_digest`：`109c8e31a625d5c87e26a7333a9955f4e59d01b1b910ecf82a70efb04dc80c52`（868 文件）。
  - Build 12 已出包并已装机（包内 `0.1.8 (14)`，触发 commit `071444dcc49e8aca48545c66964c07772a53e02b`，recipe commit `b23e6903074369f9bdd1f9957f11aa8d06681e19`，FIX10 cmp commit `7da1fb1a339a63100d3581390597e06b878ba18b`，CI run `52995318241` / `run_number=14` SUCCESS，2027-01-01 00:25 同 Bundle 覆盖装进「可待因」，`验收.sh` 退出码 0、14 通过/0 失败/0 未验）；实时装机与真机体验状态始终以 Mac `~/Doubao/Coda定制/当前状态.md` 为准（本文件不替代真机装机状态记录）。
- Build 13 配方（在 Build 12 基线 `109c8e31…` 上叠加 `patches/fix-round-11.patch` 后）：
  - `patches/fix-round-11.patch`：17,134 B，sha256 `6ffb084af0271fc701793efa0991ad22dc272dc7e02142fc85415dcff65f2993`（git blob `96d23cf6fe1cc050e5e8db3f7e8f0c0d114d236a`）。仅改 `DetailArtworkBackground.swift` 中 `AlbumPosterBackgroundEngine.render` 内部（该文件 blob `38d5f9c…` → `95b6aa7…`）。
  - Build 13 已出包并已装机（包内 `0.1.8 (15)`，触发 commit `ba606c8758723294d38fd9db45409e041a1a1bf9`，recipe commit `1cdef928e7cfecfdc4885ccac25a058af322328d`，CI run `53006048239` / `run_number=15` `SUCCESS (V2.1)`，2027-01-01 01:31 同 Bundle 覆盖装进「可待因」，`验收.sh` 退出码 0、14 通过/0 失败/0 未验）；实时装机与真机体验状态始终以 Mac `~/Doubao/Coda定制/当前状态.md` 为准。
- Build 14 代次＝包1「AM iOS26 版式 + 静态全出血放大背景」，出包代次为 **Build 17**（包内 `0.1.8 (17)`，run_number=17；run #16 曾 FAILURE 消耗一个号）。配方＝Build 13 基线再叠 `patches/fix-round-12.patch`（30,391 B，sha256 `d421dd35d0d3f9fca92d18d76fad1b45a9844b2d3cc2ae94165db7f9e5871eab`）＋`patches/fix-round-12b.patch`（3,130 B，sha256 `0b366e2777e88b2e017c8c7efcd487698ed2045ec5ac081d2933455bd90417e7`）。workflow 已含 `FIX12`/`FIX12B`。preflight 重建 digest：+12=`74195423…`、+12b=`53555bb5…`（与本地 `Build14工作/tree` 一致）。触发 commit `922295d9472f813e6e022f4332413fc76867b68d`，CI run `53111405205` / run#17 SUCCESS；2027-01-01 16:26 同 Bundle 覆盖装进「可待因」（续签库 id=23），`验收.sh` 16:31 退出码 0、14 通过/0 失败/0 未验。留档 `留档/Build17/`（五件套）＋`留档/Build14/`（两份增量补丁）。**包1 真机视觉观感待主人点头；包2（B 呼吸/慢域扭曲＋AM 动态封面）排其后。**
- **Build 13 的 `fix-round-11.patch`、Build 14 的 `fix-round-12.patch`/`fix-round-12b.patch` 均已冻结；下一个新增量补丁从 `fix-round-13.patch` 起编号**（接在 `FIX12B` 后并在 workflow 照格式加 `FIX13`、变量名不带下划线，同时加进 sha256 校验串、`git apply`、`cat > full.patch` 与 `RELEASE_NOTES`）。只往上叠加，**绝不重打或修改已出包补丁的内容**。`FIX10_SHA = 455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`，`FIX11_SHA = 6ffb084af0271fc701793efa0991ad22dc272dc7e02142fc85415dcff65f2993`，`FIX12_SHA = d421dd35d0d3f9fca92d18d76fad1b45a9844b2d3cc2ae94165db7f9e5871eab`，`FIX12B_SHA = 0b366e2777e88b2e017c8c7efcd487698ed2045ec5ac081d2933455bd90417e7`（更早哈希见 workflow 顶部常量，均未动）。

## 2. 出包标准流程（必须按顺序走）

1. **改代码并生成增量 diff**：基于 Build 14 基线树修改（`Build14工作/tree` = Build 13 基线 + `fix-round-12.patch` + `fix-round-12b.patch`；出下一包用新补丁 `fix-round-13.patch`），用 `git diff --no-color --src-prefix=a/ --dst-prefix=b/` 生成标准 unified diff（路径带 `a/`、`b/` 前缀）。
2. **本地预检（不过不准推）**：
   - 新补丁尚未接入 workflow 时：`bash ~/Doubao/Coda定制/工具/preflight.sh <新补丁路径>`（此时远端 `ios-v1-build` workflow 含已接入的旧补丁，会把它作为新增补丁在基线上试打）。**切勿**把已写进 `--repo-root` workflow `FIX<N>` 的补丁再当位置参数传给 `preflight.sh`（那等于在已打补丁的树上重复打第二次，必报 `patch does not apply`）；workflow 已含新补丁时用 `bash ~/Doubao/Coda定制/工具/preflight.sh --recipe-ref <commit>`（不带位置参数）校验远端完整配方。
   - 脚本自动读 workflow 配方校验全部旧补丁 sha256、重建基线、按顺序试打新补丁，并检查：iOS 16 禁用符号、`PlaylistDetailHero.swift` 本体哈希不变、`.styleA` 原行不删、播放页 `squareCoverMode` 不开 `true`；Mac 上额外跑 `swiftc -frontend -parse`。
   - 注意：`swiftc -frontend -parse` **只查语法不查 SDK 类型可用性**（Build 10 曾因它假通过浪费 8 分钟 CI）；iOS 16 类型兼容最终靠 CI 类型检查与禁用符号规则双重把关。
   - 全部 `PREFLIGHT PASS` 才继续；需要临时目录调试才加 `--keep-work`，用完手动删（默认自动清理）。
3. **改 workflow（如需触发新包）**：
   - `FIX12`/`FIX12B` 已在 Build 17 接入（workflow 当前含 `FIX1`～`FIX12B`）。出下一包时照 `FIX12_PATCH` 格式加 `FIX13_PATCH`（变量名正则 `([A-Z0-9]+)_SHA` / `FIX([A-Z0-9]+)_PATCH`，`FIX13` 不要带下划线），并把 `FIX13` 接进 sha256 校验串、`git apply`、`cat ... > full.patch` 及 `RELEASE_NOTES`。
   - `MARKETING_VERSION` 目前写死 `0.1.8`，要升版本（如 `0.1.9`）需显式改这里。`CURRENT_PROJECT_VERSION=${{ github.run_number }}`：**失败跑掉的 CI 也会消耗 `run_number`**（所以 Build 10 是 `(12)` 而非 `(11)`、Build 14 代次是 `(17)` 而非 `(16)`），构建号跳号属正常，验收时以 `~/Doubao/Coda定制/expected.env` 里记录的实际预期值为准。
   - 更新 `RELEASE_NOTES` 文案；触发 CI 靠推不带 `[skip ci]` 的 `ci/*trigger*.txt` 提交。
4. **推送与远端逐字节核对（防手拼 JSON 换行手误）**：
   - 第一步用 GitHub OAuth 连接器 `push_files` 推补丁和 workflow，commit message **必须含 `[skip ci]`**（绝不触发编译）。
   - 第二步立刻运行 `bash scripts/verify-remote.sh <新commit_sha> <本地文件> <仓库路径> [...]`（Mac 本地副本在 `~/Doubao/Coda定制/工具/verify-remote.sh`），从 `raw.githubusercontent.com` 按 commit SHA 拉取并 `cmp` 逐字节比对。**全部 `VERIFY REMOTE PASS` 才准进行第三步**；不一致先查清原因，绝不硬推触发 CI。
   - `push_files` 实战经验（Build 11 踩过）：外层 `owner`/`repo`/`branch`/`message` 先写全；30 KB 以上大补丁偶发在字符串中途截断，半截补丁会产生只含前几行的提交——只要带 `[skip ci]` 就不会触发 CI（GitHub Actions 公开 API 实测零新增 run），但**必须重推完整内容直到 `verify-remote.sh` `cmp` PASS 后**才准推触发提交。
5. **查 CI 结果与永久留档**：
   - 读 `build-status` 分支的 `BUILD_STATUS.md` 确认 `state: SUCCESS` 与 `run_id`、`commit`、`run_number`。**防坑**：按分支名拉 `raw.githubusercontent.com/.../build-status/BUILD_STATUS.md` 有 **5 分钟 CDN 缓存**（会拿到十几分钟前的旧 RUNNING），且匿名 `api.github.com` 每 IP 仅 60 次/小时易限流——先用 OAuth `list_commits`（`sha="build-status"`, `since=<UTC时间>`）查最新提交 SHA，再用 `curl https://raw.githubusercontent.com/<owner>/<repo>/<commit_sha>/BUILD_STATUS.md` 按**不可变 commit SHA** 拉取并本地 `sed` 截取前 8 行（不要把 38KB 全文读进上下文）。
   - **release tag `ios-v2.1-dev` 是滚动 `--clobber` 覆盖的**：下一次成功构建会顶掉原链接里的 IPA 和 full.patch！所以编译一成功，**必须立即**下载 IPA、full.patch、`xcodebuild.log` 落到 Mac 固定目录 `~/Doubao/Coda定制/留档/Build<N>/`，配齐 5 件套（IPA、`Coda-iOS-<ver>-Build<N>-full.patch`、`xcodebuild.log.gz`、`SHA256SUMS.txt`、`说明.txt`），跑 `shasum -a 256 -c SHA256SUMS.txt` 复验。Build 9/10 的旧留档在 `new-chat-10` / `new-chat-12` 目录，保留不动（索引见 `~/Doubao/Coda定制/留档/留档索引.md`）。

## 3. 产品与用户红线（用户已拍板，严禁擅自翻案）

- **不改评论区**（用户原话“评论就这样……放着”）；**MV 暂缓不写代码**（MV 调研结论只作备查）；**绝不碰 Mac `/Applications/Coda.app`**（保持 `0.1.7` / `1`）。
- **播放页保留 Build 9 用户真机夸“动效很棒”的整页满版动效**：`NowPlayingView` 的 `NowPlayingMotionCover` 满版铺到状态栏与底边（`.ignoresSafeArea()`），**不能退回 V1 的封面方框内动效**；`squareCoverMode` 默认 `false`（属性定义保留在 `NowPlayingMotionCover.swift` 且默认值必须为 `false`），**播放页与专辑页都不传 `squareCoverMode: true`**（Build 12 起专辑页头部为纯静态内嵌封面，根本不实例化 `NowPlayingMotionCover`）。不擅自改 `NowPlayingView.swift` 与 `NowPlayingMotionCover.swift` 的视觉表现。
- **歌单页不动**：不改 `Sources/Coda/Features/Detail/PlaylistDetailHero.swift`（`PlaylistSearchBar`、`PlaylistDetailHero`、`PlaylistPrimaryActions` 三个 struct 本体都在这一个文件里）。Build 10 去搜索栏只去 `AlbumImmersiveHeader` 手机沉浸页那一处，`legacyAlbumHeader`（旧版/iPad）和歌单页照旧。
- **`.styleA` 原有背景逻辑不动**（专辑页深色延伸走独立新增代码路径）。
- **专辑页形态演进与当前定稿（主人 2026-12-31 真机看过 Build 11 后拍板改静态海报方案，Build 12 起生效；仅限 iPhone `phoneLayout.isEnabled`）**：
  - **历史说明**：Build 10 为「1:1 方框 + `squareCoverMode:true`」，Build 11 改为「满宽 3:4 动效舞台贴顶 `y=0`」。主人用 Build 11 真机后对白底/黑白专辑融色灰底与暗带不满意，并最终在样式图上亲自拍板「背景直接弄成放大版的封面」「这版就差不多了，直接开干吧」。因此 Build 12 的「居中 50% 方封面 + 同心放大原封面模糊整页背景」是**主人亲自拍板的新定稿**，不是退回 Build 10（Build 10 是舞台内动效 `squareCoverMode:true` 且无放大封面整页背景）。后续只有主人明确要求才可再改形态。
  - **Build 13 静态海报去横杠定稿形态（iPhone 专辑页；版式同 Build 12，背景引擎 `render` 在 Build 13 修正）**：
    1. **整页背景（`DetailArtworkBackground.extendedPoster`）**：同心放大原封面模糊延展海报铺满全屏（`AlbumPosterBackgroundEngine` 纯 Swift 浮点数组实现：镜像反射双线性采样、可分离 sRGB 高斯模糊 `sigmaX=0.110w, sigmaY=0.135w`、网格亮度场模糊 `0.16*gw` 与局部对比幂 `0.62`、软膝 `0.68*lcap` 指数 `0.42`、**自适应灰区借色**（低饱和灰/黑铁丝网像素向封面主色方向借色 `localW` 趋近 0.92，鲜艳区保原色，`1.28` 饱和、`1/(1+3.1*l0)` 亮度压缩）、**平滑亮度包络 `lTop=0.028, lMid=0.064, lBot=0.033`**（smoothstep 过渡，无陡降平台，无 `capDip`/`hGaussX` 人工亮度坑）、亚 LSB 抖动防 OLED 色带）。Build 12 曾因模糊偏小、`targetL` 陡降与 `capDip` 亮度坑，在 GloRilla 等封面把人物腰胯黑铁丝网放大成中段灰棕横带，Build 13 专为此修掉。**严禁退回 V2/V3 全局混色土橄榄方案（主人否决过洗掉红绿的色调）**。后台 actor 生成并按 URL+屏幕宽高比缓存，海报底部 10% 均色写入 `surface` / `AppPageBackgroundKey` 与窗口底层同色；海报未就绪时临时用 `palette.immersiveBackground` 深色打底淡入。
    2. **头部版式（`AlbumImmersiveHeader.swift`）**：纯静态，**不持有 `MotionCoverModel`、不发起任何动效查找、不发 `AlbumImmersiveBaseColorKey`**；50% 屏宽居中 1:1 封面（`cornerRadius: 14` 连续圆角 + 柔和投影，顶距 `0.31213*width`）、居中标题（`.system(size: 19.5, weight: .bold)`，**保留 `.appMainTitle()`** 以维持上滑内联导航标题）、纯文字居中歌手行（`canOpenArtist` 时 `Button` → `openDestination(.artist(id))`，保留 `.accessibilityIdentifier("albumHeaderArtist")`）、居中元数据（12pt 白 0.75），下方原样调用 `AlbumImmersiveActionBar`（46pt 玻璃三件套本体不改）与曲目行（曲目歌手/专辑跳转链接、iPad/Mac 纯文本、长按菜单等 Build 11 逻辑一律不动）；头部底部间距 `.padding(.bottom, -Theme.Spacing.small)` 不压曲目。手机页顶部 `ignoresSafeArea` 保留使海报从物理 `y=0` 铺起，左上系统玻璃返回钮原样、无搜索栏、无多余右上角按钮；`legacyAlbumHeader`（iPad/Mac）不动。
    3. **曲目副标题链接与降级规则沿用 Build 11**（`TrackList.swift` 在 Build 12 逐字节未改）：`canOpenArtist` 与 `id==0` 降级、本专辑名普通 Text 防重复压栈等不变；`ReplaceableDestination` 多 push 一层属主人拍板先放着的小边角，不改共享 `Navigation.swift`。
  - **Build 17（包1）起专辑页/歌单页改用主人新拍板的 AM iOS26 版式**（全出血头图＋压底居中标题/歌手/元数据＋悬浮玻璃返回/分享…＋玻璃 shuffle/白播放/收藏＋纯序号无缩略图列表＋悬浮迷你底栏左歌词右搜索＋详情页隐藏标签栏；歌单＝去心单封面全出血＋标题旁小玻璃心徽章），取代 Build 12/13 的居中方封面静态海报版式；背景仍为放大封面（静态全出血），包2 再加 B 呼吸/慢域扭曲与 AM 动态封面。新增 `AlbumAMHeader.swift`、`TrackList.swift` 加 `amDetailRows` 环境开关；**播放页满版动效与 `squareCoverMode:false` 红线不变**；歌单三件套本体 `PlaylistDetailHero.swift` 仍不改。
- **视觉禁忌（用户明确否决，严禁再出现）**：`#433131` 棕红/暖棕底、`#383838` 平涂中灰、写死白底黑字胶囊或珍珠银白胶囊、封面上方色块/大留白、专辑页页外整页动效；严禁擅自在播放页开启 `squareCoverMode: true`；专辑页未经主人同意不得改回 Build 10/11 旧版式。
- **iOS 16 兼容底线**（`MinimumOSVersion=16.0`，编译 `arm64-apple-ios16.0`，Xcode 26.3）：
  - 禁裸写类型名 `ToolbarBackgroundVisibility`（改用 `.toolbarBackground(cond ? .hidden : .automatic, for: .navigationBar)` 前导点重载；同理 `.toolbarBackground` 等修饰符参数尽量用前导点）。
  - 禁 `ContentUnavailableView`（iOS 17+）、`@Observable`（iOS 17+）。
  - `.onChange(of:)` 用 iOS 16 单参写法 `{ newValue in ... }`，不写 0 参或双参闭包（那是 iOS 17+）。
  - 用任何 iOS 17/18+ 新 API 前必须确认 `#available` 隔离且主路径在 iOS 16 不触发；但本项目主部署线按 iOS 16 可用写最稳。

## 4. Sideloadly 装机、续签与数据安全红线（在 Mac 上操作时）

- **装机必须走 Sideloadly GUI**（`/Applications/Sideloadly.app`，`io.sideloadly.sideloadly`）签名安装，**不可改用其他签名工具/命令行侧载**，否则不会写入 Sideloadly 自动续签库（`sideloadly-daemon` 只认它自己签的库记录），7 天后必掉签。
- **保数据同 Bundle 覆盖**：Bundle 固定 `wow.caicai.coda.KS6T3K35U8`，团队 `KS6T3K35U8`，覆盖安装进手机「可待因」（iPhone 16，CoreDevice UUID `633DAE83-C512-5964-9A48-08B1EDA52B25`，UDID `00008140-000E29DC0AA2801C`）。**绝不先删手机 App 再装**（保数据），也**不另装第二个 Coda 副本**。
- **GUI 操作检查单**：
  - 选中设备必须显示「可待因」（核对连接状态 USB 或 Wi-Fi 在线，别装到别的设备）。
  - 选设备：若刚打开窗口 `iDevice` 下拉看着空白，点 `8` 下拉即刷新出 `可待因 (...) <UDID> @USB`（或 Wi-Fi），确认 UDID 为 `00008140-000E29DC0AA2801C` 且 `Start` 变可点。
  - 选包：点 `2`（左侧 IPA 图标按钮中心，**别点 `3` Change app icon 角标**）打开 `Choose IPA File` → `super+shift+g` → 用 `setValue` 直接给 `PathTextField`（`ID: PathTextField`）设完整 IPA 绝对路径（Build 13 实测 `paste()` 在该 sheet 可能不生效，`setValue` 一次即准）+ `getState()` 确认 Value 逐字无误再回车 `Return` → 回到对话框确认目标 IPA 已选中后点 `Open`（`ID: OKButton`）。**若 Mac 上有其他豆包会话也在用桌面/Sideloadly**（CU 报 `BUSY: Another agent owns CU operation rights` 或句柄 `Unknown CU app handle`）：`BUSY` 时等 30–60 秒重试，句柄失效时重新 `gcu.getApp` 绑定；在对方空闲间隙一次性完成核对与 Start，最终以只读库/缓存 MD5/`devicectl` 硬指标验收，不与对方 App 交叉点 Start。
  - 核对 IPA：Qt 窗口在后台时截图可能滞后画上一个包名，先 `performSecondaryAction(1, 'Raise')` 再点一下中性文字标签（如 `5` `iDevice:`）强制重绘，确认**画面左栏文件名与 AX `4` 的 Description 完整路径**都是本次新 IPA。注意：底部 `24 text` 的 `IPA file hash: ... 100%` 在点 Start **之前**显示的是上一次装机的残留状态，点 `Start` 后先变 `Obtaining team ID` 等进度，**跑完回到 `IPA file hash: <MD5> 100%` 时显示的才是本次包 MD5**，必须与留档 IPA 的 MD5 一致。
  - `Advanced Options`（按 Description `Advanced Options` 认，AX 序号通常为 `22`）保持 Value=`0`（不可勾）；`AutoRefresh`（按 Description `AutoRefresh` 认，AX 序号通常为 `23`）保持 Value=`1`；`Start` 按按钮文字认（通常为 `24`）；**别点 `Change app icon` 角标**。文件选择器里 `super+shift+g` 后优先 `setValue` 给 `PathTextField` 并 `getState()` 核对再回车，防 `paste` 不生效。
- **绝对禁区（违反可能毁掉 7 天续签链）**：
  - `~/Library/Caches/sideloadly/` 和 `~/Library/Application Support/sideloadly/` **绝不清空、绝不删任何文件、绝不写入/修改数据库**（`Caches` 下旧 IPA 如 `a21eebe…` 也留着不删）。清理临时文件只清**我们自己 `mktemp` 出来的临时目录和文件**。
  - 真续签库路径是 `~/Library/Application Support/sideloadly/installations.db`（`~/Library/Caches/sideloadly/installations.db` 是 0 字节假文件）。查询**必须只读**：`sqlite3.connect("file:...?mode=ro", uri=True)`，过滤 `deleted_at IS NULL`。查询与输出中**绝不包含 `installation_token`、`enqueue_token`、Apple ID 密码或会话凭据**。
  - 装后有效 Coda 记录应**只有 1 条**，且 `one_off=0`、`last_error` 为空、`failures_count` 为 `0`，`stored_files` 的大小/哈希与本次留档 IPA 匹配（Sideloadly 会自动软删/替换旧记录）。
- **装后验收统一跑 `~/Doubao/Coda定制/验收.sh`**：
  - 它会查续签库只读记录、缓存 IPA 与留档一致性、`devicectl` 手机端仅 1 个 Coda 且版本号正确、Mac `/Applications/Coda.app` 未动、Sideloadly GUI 与 daemon 在跑，并复验留档 `SHA256SUMS.txt`。
  - `devicectl` 手机状态实测有 `available (paired)`、`connected`（已连上、隧道建立中）和 `unavailable`。前两种都应直接发 `device info apps` 查询（自动重试，CoreDevice 会自动拉起隧道）；只有重试后仍未拿到真实列表才标 **未验**，拿到真实列表后版本/数量/Bundle ID 不符才判 **失败**。`验收.sh` 退出码：`0`=全过、`1`=有硬失败、`2`=无硬失败但有未验项（退出码 2 不算全过）。手机未连接时**严禁为了补这条检查去重装 App**，等手机在线后重跑补上即可。
- **自动续签前提与既有隐患**：需 Mac 不睡眠 + Sideloadly GUI 与 daemon 都在跑 + 手机同 Wi-Fi 或 USB + Apple ID 会话有效。既有隐患：`option-no-daemon-autorun=1`（Mac 重启后 daemon 自动拉起未实测）。**当前装机 Build 17**（`0.1.8 (17)`）续签库唯一非删除 Coda 记录为 `id=23`（`version=0.1.8`，`last_updated=2027-01-01 16:26:34.581528+08:00`，旧 Coda 记录已正常替换；`one_off=0`、`known_ttl=7`、`refresh_at_hours=96`、`last_error=''`、`failures_count=0`），续签缓存包 `6a9b2269756fd5a55465637cebb12504.ipa`（11,760,661 B，MD5 `6a9b2269756fd5a55465637cebb12504`）与 Build 17 留档 IPA 一致；粗算约 **2027-01-05 16:26 CST 开续签窗口、2027-01-08 16:26 CST 到期**（以 daemon 实际刷新为准）。Build 17 装后 `验收.sh` 退出码 0（14 通过 / 0 失败 / 0 未验）。（历史 Build 13 曾为 `id=20`、Build 12 曾为 `id=18`，已被替换。）

## 5. 多模型（含千问）协作与记忆约定

- **千问定位 = 项目内外援写手，不是另开裸窗口接手项目**：
  - 适合让千问写独立组件/视图代码或审查 Swift diff（用它的代码手感），但必须给它本 `AGENTS.md` + 相关文件在**精确基线树**上的内容，严禁给它上游原版文件直接改完就推。
  - 外部模型产出的代码一律落成 `fix-round-N.patch` 走第 2 节 `preflight.sh` → `[skip ci]` → `verify-remote.sh cmp` → 触发 CI 的统一管道。模型随便换，管道和脚本不变。
- **Mac 固定项目目录**：`~/Doubao/Coda定制/`（不是散落的 `new-chat-XX`）。里面有 `当前状态.md`（每次出包/装机后必须更新）、`expected.env`（`验收.sh` 的版本预期值，装新版本后同步更新）、`规矩与出包检查单.md`、`验收.sh`、`留档/留档索引.md` 和 `工具/`（`preflight.sh`、`verify-remote.sh` 的本地副本）。
- **豆包「项目」**：用户在豆包左侧「项目」中添加 `/Users/wanwan/Doubao/Coda定制` 后，在此项目内开对话（想用千问也在该项目内选模型，不开无上下文裸窗口）。
- **长期记忆省着用**：用户个人记忆配额已满，且 `revise` 会更换 memory_id、不能 `add`。不要把补丁哈希、详细状态写进个人记忆；个人记忆里只保留一句索引（指向 `~/Doubao/Coda定制/当前状态.md` 与仓库 `AGENTS.md`），细节全落在文件里。
- **VM 样板图保留**：云主机 `/home/user/Doubao/chats/38463129334561794/` 下的 4 张 `ICEMAN-专辑页样板图*.png` 是用户定稿依据，清理临时文件时不要删。
