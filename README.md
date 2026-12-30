# Coda iOS V2 整页动态背景构建配方

本仓库 `ios-v1-build` 分支用于自动编译基于上游 `Wow-CaiCai/Coda` `1e8deb626ff2b2d270bd967a2a9e1c8f674b8c4c`（0.1.7）的 iOS 测试包。

## 当前版本：V2（整页动态背景 + 网易云 / QQ 动效）

- **V1 复盘**：V1 关掉了上游整页动态背景（`motionCoverEnabled` 逻辑改为方框内播动效），改成约 3s 层栈叠影显影；来源串行查找易卡在 Apple Music 超时，且带 7 天「无视频」负缓存。用户真机验收认为观感退步。
- **V2 设计**：从纯净上游出发，播放页外观、流体背景、封面与过渡全部沿用上游原版（0.45s 淡入淡出、动效就绪时隐藏静态封面、进歌词页退回 72×72 小封面 + 流体背景）。只扩展动效来源解析层：
  - 支持 **Apple Music / 网易云音乐 / QQ音乐** 三个来源，设置「通用 → 实验性功能 → 动态封面」内有总开关和三个来源独立开关，首次启动 V2 一次性迁移默认开启（覆盖 V1 落盘的关闭值）。
  - 按曲目来源给首选源短先手，其余来源短延迟并发补位（首选源无结果立即并发），第一个下载到本地校验通过的 MP4 胜出；不会串行卡 25 秒。
  - 网易云：纯 Swift 实现 XEAPI 游客注册（持久化复用 `MUSIC_A`）与 EAPI `dynamic-cover`；跨源曲目用「歌名+歌手+专辑」精确搜索 + 上游 `RecordingMatcher`（`.playback`）严匹配，最多遍历前 4 个合格候选，拒绝翻唱/钢琴版顶替。
  - QQ 音乐：优先专辑 `dynamicCoverVid`（原生 3:4 竖版）走 `GetAlbumDetail` + `GetMvUrls`（`freeflow_url`），快路径无搜索/HTML 往返；跨源兜底走 `DoSearchForQQMusicLite` 严匹配。
  - 本地缓存使用独立目录 `motion-covers/v2-extra` 与索引 `v2-index.json`（不读 V1 的 `extra/` 与 `extra-index.json`），「无视频」负缓存仅 18h（网络失败内存 2min）。
  - 纯声音与播放逻辑零改动，不含 V1 方框/叠影、不含混音与 MV。
