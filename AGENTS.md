# Coda iOS 定制项目 · 模型交接说明（AGENTS.md）

任何模型（豆包、千问、Codex 等）接手本仓库的 Coda iOS 定制开发前，**先完整读完本文件**。本文件优先级高于你凭通用 SwiftUI 习惯形成的默认写法。

> **⚠️ 最新状态（2027-01-01 20:30，覆盖下文一切代次/基线说明）：去浮空光晕包 Build20 = `0.1.8 (5)` 已出包、已装机、验收全过**（分支 `ios-v3-clean`，配方 `.github/workflows/build-ios-v3.yml` + `patches/clean-01-am-detail.patch` + `patches/clean-02-am-detail-fix.patch` + `patches/clean-03-am-seam.patch` + `patches/clean-04-glow-settle.patch`，CI run #5 / run_id `53136007436` SUCCESS）。2027-01-01 20:22 Sideloadly 同 Bundle 保数据覆盖进「可待因」（续签库 id=27），`验收.sh` 20:26 退出码 0（13 通过 / 0 失败 / 0 未验 / 1 提醒＝last_updated 微秒位数解析，无害）。**本轮只去「封面往下滑后浮在列表上的一团色彩光晕」（主人拍板「好」＝删光晕＋滚后沉降）：删固定屏幕坐标的 `breathingGlow`＋滚过头图后背景按进度向封面同源平均色沉降（scroll=0 零作用、clean-03 的缝不动）；其余视觉一律未碰。clean-03 消缝已获主人「这版很棒」。主人真机看滚后光晕待反馈。** 配方细节见下文「v3 干净重基配方」。
>
> **决策由来（2027-01-01 16:45）**：包1 Build17 被主人真机推翻（旧 Build13 覆盖层与新 AM 元素叠加→按钮/UI 重叠，观感不足 50%）。主人令干净重基：基线＝纯上游 `1e8deb6`（0.1.7 (102)），不叠 Build13 full.patch、不复用 `Build14工作/tree`，旧 `fix-round-N` 链在干净重基下作废；好引擎（放大封面背景引擎、AM 动效管线 `MotionCoverStore` 本就在上游）作为干净新组件重加，旧沉浸头图/封面流/旧迷你条覆盖层一律不带；播放页满屏动效＝上游原版自带，天然保留未动。详见 Mac `~/Doubao/Coda定制/当前状态.md`。红线不变。**

## 1. 仓库性质与精确基线（改错基线 = 白干）

- 本仓库 `mow912026-afk/coda-ios-motion` 是**配方仓库**（存 `.github/workflows/build-ios-v2.yml`、`patches/`、`scripts/`），**不是完整源码树**。
- **当前有效配方＝v3 干净重基（分支 `ios-v3-clean`），不是下面这套 v2 叠补丁链**；下面「CI 编译的源码树是这样叠出来的」与各 Build 10～14 指纹仅作历史备查，**不要再照它出包**。v3 细节：
  - 基线＝纯上游 `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（857 文件，`content_digest = 1eb870c6ee7f465c289da81b697c2ec01a9f677338e56ac182ad4bc6c7b90a00`），**不叠** `01-v2-motion.patch` 与任何 `fix-round-N`。
  - 补丁四段（远端 `patches/`，均已 verify-remote 逐字节 PASS）：
    - `clean-01-am-detail.patch` ＝ `clean-01-am-detail.part-aa|ab|ac|ad` 四段拼接（68,164 B / 1,539 行，sha256 `512777ab9b95d9f4f2bca86d04ae843a83255a462b1dc00793d4f9cf4ee22b6c`）。3 新增：`Sources/Coda/Features/Detail/AMDetailBackdrop.swift`（B 呼吸背景引擎 `AMCoverBackdropEngine.render` ＋ `actor AMCoverBackdropProvider` ＋ `AMBreathingBackdrop`）、`AMDetailHeroMedia.swift`（静音循环 mp4 / 静态兜底 ＋ 慢缩放）、`AMDetailPage.swift`（`AMDetailChrome` token、`openSearchTab` 环境键、`AMWindowInsets`、`AMDetailPage<More, Rows>` 外框）；4 修改：`AlbumDetailView.swift`、`PlaylistDetailView.swift`（`@ViewBuilder` 路由 phone 走 `amContent`）、`IOSMainWindow.swift`（`amChrome.isActive` 时不挂封面流/横屏条、关 `MiniPlayerAccessoryModifier`、隐藏标签栏、注入 `openSearchTab`）、`Shared/TrackList.swift`（`amDetailRows` 环境键、纯序号无缩略图、行尾「…」菜单）。**iPhone 实际走 `IOSMainWindow`（被推翻的 Build14 只改 `MainWindow.swift`，所以必须落在这条路径）。**
    - `clean-02-am-detail-fix.patch`（2,611 B / 49 行，sha256 `7ed2709d3d06ace435722c140768102aea37d0d3c69d0cab9680037c81832add`）：泛型视图里不能放 static stored properties（CI run #1 报 `AMDetailPage.swift:80/82: static stored properties not supported in generic types`），改文件级 `private enum AMDetailMetrics { static let scrollSpace = "am.detail.scroll"; static let bottomBarHeight: CGFloat = 64 }`，3 处 `Self.` → `AMDetailMetrics.`。
    - `clean-03-am-seam.patch`（21,030 B / 400 行，sha256 `a44cadb8deceb5ec7a19eb61c7d61e2995984ef18952277e590192cee7d0055f`，推送 commit `226c0fff88834117b74ef2ee1c95809511fa6dd3`）：**只消「巨缝」**，3 文件。① `AMDetailBackdrop.swift`：`heroRatio` 1.08→1.42、新增 `titleTopRatio=1.06`／`heroFadeStart=0.62`；`zoomSide` 1.9→1.0、`topY=0`（背景与头图同几何顶对齐）；采样改 clamp 向下延展（删 `reflectSampleIndex` 镜像反射）；**删除借色与亮度包络/网格亮度场**（缝下平涂暗带的根因），只轻微提饱和 1.12＋头图底边以下向页底 gentle 压暗 0.30；`AMBreathingBackdrop` 加 `zoom` 参数、删自带呼吸 scaleEffect。② `AMDetailHeroMedia.swift`：删自带 `zoomed`/`startZoom`/scaleEffect。③ `AMDetailPage.swift`：页面持 `zoomed`（1.02→1.07、15s 往返、**顶锚**）同施头图与背景；ScrollView 内容改 `ZStack(top){头图层; 内容VStack}`，标题块顶边＝页宽×1.06、操作排随后（都压在渐变上）；头图加 `.mask`（62% 起渐隐到全透明）；黑 scrim（clear→黑0.28→黑0.72）删、只留 clear→黑0.22 且一起被遮罩渐隐；粘性顶栏阈值改 `titleTop-60`。**缝的根因备忘**：旧头图＝页宽×1.08 硬裁切矩形＋缝下背景被亮度包络/借色压成平涂暗带＋黑 scrim 暗带；AM＝无硬底边、封面铺到操作排后、底边长渐变融同源同几何模糊背景。
    - `clean-04-glow-settle.patch`（7,760 B / 141 行，sha256 `82f4cd4935020ff8f9775b7c111b63109069fa91599b6aba701a1d6991eb6125`，推送 commit `05bdfbd0814689eecedb3c3dd1fee954802fcefa`）：**只去「滚后浮空光晕团」**，2 文件。① `AMDetailBackdrop.swift`：`AMBackdropResult` 加 `meanColor`（整张渲染输出像素均值）；`render` 返回三元组含 mean；provider 传 meanColor；**删 `breathingGlow` 函数与其 overlay**（固定屏幕坐标 center y≈0.62±0.14 的径向白光 screen 叠加，不随内容滚，封面滚走后浮在列表中部成软边光斑）；`AMBreathingBackdrop` 加 `settle` 参数，在变体层之上叠 `result.meanColor.opacity(settle*0.85)` 全屏同色层（留 15% 模糊纹理、不死平）。② `AMDetailPage.swift`：由 `-scrollOffset` 相对 heroHeight 算 settle（0.55×起、1.05×满、smoothstep）传入；scroll=0 时为 0、缝不受影响。**团的根因备忘**：光晕固定屏幕坐标＋背景删包络后仍留封面大色块，静止时被不透明头图盖住、只有下滑才露馅；选「删＋沉降」而非「光晕绑头图随滚淡出」，因光晕是唯一不来自封面像素的无来源光、AM 参照没有，绑头图只是藏团不是消除。**iOS16 坑**：`Color(result.meanColor)` 会命中 iOS17 才有的 `Color(Color)` 初始化器（run #4 单错 FAILURE）；meanColor 本身即 Color，直接 `.opacity(...)` 用。
  - 叠四补丁后 860 文件 `content_digest = 7fbe0c0de67979647cfa89e424626cad7b166a2ef063d76545cef0e5417585c2`、`git write-tree = 35efd891b9fc3f4b8736e400f09cb03d13e73aa9`（本地干净树 `~/Doubao/Coda定制/Clean1工作/tree` 与远端补丁完全一致；叠三补丁的旧指纹 `83d90e11…`/`8f963120…` 仅作 Build19 历史备查）。
  - 工作流 `.github/workflows/build-ios-v3.yml`（9,700 B，sha256 `bd77bdc7123c44ab277a5e6fe9d3910d8e37d9f1cabba72d8587f8685ad22531`，commit `05bdfbd0814689eecedb3c3dd1fee954802fcefa`）：`name: build-ios-v3-clean`、`on: push: branches: [ios-v3-clean]` ＋ `workflow_dispatch`、`runs-on: macos-26`、`timeout-minutes: 45`、`DEVELOPER_DIR: /Applications/Xcode_26.3.app/Contents/Developer`、`UPSTREAM_SHA=1e8deb6…`、`RELEASE_TAG: ios-v3-clean-dev`（独立 tag，**不顶掉** `ios-v2.1-dev`）、`MARKETING_VERSION=0.1.8`、`CURRENT_PROJECT_VERSION=${{ github.run_number }}`；补丁变量 `CLEAN01_PATCH`/`CLEAN01_SHA`（四段拼接后校验）＋ `CLEAN02_PATCH`/`CLEAN02_SHA` ＋ `CLEAN03_PATCH`/`CLEAN03_SHA` ＋ `CLEAN04_PATCH`/`CLEAN04_SHA`，`full.patch = cat "$CLEAN01_PATCH" "$CLEAN02_PATCH" "$CLEAN03_PATCH" "$CLEAN04_PATCH"`。
  - 产物名：`Coda-iOS-0.1.8-v3-clean.ipa` / `Coda-iOS-0.1.8-v3-clean-full.patch`。CI run #5（run_id `53136007436`，run_number=5）SUCCESS，head commit `d7faea8bc5b8e8bc6940f2438bcde0676edbc1a2`（`ci/trigger-clean04b.txt`）；run #4（`53135031412`）因 `Color(Color)` iOS17 初始化器单错 FAILURE、无包；run #3（`53124312657`）= Build19；run #2（`53119917794`）= Build18；run #1（`53119049873`）因泛型静态属性编译失败，已由 clean-02 修掉。**没有 `workflow_dispatch` 连接器工具，CI 只能靠 push 触发。**
  - 预检脚本：`~/Doubao/Coda定制/工具/preflight-clean.sh`（解析 workflow 的 `CLEAN<N>_PATCH`/`CLEAN<N>_SHA`，支持分段拼接；默认配方目录 `~/Doubao/Coda定制/Clean1工作/配方`，可加 `--upstream-tarball`）。本地干净树与补丁原件：`~/Doubao/Coda定制/Clean1工作/tree`、`~/Doubao/Coda定制/Clean1工作/配方/`。
  - 装机/续签：2027-01-01 20:22 Sideloadly 同 Bundle `wow.caicai.coda.KS6T3K35U8` 保数据覆盖进「可待因」（未删 App、`Advanced Options=0`、`AutoRefresh=1`），续签库唯一有效 Coda 记录 `id=27`（`version=0.1.8`、`one_off=0`、`known_ttl=7`、`refresh_at_hours=96`、`last_error=''`、`failures_count=0`、`last_updated=2027-01-01 20:22:15`），缓存包 `fdb0848f651efdfd8e5efeabb1db47dc.ipa`（11,382,849 B）与留档 `留档/Build20/` IPA 同一 MD5；`devicectl` 实测手机仅 1 个 Coda `0.1.8 (5)`；`验收.sh` 20:26 退出码 0（13 通过 / 0 失败 / 0 未验 / 1 提醒）。粗算续签窗口 2027-01-05 20:22、到期 2027-01-08 20:22。装机前的 `id=26`（Build19）已被 Sideloadly 标记删除。**装机插曲**：iDevice 下拉一度只剩 Apple Silicon（手机未被 Sideloadly 看到、Start 灰），双击 IPA 路径文本触发设备刷新后恢复 `可待因 @USB`（上一轮 Build19 是插 USB/唤醒恢复）；选包走缩略图点击开 `Choose IPA File` → `super+shift+g` → `PathTextField` setValue → Return → Open。
  - 版本号注意：手机此前是 `0.1.8 (3)`，本包 `0.1.8 (5)`（run #4 失败消耗一个号）；侧载同 Bundle 覆盖允许（已实测通过）。
  - **预检/推送插曲（Build20 踩过）**：① 本机直连 codeload 偶发下载截断（`truncated gzip input`）致预检 FAIL——先断点续传拉全上游 tar.gz（`curl -C -` 循环＋`tar -tzf` 校验），再 `preflight-clean.sh --upstream-tarball <path>` 复跑；② 手推补丁 content 与本地 `git diff` 原文差两字节（index 行 blob hash＋一行上下文缩进）会被 verify-remote 抓出——**补丁一律以本地 git diff 原文为准推**，生成 clean-0N 前先把上一轮改动 `git apply --cached` 进索引，避免 diff 混入旧轮未暂存改动。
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
  - **注意两个编号别混**：留档目录/文件名里的 `Build` 是**定制代次**，而 `CFBundleVersion` / `EXPECTED_IOS_BUILD` 是包内 build 号 = `run_number`（Build 12 代次 12、包内 build 号 14；Build 11 代次 11、包内 build 号 13；Build 10 代次 10、包内 build 号 12；Build 14 代次 14、包内 build 号 17；Build 18 代次 18、包内 build 号 2；**Build 19 代次 19、包内 build 号 3；Build 20 代次 20、包内 build 号 5**——v3 干净链的 run_number 从分支新建起算，run #4 编译失败无包）。
- Build 12 配方指纹（在 Build 11 基线上叠加 `patches/fix-round-10.patch` 后，`preflight.sh` 与 CI Fetch 步骤实测一致）：
  - `patches/fix-round-10.patch`：47,028 B，sha256 `455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`。
  - 叠加后源码树 `content_digest`：`109c8e31a625d5c87e26a7333a9955f4e59d01b1b910ecf82a70efb04dc80c52`（868 文件）。
  - Build 12 已出包并已装机（包内 `0.1.8 (14)`，触发 commit `071444dcc49e8aca48545c66964c07772a53e02b`，recipe commit `b23e6903074369f9bdd1f9957f11aa8d06681e19`，FIX10 cmp commit `7da1fb1a339a63100d3581390597e06b878ba18b`，CI run `52995318241` / `run_number=14` SUCCESS，2027-01-01 00:25 同 Bundle 覆盖装进「可待因」，`验收.sh` 退出码 0、14 通过/0 失败/0 未验）；实时装机与真机体验状态始终以 Mac `~/Doubao/Coda定制/当前状态.md` 为准（本文件不替代真机装机状态记录）。
- Build 13 配方（在 Build 12 基线 `109c8e31…` 上叠加 `patches/fix-round-11.patch` 后）：
  - `patches/fix-round-11.patch`：17,134 B，sha256 `6ffb084af0271fc701793efa0991ad22dc272dc7e02142fc85415dcff65f2993`（git blob `96d23cf6fe1cc050e5e8db3f7e8f0c0d114d236a`）。仅改 `DetailArtworkBackground.swift` 中 `AlbumPosterBackgroundEngine.render` 内部（该文件 blob `38d5f9c…` → `95b6aa7…`）。
  - Build 13 已出包并已装机（包内 `0.1.8 (15)`，触发 commit `ba606c8758723294d38fd9db45409e041a1a1bf9`，recipe commit `1cdef928e7cfecfdc4885ccac25a058af322328d06681e19` 误？以本地为准：recipe commit `1cdef928e7cfecfdc4885ccac25a058af322328d`，CI run `53006048239` / `run_number=15` `SUCCESS (V2.1)`，2027-01-01 01:31 同 Bundle 覆盖装进「可待因」，`验收.sh` 退出码 0、14 通过/0 失败/0 未验）；实时装机与真机体验状态始终以 Mac `~/Doubao/Coda定制/当前状态.md` 为准。
- Build 14 代次＝包1「AM iOS26 版式 + 静态全出血放大背景」，出包代次为 **Build 17**（包内 `0.1.8 (17)`，run_number=17；run #16 曾 FAILURE 消耗一个号）。配方＝Build 13 基线再叠 `patches/fix-round-12.patch`（30,391 B，sha256 `d421dd35d0d3f9fca92d18d76fad1b45a9844b2d3cc2ae94165db7f9e5871eab`）＋`patches/fix-round-12b.patch`（3,130 B，sha256 `0b366e2777e88b2e017c8c7efcd487698ed2045ec5ac081d2933455bd90417e7`）。workflow 已含 `FIX12`/`FIX12B`。preflight 重建 digest：+12=`74195423…`、+12b=`53555bb5…`（与本地 `Build14工作/tree` 一致）。触发 commit `922295d9472f813e6e022f4332413fc76867b68d`，CI run `53111405205` / run#17 SUCCESS；2027-01-01 16:26 同 Bundle 覆盖装进「可待因」（续签库 id=23），`验收.sh` 16:31 退出码 0、14 通过/0 失败/0 未验。留档 `留档/Build17/`（五件套）＋`留档/Build14/`（两份增量补丁）。**包1 已被主人真机推翻（重叠/冗余）作废；干净重基见顶部决策与 Mac 当前状态.md。**
- **（作废）原"下一增量补丁 fix-round-13 / 基于 Build14 基线"说明已被顶部干净重基决策取代。** 历史冻结哈希备查：`FIX10_SHA = 455bd0ee21db4ff5384a26ddd5c9096fd99068b5976115c764fb9fa54036bf8d`，`FIX11_SHA = 6ffb084af0271fc701793efa0991ad22dc272dc7e02142fc85415dcff65f2993`，`FIX12_SHA = d421dd35d0d3f9fca92d18d76fad1b45a9844b2d3cc2ae94165db7f9e5871eab`，`FIX12B_SHA = 0b366e2777e88b2e017c8c7efcd487698ed2045ec5ac081d2933455bd90417e7`（更早哈希见 workflow 顶部常量，均未动）。

## 2. 出包标准流程（必须按顺序走）

1. **改代码并生成增量 diff**：**干净重基下基于纯上游 `1e8deb6` 树修改**（不叠 Build13/Build14）；用 `git diff --no-color --src-prefix=a/ --dst-prefix=b/` 生成标准 unified diff（路径带 `a/`、`b/` 前缀）。
2. **本地预检（不过不准推）**：
   - 新补丁尚未接入 workflow 时：`bash ~/Doubao/Coda定制/工具/preflight.sh <新补丁路径>`（此时远端 `ios-v1-build` workflow 含已接入的旧补丁，会把它作为新增补丁在基线上试打）。**切勿**把已写进 `--repo-root` workflow `FIX<N>` 的补丁再当位置参数传给 `preflight.sh`（那等于在已打补丁的树上重复打第二次，必报 `patch does not apply`）；workflow 已含新补丁时用 `bash ~/Doubao/Coda定制/工具/preflight.sh --recipe-ref <commit>`（不带位置参数）校验远端完整配方。
   - 脚本自动读 workflow 配方校验全部旧补丁 sha256、重建基线、按顺序试打新补丁，并检查：iOS 16 禁用符号、`PlaylistDetailHero.swift` 本体哈希不变、`.styleA` 原行不删、播放页 `squareCoverMode` 不开 `true`；Mac 上额外跑 `swiftc -frontend -parse`。
   - 注意：`swiftc -frontend -parse` **只查语法不查 SDK 类型可用性**（Build 10 曾因它假通过浪费 8 分钟 CI）；iOS 16 类型兼容最终靠 CI 类型检查与禁用符号规则双重把关。
   - 全部 `PREFLIGHT PASS` 才继续；需要临时目录调试才加 `--keep-work`，用完手动删（默认自动清理）。
3. **改 workflow（如需触发新包）**：
   - 干净重基需把 workflow 基线改回纯上游（去掉 Build13/Build14 叠补丁链）或新建干净配方；照 `FIX<N>_PATCH` 格式接入新干净补丁（变量名正则 `([A-Z0-9]+)_SHA` / `FIX([A-Z0-9]+)_PATCH`，不带下划线），并接进 sha256 校验串、`git apply`、`cat ... > full.patch` 及 `RELEASE_NOTES`。
   - `MARKETING_VERSION` 目前写死 `0.1.8`，要升版本（如 `0.1.9`）需显式改这里。`CURRENT_PROJECT_VERSION=${{ github.run_number }}`：**失败跑掉的 CI 也会消耗 `run_number`**（所以 Build 10 是 `(12)` 而非 `(11)`、Build 14 代次是 `(17)` 而非 `(16)`），构建号跳号属正常，验收时以 `~/Doubao/Coda定制/expected.env` 里记录的实际预期值为准。
   - 更新 `RELEASE_NOTES` 文案；触发 CI 靠推不带 `[skip ci]` 的 `ci/*trigger*.txt` 提交。
   - **v3 干净配方已建好**：`.github/workflows/build-ios-v3.yml`（分支 `ios-v3-clean`）。**不要再在 `build-ios-v2.yml` 上叠 `fix-round-N`**；v3 出新包就照 `CLEAN<N>_PATCH`/`CLEAN<N>_SHA` 格式在 v3 工作流里加新干净补丁（变量名不带下划线），并接进 sha256 校验串、`git apply`、`cat ... > full.patch` 与 `RELEASE_NOTES`。
4. **推送与远端逐字节核对（防手拼 JSON 换行手误）**：
   - 第一步用 GitHub OAuth 连接器 `push_files` 推补丁和 workflow，commit message **必须含 `[skip ci]`**（绝不触发编译）。
   - 第二步立刻运行 `bash scripts/verify-remote.sh <新commit_sha> <本地文件> <仓库路径> [...]`（Mac 本地副本在 `~/Doubao/Coda定制/工具/verify-remote.sh`），从 `raw.githubusercontent.com` 按 commit SHA 拉取并 `cmp` 逐字节比对。**全部 `VERIFY REMOTE PASS` 才准进行第三步**；不一致先查清原因，绝不硬推触发 CI。
   - `push_files` 实战经验（Build 11 踩过）：外层 `owner`/`repo`/`branch`/`message` 先写全；30 KB 以上大补丁偶发在字符串中途截断，半截补丁会产生只含前几行的提交——只要带 `[skip ci]` 就不会触发 CI（GitHub Actions 公开 API 实测零新增 run），但**必须重推完整内容直到 `verify-remote.sh` `cmp` PASS 后**才准推触发提交。
   - **`push_files` 的 `content` 不做 JSON 反转义（v3 踩过，务必照做）**：按 JSON 习惯写的 `\n`、`\"`、`\\` 会**原样落盘成字面两字符**（v3 首次推送曾把两个文件变成「一整行 ＋ 字面 `\n`」，verify-remote FAIL）。**必须写真实换行、原始引号、原始反斜杠**，落盘才逐字节一致；用探针文件验证一次即可确认（探针用完 `delete_file` 清掉）。
   - 补丁里原文件是空行的，`git diff` 生成的上下文行是**单个空格**，必须原样保留（v3 的 part-ac 4 处、part-ad 11 处、clean-02 2 处均按此推成）。
5. **查 CI 结果与永久留档**：
   - 读 `build-status` 分支的 `BUILD_STATUS.md` 确认 `state: SUCCESS` 与 `run_id`、`commit`、`run_number`。**防坑**：按分支名拉 `raw.githubusercontent.com/.../build-status/BUILD_STATUS.md` 有 **5 分钟 CDN 缓存**（会拿到十几分钟前的旧 RUNNING），且匿名 `api.github.com` 每 IP 仅 60 次/小时易限流——先用 OAuth `list_commits`（`sha="build-status"`, `since=<UTC时间>`）查最新提交 SHA，再用 `curl https://raw.githubusercontent.com/<owner>/<repo>/<commit_sha>/BUILD_STATUS.md` 按**不可变 commit SHA** 拉取并本地 `sed` 截取前 8 行（不要把 38KB 全文读进上下文）。
   - **release tag `ios-v2.1-dev` 是滚动 `--clobber` 覆盖的**：下一次成功构建会顶掉原链接里的 IPA 和 full.patch！所以编译一成功，**必须立即**下载 IPA、full.patch、`xcodebuild.log` 落到 Mac 固定目录 `~/Doubao/Coda定制/留档/Build<N>/`，配齐 5 件套（IPA、`Coda-iOS-<ver>-Build<N>-full.patch`、`xcodebuild.log.gz`、`SHA256SUMS.txt`、`说明.txt`），跑 `shasum -a 256 -c SHA256SUMS.txt` 复验。Build 9/10 的旧留档在 `new-chat-10` / `new-chat-12` 目录，保留不动（索引见 `~/Doubao/Coda定制/留档/留档索引.md`）。

## 3. 产品与用户红线（用户已拍板，严禁擅自翻案）

- **不改评论区**（用户原话“评论就这样……放着”）；**MV 暂缓不写代码**（MV 调研结论只作备查）；**绝不碰 Mac `/Applications/Coda.app`**（保持 `0.1.7` / `1`）。
- **播放页保留整页满版动效（上游原版自带，Build 9 用户真机夸“动效很棒”）**：`NowPlayingView` overlay `NowPlayingMotionCover` 满版铺到状态栏与底边（组件自带 `.ignoresSafeArea()`），**不能退回 V1 的封面方框内动效**；`squareCoverMode` 默认 `false`（该开关系历史补丁所加；纯上游无此开关、本就满版），**播放页与专辑页都不传 `squareCoverMode: true`**。不擅自改 `NowPlayingView.swift` 与 `NowPlayingMotionCover.swift` 的视觉表现。**干净重基下满屏动效天然保留、无需重加。**
- **歌单页不动**：不改 `Sources/Coda/Features/Detail/PlaylistDetailHero.swift`（`PlaylistSearchBar`、`PlaylistDetailHero`、`PlaylistPrimaryActions` 三个 struct 本体都在这一个文件里）。
- **`.styleA` 原有背景逻辑不动**（专辑页深色延伸走独立新增代码路径）。
- **专辑页/歌单页当前定稿＝主人新拍板的 AM iOS26 版式**（全出血头图＋压底居中标题/歌手/元数据＋悬浮玻璃返回/分享…＋玻璃 shuffle/白播放/收藏＋纯序号无缩略图列表＋悬浮迷你底栏左歌词右搜索＋详情页隐藏标签栏＋滚动磨砂粘性顶栏；歌单＝去心单封面全出血＋标题旁小玻璃心徽章），背景＝B 呼吸放大封面；动态源＝AM-only。**包1 因在 Build13 上叠加致重叠被推翻；干净重基须只保留想要的层、旧沉浸/封面流/旧迷你条覆盖层一律不带。** 历史 Build 10/11/12/13 版式说明仅作演进备查，不再是要恢复的目标。
- **视觉禁忌（用户明确否决，严禁再出现）**：`#433131` 棕红/暖棕底、`#383838` 平涂中灰、写死白底黑字胶囊或珍珠银白胶囊、封面上方色块/大留白、专辑页页外整页动效；严禁擅自在播放页开启 `squareCoverMode: true`。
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
- **自动续签前提与既有隐患**：需 Mac 不睡眠 + Sideloadly GUI 与 daemon 都在跑 + 手机同 Wi-Fi 或 USB + Apple ID 会话有效。既有隐患：`option-no-daemon-autorun=1`（Mac 重启后 daemon 自动拉起未实测）。**当前装机 Build 20**（去浮空光晕包 `0.1.8 (5)`，2027-01-01 20:22 装进「可待因」）续签库唯一非删除 Coda 记录为 `id=27`（`version=0.1.8`，`last_updated=2027-01-01 20:22:15.35209+08:00`；`one_off=0`、`known_ttl=7`、`refresh_at_hours=96`、`last_error=''`、`failures_count=0`），续签缓存包 `fdb0848f651efdfd8e5efeabb1db47dc.ipa`（11,382,849 B）与 Build 20 留档 IPA 一致；粗算约 **2027-01-05 20:22 CST 开续签窗口、2027-01-08 20:22 CST 到期**（以 daemon 实际刷新为准）。装机前的 `id=26`（Build19）已被 Sideloadly 标记删除。

## 5. 多模型（含千问）协作与记忆约定

- **千问定位 = 项目内外援写手，不是另开裸窗口接手项目**：
  - 适合让千问写独立组件/视图代码或审查 Swift diff（用它的代码手感），但必须给它本 `AGENTS.md` + 相关文件在**精确基线树**上的内容，严禁给它上游原版文件直接改完就推。
  - 外部模型产出的代码一律落成补丁走第 2 节 `preflight.sh` → `[skip ci]` → `verify-remote.sh cmp` → 触发 CI 的统一管道。模型随便换，管道和脚本不变。
- **Mac 固定项目目录**：`~/Doubao/Coda定制/`（不是散落的 `new-chat-XX`）。里面有 `当前状态.md`（每次出包/装机后必须更新）、`expected.env`（`验收.sh` 的版本预期值，装新版本后同步更新）、`规矩与出包检查单.md`、`验收.sh`、`留档/留档索引.md` 和 `工具/`（`preflight.sh`、`verify-remote.sh` 的本地副本）。
- **豆包「项目」**：用户在豆包左侧「项目」中添加 `/Users/wanwan/Doubao/Coda定制` 后，在此项目内开对话（想用千问也在该项目内选模型，不开无上下文裸窗口）。
- **长期记忆省着用**：用户个人记忆配额已满，且 `revise` 会更换 memory_id、不能 `add`。不要把补丁哈希、详细状态写进个人记忆；个人记忆里只保留一句索引（指向 `~/Doubao/Coda定制/当前状态.md` 与仓库 `AGENTS.md`），细节全落在文件里。
- **VM 样板图保留**：云主机 `/home/user/Doubao/chats/38463129334561794/` 下的 4 张 `ICEMAN-专辑页样板图*.png` 是用户定稿依据，清理临时文件时不要删。
