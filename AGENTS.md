# Coda iOS 定制项目 · 模型交接说明（AGENTS.md）

任何模型（豆包、千问、Codex 等）接手本仓库的 Coda iOS 定制开发前，**先完整读完本文件**。本文件优先级高于你凭通用 SwiftUI 习惯形成的默认写法。

## 1. 仓库性质与精确基线（改错基线 = 白干）

- 本仓库 `mow912026-afk/coda-ios-motion` 是**配方仓库**（存 `.github/workflows/build-ios-v2.yml`、`patches/`、`scripts/`），**不是完整源码树**。
- CI 编译的源码树是这样叠出来的（不可跳步、不可乱序）：
  1. 上游 `Wow-CaiCai/Coda` 固定 commit `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（tar.gz 解压后 `git init -q`）。
  2. 先打 `patches/01-v2-motion.patch`（sha256 `91227f699aa68bebdb6306daf9776f71e0b5a4c811f7ecc299e469402dc7f13b`）。
  3. 再打 10 个带 sha256 强校验的补丁（顺序与 workflow 一致）：
     - `v2.1-inc`：从历史提交 `9ca0eb3255577ccd85a148a7a433270207996ee1` 的 `patches-v2.1/manifest.txt` 拉 12 个分片拼接（sha256 `b8c421c4…272ee6f`）。
     - `fix-round-1`、`fix-round-2`、`fix-round-3`：同从上述历史提交 `patches-v2.1/` raw 拉取（不在当前分支 `patches/` 目录里！）。
     - `fix-round-4`、`fix-round-5`、`fix-round-7`、`fix-round-7b`、`fix-round-8`：当前分支 `patches/` 内文件。
     - `fix-round-6`：当前分支 `patches/fix-round-6.part-aa` + `part-ab` + `part-ac` 三段拼接。
- **远端 `patches/fix-round-8.patch` 以 31,253 字节版本为准**：sha256 必须是 `cc4016e471603c6ee7f0ee96ca8da5bdaf225c6dc2f46a99db3566ae28b25a37`（与 workflow `FIX8_SHA` 一致）。它比分段间少一空行的版本多一个空行，但 `git apply` 后源码树零差异。**严禁用本地重存或重新格式化的 `fix-round-8.patch` 去覆盖它**（会导致 sha256 不符）。
- Build 10 定稿指纹（`preflight.sh` 输出，用来证明你的本地源码树与线上 CI 编译的 Build 10 完全一致）：
  - 文件数：`868`
  - `content_digest`：`49e0aa938e714783c762ac0e655ae46cdaca5d859910d10efcbac12217c18b32`
  - `git write-tree`：`9e7b8347ffeb0c5574199e38e428e386187b2d09`
  - 对应源码内容 = Build 10 装机版 `0.1.8 (12)`（commit `ed01fac48687c00ae05bb64810f3936f1dd6f686`，CI run `52932851814` / `#12` SUCCESS）。
- **下一个增量补丁从 `fix-round-9.patch` 起编号**，只往上叠加，**绝不重打或修改 `fix-round-8` 及更早补丁的内容**（workflow 里它们的 sha256 是钉死的，改了必挂）。

## 2. 出包标准流程（必须按顺序走）

1. **改代码并生成增量 diff**：基于精确基线树修改，产出 `patches/fix-round-9.patch`（用 `git diff` 生成标准 unified diff，路径带 `a/`、`b/` 前缀）。
2. **本地预检（不过不准推）**：
   - `bash scripts/preflight.sh patches/fix-round-9.patch`（Mac 与 Linux 通用；不在仓库目录内时也可直接运行 `~/Doubao/Coda定制/工具/preflight.sh <补丁路径>`——未显式传 `--repo-root` 且当前目录无 workflow 时，会自动拉取远端 `ios-v1-build` HEAD 对应 commit 的配方快照到临时目录，用完自动清理）。
   - 脚本自动读 workflow 配方校验全部旧补丁 sha256、重建基线、按顺序试打新补丁，并检查：iOS 16 禁用符号、`PlaylistDetailHero.swift` 本体哈希不变、`.styleA` 原行不删、播放页 `squareCoverMode` 不开 `true`；Mac 上额外跑 `swiftc -frontend -parse`。
   - 注意：`swiftc -frontend -parse` **只查语法不查 SDK 类型可用性**（Build 10 曾因它假通过浪费 8 分钟 CI）；iOS 16 类型兼容最终靠 CI 类型检查与禁用符号规则双重把关。
   - 全部 `PREFLIGHT PASS` 才继续；需要临时目录调试才加 `--keep-work`，用完手动删（默认自动清理）。
3. **改 workflow（如需触发新包）**：
   - 在 `.github/workflows/build-ios-v2.yml` 的 `Fetch upstream source` 步骤里照 `FIX8_PATCH` 格式加上 `FIX9_PATCH` 下载/路径、`FIX9_SHA`、`sha256sum` 列表、`git apply --check` 与 `git apply` 四行，顺序接在 `FIX8` 后。
   - `MARKETING_VERSION` 目前写死 `0.1.8`，要升版本（如 `0.1.9`）需显式改这里。`CURRENT_PROJECT_VERSION=${{ github.run_number }}`：**失败跑掉的 CI 也会消耗 `run_number`**（所以 Build 10 是 `(12)` 而非 `(11)`），构建号跳号属正常，验收时以 `~/Doubao/Coda定制/expected.env` 里记录的实际预期值为准。
   - 更新 `RELEASE_NOTES` 文案；触发 CI 靠推不带 `[skip ci]` 的 `ci/*trigger*.txt` 提交。
4. **推送与远端逐字节核对（防手拼 JSON 换行手误）**：
   - 第一步用 GitHub OAuth 连接器 `push_files` 推补丁和 workflow，commit message **必须含 `[skip ci]`**（绝不触发编译）。
   - 第二步立刻运行 `bash scripts/verify-remote.sh <新commit_sha> <本地文件> <仓库路径> [...]`，从 `raw.githubusercontent.com` 按 commit SHA 拉取并 `cmp` 逐字节比对。**全部 `VERIFY REMOTE PASS` 才准进行第三步**；不一致先查清原因，绝不硬推触发 CI。
5. **查 CI 结果与永久留档**：
   - 读 `build-status` 分支的 `BUILD_STATUS.md`（raw 拉取）确认 `state: SUCCESS` 与 `run_id`、`commit`、`run_number`（云主机匿名 `api.github.com` 配额仅 60 次/小时，优先读 raw 文件或带 `User-Agent` 的网页）。
   - **release tag `ios-v2.1-dev` 是滚动 `--clobber` 覆盖的**：下一次成功构建会顶掉原链接里的 IPA 和 full.patch！所以编译一成功，**必须立即**下载 IPA、full.patch、`xcodebuild.log` 落到 Mac 固定目录 `~/Doubao/Coda定制/留档/Build<N>/`，配齐 5 件套（IPA、`Coda-iOS-<ver>-Build<N>-full.patch`、`xcodebuild.log.gz`、`SHA256SUMS.txt`、`说明.txt`），跑 `shasum -a 256 -c SHA256SUMS.txt` 复验。Build 9/10 的旧留档在 `new-chat-10` / `new-chat-12` 目录，保留不动（索引见 `~/Doubao/Coda定制/留档/留档索引.md`）。

## 3. 产品与用户红线（用户已拍板，严禁擅自翻案）

- **不改评论区**（用户原话“评论就这样……放着”）；**MV 暂缓不写代码**（MV 调研结论只作备查）；**绝不碰 Mac `/Applications/Coda.app`**（保持 `0.1.7` / `1`）。
- **播放页保留 Build 9 用户真机夸“动效很棒”的整页满版动效**：`NowPlayingView` 的 `NowPlayingMotionCover` 满版铺到状态栏与底边（`.ignoresSafeArea()`），**不能退回 V1 的封面方框内动效**；`squareCoverMode` 默认 `false`，仅限专辑页封面框内传 `true`，播放页绝不传 `true`。不擅自改 `NowPlayingView.swift` 的视觉表现。
- **歌单页不动**：不改 `Sources/Coda/Features/Detail/PlaylistDetailHero.swift`（`PlaylistSearchBar`、`PlaylistDetailHero`、`PlaylistPrimaryActions` 三个 struct 本体都在这一个文件里）。Build 10 去搜索栏只去 `AlbumImmersiveHeader` 手机沉浸页那一处，`legacyAlbumHeader`（旧版/iPad）和歌单页照旧。
- **`.styleA` 原有背景逻辑不动**（专辑页深色延伸走独立新增代码路径）。
- **Build 10 专辑页四点定稿形态（后续微调以用户新反馈为准）**：
  1. 封面框 `width×width` 1:1 正方形贴屏幕顶（`.ignoresSafeArea` 顶部安全区，上方零色块留白），返回钮浮封面，手机沉浸页去搜索栏；底部左 46pt 收藏 + 中 46pt 播放胶囊 + 右 46pt 更多保持 `CompatGlassGroup` 玻璃排布。注：AM/QQ 部分 3:4 视频素材在 1:1 框内 `resizeAspectFill` 存在素材自身裁切边界（已在 Build 10 `说明.txt` 向用户交代）。
  2. 封面框内循环动效：`squareCoverMode: true`，静态 `CachedAsyncImage` 垫底、动效首帧就绪后 0.45s 叠化；来源 AM→网易→QQ 严格串行与三个独立开关、总开关、减弱动态效果设置照旧。
  3. C① 静态封面模糊延伸深底固定（不随动效帧变）：黑白封面冷调银黑，彩色封面低饱和主色保证 `whiteContrast >= 9`；封面底部 20% alpha `.mask` 融边。
  4. 播放胶囊 `.foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: controlSize).compatGlass(interactive: true, in: Capsule())`（白字白图标玻璃胶囊）。
- **视觉禁忌（用户明确否决，严禁再出现）**：`#433131` 棕红/暖棕底、`#383838` 平涂中灰、写死白底黑字胶囊或珍珠银白胶囊、封面上方色块/大留白、专辑页页外整页动效、封面框贴顶改回非贴顶留空。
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
  - 左栏 IPA 路径与底部哈希必须对应**本次新 IPA**：Qt 窗口在后台时截图可能滞后显示上一个包名，先 `performSecondaryAction(1, 'Raise')` 置前重绘，再以 AX `4 text` 的路径 Value 与底部 `24 text` 的 `IPA file hash`（实为 MD5）交叉确认（与留档 IPA 的 MD5 一致）。
  - `Advanced Options`（AX `21`）保持 Value=`0`（不可勾）；`AutoRefresh`（AX `22`）保持 Value=`1`；`23` 为 `Start`；**别点 `3`（Change app icon）**。文件选择器里 `super+shift+g` 后要 `click` 路径框 + `super+a` + `typeText` + `getState()` 确认再回车，防抢跑粘贴失效。
- **绝对禁区（违反可能毁掉 7 天续签链）**：
  - `~/Library/Caches/sideloadly/` 和 `~/Library/Application Support/sideloadly/` **绝不清空、绝不删任何文件、绝不写入/修改数据库**（`Caches` 下旧 IPA 如 `a21eebe…` 也留着不删）。清理临时文件只清**我们自己 `mktemp` 出来的临时目录和文件**。
  - 真续签库路径是 `~/Library/Application Support/sideloadly/installations.db`（`~/Library/Caches/sideloadly/installations.db` 是 0 字节假文件）。查询**必须只读**：`sqlite3.connect("file:...?mode=ro", uri=True)`，过滤 `deleted_at IS NULL`。查询与输出中**绝不包含 `installation_token`、`enqueue_token`、Apple ID 密码或会话凭据**。
  - 装后有效 Coda 记录应**只有 1 条**，且 `one_off=0`、`last_error` 为空、`failures_count=0`，`stored_files` 的大小/哈希与本次留档 IPA 匹配（Sideloadly 会自动软删/替换旧记录）。
- **装后验收统一跑 `~/Doubao/Coda定制/验收.sh`**：
  - 它会查续签库只读记录、缓存 IPA 与留档一致性、`devicectl` 手机端仅 1 个 Coda 且版本号正确、Mac `/Applications/Coda.app` 未动、Sideloadly GUI 与 daemon 在跑，并复验留档 `SHA256SUMS.txt`。
  - `devicectl` 手机状态实测有 `available (paired)`、`connected`（已连上、隧道建立中）和 `unavailable`。前两种都应直接发 `device info apps` 查询（自动重试，CoreDevice 会自动拉起隧道）；只有重试后仍未拿到真实列表才标 **未验**，拿到真实列表后版本/数量/Bundle ID 不符才判 **失败**。`验收.sh` 退出码：`0`=全过、`1`=有硬失败、`2`=无硬失败但有未验项（退出码 2 不算全过）。手机未连接时**严禁为了补这条检查去重装 App**，等手机在线后重跑补上即可。
- **自动续签前提与既有隐患**：需 Mac 不睡眠 + Sideloadly GUI 与 daemon 都在跑 + 手机同 Wi-Fi 或 USB + Apple ID 会话有效。既有隐患：`option-no-daemon-autorun=1`（Mac 重启后 daemon 自动拉起未实测）。Build 10（`id=16`，`last_updated=2026-12-31 16:51:34`）粗算约 **2027-01-07 16:51 到期、2027-01-04 16:51 开续签窗口**（以 daemon 实际刷新为准）。

## 5. 多模型（含千问）协作与记忆约定

- **千问定位 = 项目内外援写手，不是另开裸窗口接手项目**：
  - 适合让千问写独立组件/视图代码或审查 Swift diff（用它的代码手感），但必须给它本 `AGENTS.md` + 相关文件在**精确基线树**上的内容，严禁给它上游原版文件直接改完就推。
  - 外部模型产出的代码一律落成 `fix-round-N.patch` 走第 2 节 `preflight.sh` → `[skip ci]` → `verify-remote.sh cmp` → 触发 CI 的统一管道。模型随便换，管道和脚本不变。
- **Mac 固定项目目录**：`~/Doubao/Coda定制/`（不是散落的 `new-chat-XX`）。里面有 `当前状态.md`（每次出包/装机后必须更新）、`expected.env`（`验收.sh` 的版本预期值，装新版本后同步更新）、`规矩与出包检查单.md`、`验收.sh`、`留档/留档索引.md` 和 `工具/`（`preflight.sh`、`verify-remote.sh` 的本地副本）。
- **豆包「项目」**：用户在豆包左侧「项目」中添加 `/Users/wanwan/Doubao/Coda定制` 后，在此项目内开对话（想用千问也在该项目内选模型，不开无上下文裸窗口）。
- **长期记忆省着用**：用户个人记忆配额已满，且 `revise` 会更换 memory_id、不能 `add`。不要把补丁哈希、详细状态写进个人记忆；个人记忆里只保留一句索引（指向 `~/Doubao/Coda定制/当前状态.md` 与仓库 `AGENTS.md`），细节全落在文件里。
- **VM 样板图保留**：云主机 `/home/user/Doubao/chats/38463129334561794/` 下的 4 张 `ICEMAN-专辑页样板图*.png` 是用户定稿依据，清理临时文件时不要删。
