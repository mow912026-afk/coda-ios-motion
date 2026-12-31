# Coda iOS 定制项目 · 模型交接说明（AGENTS.md）

任何模型（豆包、千问、Codex 等）接手本仓库的 Coda iOS 定制开发前，**先完整读完本文件**。本文件优先级高于你凭通用 SwiftUI 习惯形成的默认写法。

## 1. 仓库性质与精确基线（改错基线 = 白干）

- 本仓库 `mow912026-afk/coda-ios-motion` 是**配方仓库**（存 `.github/workflows/build-ios-v2.yml`、`patches/`、`scripts/`），**不是完整源码树**。
- CI 编译的源码树是这样叠出来的（不可跳步、不可乱序）：
  1. 上游 `Wow-CaiCai/Coda` 固定 commit `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（tar.gz 解压后 `git init -q`）。
  2. 先打 `patches/01-v2-motion.patch`（sha256 `91227f699aa68bebdb6306daf9776f71e0b5a4c811f7ecc299e469402dc7f13b`）。
  3. 再打 12 个带 sha256 强校验的补丁（Build 12 workflow 起含 `FIX10`，顺序与 workflow 一致）：
     - `v2.1-inc`：从历史提交 `9ca0eb3255577ccd85a148a7a433270207996ee1` 的 `patches-v2.1/manifest.txt` 拉 12 个分片拼接（sha256 `b8c421c4…272ee6f`）。
     - `fix-round-1`、`fix-round-2`、`fix-round-3`：同从上述历史提交 `patches-v2.1/` raw 拉取（不在当前分支 `patches/` 目录里！）。
     - `fix-round-4`、`fix-round-5`、`fix-round-7`、`fix-round-7b`、`fix-round-8`、`fix-round-9`、`fix-round-10`：当前分支 `patches/` 内文件。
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
  - **注意两个编号别混**：留档目录/文件名里的 `Build` 是**定制代次**，而 `CFBundleVersion` / `EXPECTED_IOS_BUILD` 是包内 build 号 = `run_number`（Build 12 代次 12、包内 build 号 14；Build 11 代次 11、包内 build 号 13；Build 10 代次 10、包内 build 号 12）。
- Build 12 配方指纹（在 Build 11 基线上叠加 `patches/fix-round-10.patch` 后，`preflight.sh` 与 CI Fetch 步骤实测一致）：
  - `patches/fix-round-10.patch`：47,028 B，sha256 `455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`。
  - 叠加后源码树 `content_digest`：`109c8e31a625d5c87e26a7333a9955f4e59d01b1b910ecf82a70efb04dc80c52`（868 文件）。
  - Build 12 已出包并已装机（包内 `0.1.8 (14)`，触发 commit `071444dcc49e8aca48545c66964c07772a53e02b`，recipe commit `b23e6903074369f9bdd1f9957f11aa8d06681e19`，FIX10 cmp commit `7da1fb1a339a63100d3581390597e06b878ba18b`，CI run `52995318241` / `run_number=14` SUCCESS，2027-01-01 00:25 同 Bundle 覆盖装进「可待因」，`验收.sh` 退出码 0、14 通过/0 失败/0 未验）；实时装机与真机体验状态始终以 Mac `~/Doubao/Coda定制/当前状态.md` 为准（本文件不替代真机装机状态记录）。
- **Build 12 使用 `fix-round-10.patch`；Build 12 触发 CI 后下一个新增量补丁从 `fix-round-11.patch` 起编号**（若 Build 12 CI 编译报错需修正，只可在 Build 12 尚未出成功包前修正重推 `fix-round-10` 并同步更新 `FIX10_SHA`，一旦 Build 12 CI 成功出包，`fix-round-10` 立即冻结），只往上叠加，**绝不重打或修改已出包补丁的内容**。`FIX9_SHA = bc40ecd61a1d35cbf5936ef69dba46202e7a4caebefd9724b64bad22b63c84b6`（`fix-round-9.patch` 固定 34,245 B），`FIX10_SHA = 455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`。

## 2. 出包标准流程（必须按顺序走）

1. **改代码并生成增量 diff**：基于 Build 12 基线树修改（Build 11 基线 + `fix-round-10.patch` 后，指纹 `109c8e31…`；出 Build 13 用新补丁 `fix-round-11.patch`），用 `git diff --no-color --src-prefix=a/ --dst-prefix=b/` 生成标准 unified diff（路径带 `a/`、`b/` 前缀）。
2. **本地预检（不过不准推）**：
   - 新补丁尚未接入 workflow 时：`bash ~/Doubao/Coda定制/工具/preflight.sh <新补丁路径>`（此时远端 `ios-v1-build` workflow 含已接入的旧补丁，会把它作为新增补丁在基线上试打）。**切勿**把已写进 `--repo-root` workflow `FIX<N>` 的补丁再当位置参数传给 `preflight.sh`（那等于在已打补丁的树上重复打第二次，必报 `patch does not apply`）；workflow 已含新补丁时用 `bash ~/Doubao/Coda定制/工具/preflight.sh --recipe-ref <commit>`（不带位置参数）校验远端完整配方。
   - 脚本自动读 workflow 配方校验全部旧补丁 sha256、重建基线、按顺序试打新补丁，并检查：iOS 16 禁用符号、`PlaylistDetailHero.swift` 本体哈希不变、`.styleA` 原行不删、播放页 `squareCoverMode` 不开 `true`；Mac 上额外跑 `swiftc -frontend -parse`。
   - 注意：`swiftc -frontend -parse` **只查语法不查 SDK 类型可用性**（Build 10 曾因它假通过浪费 8 分钟 CI）；iOS 16 类型兼容最终靠 CI 类型检查与禁用符号规则双重把关。
   - 全部 `PREFLIGHT PASS` 才继续；需要临时目录调试才加 `--keep-work`，用完手动删（默认自动清理）。
3. **改 workflow（如需触发新包）**：
   - `FIX10` 已在 Build 12 接入（workflow 当前含 `FIX1`～`FIX10`）。出 Build 13 时照 `FIX10_PATCH` 格式加 `FIX11_PATCH`（变量名正则 `([A-Z0-9]+)_SHA` / `FIX([A-Z0-9]+)_PATCH`，`FIX11` 不要带下划线），并把 `FIX11` 接进 `git apply` 与 `cat ... > full.patch` 及 `RELEASE_NOTES`。
   - `MARKETING_VERSION` 目前写死 `0.1.8`，要升版本（如 `0.1.9`）需显式改这里。`CURRENT_PROJECT_VERSION=${{ github.run_number }}`：**失败跑掉的 CI 也会消耗 `run_number`**（所以 Build 10 是 `(12)` 而非 `(11)`），构建号跳号属正常，验收时以 `~/Doubao/Coda定制/expected.env` 里记录的实际预期值为准。
   - 更新 `RELEASE_NOTES` 文案；触发 CI 靠推不带 `[skip ci]` 的 `ci/*trigger*.txt` 提交。
4. **推送与远端逐字节核对（防手拼 JSON 换行手误）**：
   - 第一步用 GitHub OAuth 连接器 `push_files` 推补丁和 workflow，commit message **必须含 `[skip ci]`**（绝不触发编译）。
   - 第二步立刻运行 `bash scripts/verify-remote.sh <新commit_sha> <本地文件> <仓库路径> [...]`（Mac 本地副本在 `~/Doubao/Coda定制/工具/verify-remote.sh`），从 `raw.githubusercontent.com` 按 commit SHA 拉取并 `cmp` 逐字节比对。**全部 `VERIFY REMOTE PASS` 才准进行第三步**；不一致先查清原因，绝不硬推触发 CI。
   - `push_files` 实战经验（Build 11 踩过）：外层 `owner`/`repo`/`branch`/`message` 先写全；30 KB 以上大补丁偶发在字符串中途截断，半截补丁会产生只含前几行的提交——只要带 `[skip ci]` 就不会触发 CI（GitHub Actions 公开 API 实测零新增 run），但**必须重推完整内容直到 `verify-remote.sh` `cmp` PASS 后**才准推触发提交。
5. **查 CI 结果与永久留档**：
   - 读 `build-status` 分支的 `BUILD_STATUS.md`（raw 拉取）确认 `state: SUCCESS` 与 `run_id`、`commit`、`run_number`（云主机匿名 `api.github.com` 配额仅 60 次/小时，优先读 raw 文件或带 `User-Agent` 的网页）。
   - **release tag `ios-v2.1-dev` 是滚动 `--clobber` 覆盖的**：下一次成功构建会顶掉原链接里的 IPA 和 full.patch！所以编译一成功，**必须立即**下载 IPA、full.patch、`xcodebuild.log` 落到 Mac 固定目录 `~/Doubao/Coda定制/留档/Build<N>/`，配齐 5 件套（IPA、`Coda-iOS-<ver>-Build<N>-full.patch`、`xcodebuild.log.gz`、`SHA256SUMS.txt`、`说明.txt`），跑 `shasum -a 256 -c SHA256SUMS.txt` 复验。Build 9/10 的旧留档在 `new-chat-10` / `new-chat-12` 目录，保留不动（索引见 `~/Doubao/Coda定制/留档/留档索引.md`）。

## 3. 产品与用户红线（用户已拍板，严禁擅自翻案）

- **不改评论区**（用户原话“评论就这样……放着”）；**MV 暂缓不写代码**（MV 调研结论只作备查）；**绝不碰 Mac `/Applications/Coda.app`**（保持 `0.1.7` / `1`）。
- **播放页保留 Build 9 用户真机夸“动效很棒”的整页满版动效**：`NowPlayingView` 的 `NowPlayingMotionCover` 满版铺到状态栏与底边（`.ignoresSafeArea()`），**不能退回 V1 的封面方框内动效**；`squareCoverMode` 默认 `false`（属性定义保留在 `NowPlayingMotionCover.swift` 且默认值必须为 `false`），**播放页与专辑页都不传 `squareCoverMode: true`**（Build 12 起专辑页头部为纯静态内嵌封面，根本不实例化 `NowPlayingMotionCover`）。不擅自改 `NowPlayingView.swift` 与 `NowPlayingMotionCover.swift` 的视觉表现。
- **歌单页不动**：不改 `Sources/Coda/Features/Detail/PlaylistDetailHero.swift`（`PlaylistSearchBar`、`PlaylistDetailHero`、`PlaylistPrimaryActions` 三个 struct 本体都在这一个文件里）。Build 10 去搜索栏只去 `AlbumImmersiveHeader` 手机沉浸页那一处，`legacyAlbumHeader`（旧版/iPad）和歌单页照旧。
- **`.styleA` 原有背景逻辑不动**（专辑页深色延伸走独立新增代码路径）。
- **专辑页形态演进与当前定稿（主人 2026-12-31 真机看过 Build 11 后拍板改静态海报方案，Build 12 起生效；仅限 iPhone `phoneLayout.isEnabled`）**：
  - **历史说明**：Build 10 为「1:1 方框 + `squareCoverMode:true`」，Build 11 改为「满宽 3:4 动效舞台贴顶 `y=0`」。主人用 Build 11 真机后对白底/黑白专辑融色灰底与暗带不满意，并最终在样式图上亲自拍板「背景直接弄成放大版的封面」「这版就差不多了，直接开干吧」。因此 Build 12 的「居中 50% 方封面 + 同心放大原封面模糊整页背景」是**主人亲自拍板的新定稿**，不是退回 Build 10（Build 10 是舞台内动效 `squareCoverMode:true` 且无放大封面整页背景）。后续只有主人明确要求才可再改形态。
  - **Build 12 静态海报定稿形态（iPhone 专辑页）**：
    1. **整页背景（`DetailArtworkBackground.extendedPoster`）**：同心放大原封面模糊延展海报铺满全屏（`AlbumPosterBackgroundEngine` 纯 Swift 浮点数组实现：镜像反射双线性采样、可分离 sRGB 高斯模糊、线性亮度均值混合与 `1.16` 饱和、高光预压缩、smoothstep 包络 + 8×8 网格亮度场局部对比映射到 `target_L`（0.0195～0.0815 线性亮度，白底 Brandy 也自动压成深炭色，白字对比度 ≥12）、`0.42` 幂律柔膝防糊死、亚 LSB 抖动防 OLED 色带）。后台 actor 线程生成并按 URL+屏幕宽高比缓存，海报底部 10% 均色写入 `surface` / `AppPageBackgroundKey` 与窗口底层同色——**没有任何舞台边界，从机制上消灭 Build 11 的暗横带与 `#6F6F6F` 灰底**。海报未就绪时临时用 `palette.immersiveBackground` 深色打底淡入，无灰闪。
    2. **头部版式（`AlbumImmersiveHeader.swift`）**：纯静态，**不持有 `MotionCoverModel`、不发起任何动效查找、不发 `AlbumImmersiveBaseColorKey`**；50% 屏宽居中 1:1 封面（`cornerRadius: 14` 连续圆角 + 柔和投影，顶距 `0.31213*width`）、居中标题（`.system(size: 19.5, weight: .bold)`，**保留 `.appMainTitle()`** 以维持上滑内联导航标题）、纯文字居中歌手行（`canOpenArtist` 时 `Button` → `openDestination(.artist(id))`，保留 `.accessibilityIdentifier("albumHeaderArtist")`）、居中元数据（12pt 白 0.75），下方原样调用 `AlbumImmersiveActionBar`（46pt 玻璃三件套本体不改）与曲目行（曲目歌手/专辑跳转链接、iPad/Mac 纯文本、长按菜单等 Build 11 逻辑一律不动）；头部底部间距 `.padding(.bottom, -Theme.Spacing.small)` 不压曲目。手机页顶部 `ignoresSafeArea` 保留使海报从物理 `y=0` 铺起，左上系统玻璃返回钮原样、无搜索栏、无多余右上角按钮；`legacyAlbumHeader`（iPad/Mac）不动。
    3. **曲目副标题链接与降级规则沿用 Build 11**（`TrackList.swift` 在 Build 12 逐字节未改）：`canOpenArtist` 与 `id==0` 降级、本专辑名普通 Text 防重复压栈等不变；`ReplaceableDestination` 多 push 一层属主人拍板先放着的小边角，不改共享 `Navigation.swift`。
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
  - 选包：点 `2`（左侧 IPA 图标按钮中心，**别点 `3` Change app icon 角标**）打开 `Choose IPA File` → `super+shift+g` → `click` 路径框（`ID: PathTextField`）+ `super+a` + `typeText`（完整 IPA 绝对路径）+ `getState()` 确认路径逐字无误再回车 `Return` → 回到对话框确认目标 IPA 已选中后点 `Open`（`ID: OKButton`）。
  - 核对 IPA：Qt 窗口在后台时截图可能滞后画上一个包名，先 `performSecondaryAction(1, 'Raise')` 再点一下中性文字标签（如 `5` `iDevice:`）强制重绘，确认**画面左栏文件名与 AX `4` 的 Description 完整路径**都是本次新 IPA。注意：底部 `24 text` 的 `IPA file hash: ... 100%` 在点 Start **之前**显示的是上一次装机的残留状态，点 `Start` 后先变 `Obtaining team ID` 等进度，**跑完回到 `IPA file hash: <MD5> 100%` 时显示的才是本次包 MD5**，必须与留档 IPA 的 MD5 一致。
  - `Advanced Options`（AX `21`）保持 Value=`0`（不可勾）；`AutoRefresh`（AX `22`）保持 Value=`1`；`23` 为 `Start`；**别点 `3`（Change app icon）**。文件选择器里 `super+shift+g` 后要 `click` 路径框 + `super+a` + `typeText` + `getState()` 确认再回车，防抢跑粘贴失效。
- **绝对禁区（违反可能毁掉 7 天续签链）**：
  - `~/Library/Caches/sideloadly/` 和 `~/Library/Application Support/sideloadly/` **绝不清空、绝不删任何文件、绝不写入/修改数据库**（`Caches` 下旧 IPA 如 `a21eebe…` 也留着不删）。清理临时文件只清**我们自己 `mktemp` 出来的临时目录和文件**。
  - 真续签库路径是 `~/Library/Application Support/sideloadly/installations.db`（`~/Library/Caches/sideloadly/installations.db` 是 0 字节假文件）。查询**必须只读**：`sqlite3.connect("file:...?mode=ro", uri=True)`，过滤 `deleted_at IS NULL`。查询与输出中**绝不包含 `installation_token`、`enqueue_token`、Apple ID 密码或会话凭据**。
  - 装后有效 Coda 记录应**只有 1 条**，且 `one_off=0`、`last_error` 为空、`failures_count=0`，`stored_files` 的大小/哈希与本次留档 IPA 匹配（Sideloadly 会自动软删/替换旧记录）。
- **装后验收统一跑 `~/Doubao/Coda定制/验收.sh`**：
  - 它会查续签库只读记录、缓存 IPA 与留档一致性、`devicectl` 手机端仅 1 个 Coda 且版本号正确、Mac `/Applications/Coda.app` 未动、Sideloadly GUI 与 daemon 在跑，并复验留档 `SHA256SUMS.txt`。
  - `devicectl` 手机状态实测有 `available (paired)`、`connected`（已连上、隧道建立中）和 `unavailable`。前两种都应直接发 `device info apps` 查询（自动重试，CoreDevice 会自动拉起隧道）；只有重试后仍未拿到真实列表才标 **未验**，拿到真实列表后版本/数量/Bundle ID 不符才判 **失败**。`验收.sh` 退出码：`0`=全过、`1`=有硬失败、`2`=无硬失败但有未验项（退出码 2 不算全过）。手机未连接时**严禁为了补这条检查去重装 App**，等手机在线后重跑补上即可。
- **自动续签前提与既有隐患**：需 Mac 不睡眠 + Sideloadly GUI 与 daemon 都在跑 + 手机同 Wi-Fi 或 USB + Apple ID 会话有效。既有隐患：`option-no-daemon-autorun=1`（Mac 重启后 daemon 自动拉起未实测）。**当前装机 Build 12**（`0.1.8 (14)`）续签库唯一非删除记录为 `id=18`（`ipa_id=18`，`version=0.1.8`，`last_updated=2027-01-01 00:25:54.235878+08:00`，旧 `id=16`/`id=17` 已正常软删；`one_off=0`、`known_ttl=7`、`refresh_at_hours=96`、`last_error=''`、`failures_count=0`），续签缓存包 `781226810e9ec6c5c285aeae496639c6.ipa`（11,700,431 B，MD5 `781226810e9ec6c5c285aeae496639c6`）与 Build 12 留档 IPA 一致；粗算约 **2027-01-05 00:25 CST 开续签窗口、2027-01-08 00:25 CST 到期**（以 daemon 实际刷新为准）。Build 12 装后 `验收.sh` 退出码 0（14 通过 / 0 失败 / 0 未验）。（历史 Build 11 曾为 `id=17`，2026-12-31 21:00 签，已被替换。）

## 5. 多模型（含千问）协作与记忆约定

- **千问定位 = 项目内外援写手，不是另开裸窗口接手项目**：
  - 适合让千问写独立组件/视图代码或审查 Swift diff（用它的代码手感），但必须给它本 `AGENTS.md` + 相关文件在**精确基线树**上的内容，严禁给它上游原版文件直接改完就推。
  - 外部模型产出的代码一律落成 `fix-round-N.patch` 走第 2 节 `preflight.sh` → `[skip ci]` → `verify-remote.sh cmp` → 触发 CI 的统一管道。模型随便换，管道和脚本不变。
- **Mac 固定项目目录**：`~/Doubao/Coda定制/`（不是散落的 `new-chat-XX`）。里面有 `当前状态.md`（每次出包/装机后必须更新）、`expected.env`（`验收.sh` 的版本预期值，装新版本后同步更新）、`规矩与出包检查单.md`、`验收.sh`、`留档/留档索引.md` 和 `工具/`（`preflight.sh`、`verify-remote.sh` 的本地副本）。
- **豆包「项目」**：用户在豆包左侧「项目」中添加 `/Users/wanwan/Doubao/Coda定制` 后，在此项目内开对话（想用千问也在该项目内选模型，不开无上下文裸窗口）。
- **长期记忆省着用**：用户个人记忆配额已满，且 `revise` 会更换 memory_id、不能 `add`。不要把补丁哈希、详细状态写进个人记忆；个人记忆里只保留一句索引（指向 `~/Doubao/Coda定制/当前状态.md` 与仓库 `AGENTS.md`），细节全落在文件里。
- **VM 样板图保留**：云主机 `/home/user/Doubao/chats/38463129334561794/` 下的 4 张 `ICEMAN-专辑页样板图*.png` 是用户定稿依据，清理临时文件时不要删。
