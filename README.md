# Coda iOS V1 视觉动态构建配方

- 上游基线：`Wow-CaiCai/Coda` commit `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（0.1.7）。
- 补丁：`patches/01-sources.patch`、`02-visual-core.patch`、`03-integration.patch`（按序应用），仅由 `.github/workflows/build-ios-v1.yml` 拉取上游 tarball 后在临时目录应用，不在仓库内携带完整上游源码。
- V1 范围：纯视觉动态（原版声音，不接混音与节拍模型、不含 MV）：
  - 普通切歌（手动下一首 / 队列点歌 / 自动连播）约 3 秒纯叠影显影（CALayer 渲染服务器插值）；
  - 动态封面三来源按 Apple Music → 网易云 → QQ 严格串行查找，命中即止，视频在封面方框内静音循环播放；
  - 方案 A：正方形封面框内显影，歌词页保持干净，背景走流体律动并随切歌平滑过渡与收律动；
  - 适配 iPhone 竖屏（大小封面共用同一层栈平滑飞行）与横屏 / iPad 方封面；
  - 设置页新增「动态封面与显影」开关与三个来源独立开关，均默认开启。
- 工具链：`macos-26` runner + Xcode `26.3`（`DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer`），出未签名 IPA（`CODE_SIGNING_ALLOWED=NO`）。
- 产物：固定 Pre-release tag `ios-v1-dev` 下的 `Coda-iOS-0.1.7-v1-visual.ipa` 与 `xcodebuild.log`。
