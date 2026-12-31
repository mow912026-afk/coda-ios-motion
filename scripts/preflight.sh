#!/usr/bin/env bash
# Coda iOS 出包预检脚本（Linux 云主机与 macOS 通用，需 python3、git、curl）
#
# 用法：
#   bash scripts/preflight.sh                           # 按 CI workflow 真实配方重建基线并校验全部补丁 sha256
#   bash scripts/preflight.sh 新补丁1.patch [...]         # 先重建基线，再把新补丁依次试打 + 打完后的树状态红线校验
#   bash scripts/preflight.sh --scan-only 某补丁.patch    # 只做快速静态红线扫描（秒出，不下载源码、不试打）
#
# 可选参数：
#   --repo-root PATH          指定 coda-ios-motion 配方仓库根目录（默认先用本脚本上级目录；若不在仓库内且未显式指定，则自动拉取远端配方快照到临时目录）
#   --recipe-ref REF          自动拉取远端配方快照时使用的分支、tag 或 commit（默认 ios-v1-build）
#   --upstream-tarball PATH   指定已下载的上游源码 tar.gz（默认从 codeload 下载，用完即删）
#   --allow-protected         显式放行受保护内容检查（必须已获用户明确同意才可用）
#   --keep-work               保留临时重建目录用于排查（默认自动清理）
#
# 退出码：0 = 所执行检查全部通过（警告项单独列出）；1 = 存在未通过项。
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CODA_PREFLIGHT_DEFAULT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
exec python3 - "$@" <<'PYEOF'
import collections
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile

DEFAULT_ROOT = os.environ.get("CODA_PREFLIGHT_DEFAULT_ROOT", os.getcwd())
UPSTREAM_REPO = os.environ.get("CODA_UPSTREAM_REPO", "Wow-CaiCai/Coda")
RECIPE_REPO = os.environ.get("CODA_RECIPE_REPO", "mow912026-afk/coda-ios-motion")
RECIPE_BRANCH = os.environ.get("CODA_RECIPE_BRANCH", "ios-v1-build")

# iOS 16 目标下的硬拦截符号（只检查补丁新增 + 行；只列确认会导致类型检查失败的符号）
HARD_SYMBOL_RULES = [
    (
        re.compile(r"\bToolbarBackgroundVisibility\b"),
        "显式类型名 ToolbarBackgroundVisibility 属于 iOS 18+/macOS 15+，arm64-apple-ios16.0 下报 cannot find in scope；"
        "请改用前导点字面量重载，例如 .toolbarBackground(cond ? .hidden : .automatic, for: .navigationBar)",
    ),
    (
        re.compile(r"\bContentUnavailableView\b"),
        "ContentUnavailableView 为 iOS 17+ API，iOS 16 目标类型检查不通过",
    ),
    (
        re.compile(r"@Observable\b"),
        "@Observable 宏依赖 Observation 框架（iOS 17+）；本项目 iOS 16 路径请继续用 ObservableObject/@Published",
    ),
]

PROTECTED_STRUCTS = ["PlaylistSearchBar", "PlaylistDetailHero", "PlaylistPrimaryActions"]
# 已在 1e8deb6 源码树核实：三个 struct 均定义在这同一个文件
PLAYLIST_HERO_REL = "Sources/Coda/Features/Detail/PlaylistDetailHero.swift"
DETAIL_BG_REL = "Sources/Coda/Features/Detail/DetailArtworkBackground.swift"
NOWPLAYING_VIEW_REL = "Sources/Coda/Features/Player/NowPlayingView.swift"
MOTION_COVER_REL = "Sources/Coda/Features/Player/NowPlayingMotionCover.swift"


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def run(cmd, cwd=None, check=True, capture=False):
    p = subprocess.run(
        cmd, cwd=cwd, text=True,
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.PIPE if capture else None,
    )
    if check and p.returncode != 0:
        msg = (p.stderr or p.stdout or "").strip() if capture else ""
        raise RuntimeError(f"命令失败 (rc={p.returncode}): {' '.join(cmd)}\n{msg}")
    return p


def git_apply(src_dir, patch_path, apply_it):
    run(["git", "apply", "--check", "--whitespace=nowarn", patch_path], cwd=src_dir, capture=True)
    if apply_it:
        run(["git", "apply", "--whitespace=nowarn", patch_path], cwd=src_dir, capture=True)


def parse_diff(patch_path):
    """返回 [(rel_path, added_lines, removed_lines, diff_segment_count), ...]"""
    files = {}
    order = []
    seg_count = collections.Counter()
    cur = None
    with open(patch_path, "r", encoding="utf-8", errors="replace") as f:
        for raw in f.read().splitlines():
            if raw.startswith("diff --git "):
                cur = None
            elif raw.startswith("+++ "):
                p = raw[4:].strip()
                if p == "/dev/null":
                    continue
                p = p[2:] if p.startswith("b/") else p
                seg_count[p] += 1
                if p not in files:
                    files[p] = ([], [])
                    order.append(p)
                cur = files[p]
            elif raw.startswith("--- "):
                continue
            elif cur is not None and raw.startswith("+") and not raw.startswith("+++"):
                cur[0].append(raw[1:])
            elif cur is not None and raw.startswith("-") and not raw.startswith("---"):
                cur[1].append(raw[1:])
    return [(p, files[p][0], files[p][1], seg_count[p]) for p in order]


def read_lines(path):
    if not os.path.isfile(path):
        return []
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        return f.read().splitlines()


def take_snapshot(src_dir):
    bg_lines = read_lines(os.path.join(src_dir, DETAIL_BG_REL))
    mc_txt = "\n".join(read_lines(os.path.join(src_dir, MOTION_COVER_REL)))
    return {
        "playlist_hero_sha": sha256_file(os.path.join(src_dir, PLAYLIST_HERO_REL))
        if os.path.isfile(os.path.join(src_dir, PLAYLIST_HERO_REL)) else None,
        "styleA_lines": collections.Counter(l.strip() for l in bg_lines if "styleA" in l),
        "mc_default_square_false": bool(re.search(r"var\s+squareCoverMode\s*=\s*false", mc_txt)),
    }


def check_tree_invariants(src_dir, snap_before, allow_protected):
    errors = []
    warnings = []
    after = take_snapshot(src_dir)

    if not allow_protected:
        # 1) 歌单页三件套本体文件哈希必须不变
        if snap_before["playlist_hero_sha"] is not None:
            if after["playlist_hero_sha"] != snap_before["playlist_hero_sha"]:
                errors.append(f"歌单页本体文件 {PLAYLIST_HERO_REL} 内容发生变化（内含 PlaylistSearchBar / PlaylistDetailHero / PlaylistPrimaryActions，约定不改本体）")

        # 2) .styleA 原有行不许删除或改写（按行多重集合包含判断，允许新增其他分支代码）
        bg_after_counter = collections.Counter(l.strip() for l in read_lines(os.path.join(src_dir, DETAIL_BG_REL)) if "styleA" in l)
        missing_styleA = snap_before["styleA_lines"] - bg_after_counter
        if missing_styleA:
            sample = list(missing_styleA.elements())[:3]
            errors.append(f"DetailArtworkBackground.swift 中原有 .styleA 相关行被删改：{sample}")

        # 3) NowPlayingMotionCover 的 squareCoverMode 默认必须仍为 false
        if snap_before["mc_default_square_false"] and not after["mc_default_square_false"]:
            errors.append("NowPlayingMotionCover.swift 的 squareCoverMode 默认值不再是 false（播放页默认视觉会受影响）")

        # 4) 播放页不得开启 squareCoverMode
        np_lines = read_lines(os.path.join(src_dir, NOWPLAYING_VIEW_REL))
        for l in np_lines:
            if re.search(r"squareCoverMode\s*:\s*true", l):
                errors.append(f"NowPlayingView.swift 出现 squareCoverMode: true：{l.strip()}")
                break

    return errors, warnings


def scan_added_lines(patch_paths, allow_protected=False, src_dir=None):
    errors = []
    warnings = []
    touched_swift = set()

    for pp in patch_paths:
        entries = parse_diff(pp)
        if not entries:
            warnings.append(f"{os.path.basename(pp)}: 未解析到 diff 段，请人工确认补丁非空且格式正确")
            continue
        for rel, added, removed, segs in entries:
            base = os.path.basename(rel)
            if not allow_protected:
                if rel == PLAYLIST_HERO_REL:
                    errors.append(f"{os.path.basename(pp)} 改到歌单页本体文件 {rel}（约定不改歌单三件套本体，如用户已明确同意请传 --allow-protected）")
                if base == "NowPlayingView.swift":
                    for line in added:
                        if re.search(r"squareCoverMode\s*:\s*true", line):
                            errors.append(f"{os.path.basename(pp)} 在 NowPlayingView.swift 新增 squareCoverMode: true：{line.strip()}")
                # 仅对单段补丁（非多轮拼接）额外看 styleA 删除行，避免拼接补丁跨补丁重排误报
                if base == "DetailArtworkBackground.swift" and segs == 1:
                    for line in removed:
                        if "styleA" in line:
                            errors.append(f"{os.path.basename(pp)} 删除/修改了 .styleA 相关行：{line.strip()[:90]}")
                            break

            for line in added:
                for rx, why in HARD_SYMBOL_RULES:
                    if rx.search(line):
                        errors.append(f"{os.path.basename(pp)} -> {rel} 命中 iOS 16 禁用符号：{line.strip()[:100]}\n    原因：{why}")

            joined_added = "\n".join(added)
            for m in re.finditer(r"\.onChange\(of:[^\n{]*\{\s*([^}\n]*?)\s+in\b", joined_added):
                params = m.group(1).strip()
                if params == "" or "," in params:
                    warnings.append(f"{os.path.basename(pp)} -> {rel} 的 .onChange(of:) 参数写法 ({params})："
                                    "iOS 16 只支持单参 (newValue in)，0 参/双参属于 iOS 17+ API，请人工核对")

            if base == "NowPlayingView.swift":
                warnings.append(f"{os.path.basename(pp)} 触碰了 NowPlayingView.swift：请确认仍保留 Build 9 真机认可的整页满版动效")

            if base.endswith(".swift"):
                touched_swift.add(rel)

    return errors, warnings, touched_swift


def run_swift_parse(src_dir, touched_swift):
    swiftc = shutil.which("swiftc")
    if not swiftc and os.path.exists("/Library/Developer/CommandLineTools/usr/bin/swiftc"):
        swiftc = "/Library/Developer/CommandLineTools/usr/bin/swiftc"
    existing = [os.path.join(src_dir, r) for r in sorted(touched_swift) if os.path.isfile(os.path.join(src_dir, r))]
    if not swiftc or not existing:
        if not swiftc:
            print("[INFO] 本机未找到 swiftc，跳过语法解析（不阻断；CI 会做完整类型检查）")
        return True
    p = subprocess.run([swiftc, "-frontend", "-parse", "-swift-version", "5"] + existing,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if p.returncode != 0:
        print(f"[FAIL] swiftc -frontend -parse 语法检查未通过：\n{p.stdout[-2000:]}")
        return False
    print(f"[OK] swiftc -parse 语法解析通过（{len(existing)} 个 Swift 文件；注意：-parse 只查语法，"
          "不查 SDK 类型可用性，iOS 16 兼容仍以禁用符号规则 + CI 类型检查为准）")
    return True


def parse_workflow_recipe(yml_text):
    m = re.search(r"^\s*UPSTREAM_SHA:\s*([0-9a-f]{40})\s*$", yml_text, re.M)
    if not m:
        raise RuntimeError("workflow 中未找到 UPSTREAM_SHA")
    upstream_sha = m.group(1)

    step_m = re.search(r"- name: Fetch upstream source.*?\n(.*?)\n      - name: ", yml_text, re.S)
    if not step_m:
        raise RuntimeError("workflow 中未找到 Fetch upstream source 步骤")
    # 先把反斜杠续行拼成单行，防止 cat/curl 跨行漏解析
    block = re.sub(r"\\\n\s*", " ", step_m.group(1))

    base_m = re.search(r'BASE_URL="([^"]+)"', block)
    if not base_m:
        raise RuntimeError("workflow 中未找到 BASE_URL")
    base_url = base_m.group(1).rstrip("/")

    v2_m = re.search(r'V2_PATCH="\$GITHUB_WORKSPACE/([^"]+)"', block)
    if not v2_m:
        raise RuntimeError("workflow 中未找到 V2_PATCH 路径")
    v2_rel = v2_m.group(1)

    sha_map = dict(re.findall(r'([A-Z0-9]+)_SHA="([0-9a-f]{64})"', block))
    local_map = dict(re.findall(r'([A-Z0-9_]+)="\$GITHUB_WORKSPACE/([^"]+)"', block))
    remote_map = {}
    for m2 in re.finditer(r'curl -fsSL --retry \d+ "\$BASE_URL/([^"]+)" -o "\$([A-Z0-9_]+)"', block):
        remote_map[m2.group(2)] = m2.group(1)

    concat_map = {}
    for line in block.splitlines():
        cm = re.search(r'^\s*cat\s+(.+?)\s*>\s*"\$([A-Z0-9_]+)"', line)
        if cm:
            parts = re.findall(r'"\$GITHUB_WORKSPACE/([^"]+)"', cm.group(1))
            if parts:
                concat_map[cm.group(2)] = parts

    apply_vars = []
    for m3 in re.finditer(r'git apply --whitespace=nowarn "\$([A-Z0-9_]+)"', block):
        v = m3.group(1)
        if v != "V2_PATCH" and v not in apply_vars:
            apply_vars.append(v)

    patches = []
    for var in apply_vars:
        if var == "INC_PATCH":
            key = "INC"
        elif var == "FIX_PATCH":
            key = "FIX"
        else:
            mm = re.match(r"FIX([A-Z0-9]+)_PATCH", var)
            if not mm:
                raise RuntimeError(f"无法识别补丁变量 {var} 对应的 SHA 名，请更新 preflight 解析规则")
            key = "FIX" + mm.group(1)
        if key not in sha_map:
            raise RuntimeError(f"workflow 中缺少 {key}_SHA，拒绝跳过校验")
        expected = sha_map[key]
        if var == "INC_PATCH":
            patches.append((var, "manifest", None, expected))
        elif var in local_map:
            patches.append((var, "local", local_map[var], expected))
        elif var in remote_map:
            patches.append((var, "remote", remote_map[var], expected))
        elif var in concat_map:
            patches.append((var, "concat", concat_map[var], expected))
        else:
            raise RuntimeError(f"无法确定补丁 {var} 的来源方式，拒绝猜测")

    return upstream_sha, base_url, v2_rel, patches


def fetch(url, dest):
    run(["curl", "-fsSL", "--retry", "4", "--connect-timeout", "20", "--max-time", "300", "-L", url, "-o", dest],
        capture=True)
    return dest


def content_digest(root_dir):
    h = hashlib.sha256()
    entries = []
    for r, dirs, names in os.walk(root_dir):
        if ".git" in dirs:
            dirs.remove(".git")
        for n in names:
            full = os.path.join(r, n)
            rel = os.path.relpath(full, root_dir).replace(os.sep, "/")
            entries.append((rel, full))
    entries.sort(key=lambda x: x[0])
    for rel, full in entries:
        with open(full, "rb") as f:
            data = f.read()
        h.update(rel.encode("utf-8") + b"\0" + hashlib.sha256(data).hexdigest().encode("ascii") + b"\n")
    return h.hexdigest(), len(entries)


def main():
    args = sys.argv[1:]
    repo_root = DEFAULT_ROOT
    repo_root_explicit = False
    recipe_ref = RECIPE_BRANCH
    upstream_tarball = os.environ.get("CODA_UPSTREAM_TARBALL", "")
    allow_protected = False
    keep_work = False
    scan_only = False
    patch_args = []

    i = 0
    while i < len(args):
        a = args[i]
        if a == "--repo-root":
            i += 1
            repo_root = os.path.abspath(args[i])
            repo_root_explicit = True
        elif a == "--recipe-ref":
            i += 1
            recipe_ref = args[i]
        elif a == "--upstream-tarball":
            i += 1
            upstream_tarball = os.path.abspath(args[i])
        elif a == "--allow-protected":
            allow_protected = True
        elif a == "--keep-work":
            keep_work = True
        elif a == "--scan-only":
            scan_only = True
        elif a in ("-h", "--help"):
            print(__doc__)
            return 0
        else:
            patch_args.append(os.path.abspath(a))
        i += 1

    for p in patch_args:
        if not os.path.isfile(p):
            print(f"[FAIL] 找不到补丁文件: {p}")
            return 1

    if scan_only:
        print("模式：仅快速静态扫描（不做基线重建与 git apply 试打）")
        errors, warnings, touched_swift = scan_added_lines(patch_args, allow_protected=allow_protected)
        for e in errors:
            print(f"[FAIL] {e}")
        if not errors:
            print(f"[OK] 静态扫描通过（{len(patch_args)} 个补丁）")
        for w in warnings:
            print(f"[WARN] {w}")
        print("[INFO] --scan-only 未试打补丁；完整校验（git apply 试打 + 歌单本体哈希/.styleA/播放页满版终态检查）请去掉 --scan-only 运行")
        return 0 if not errors else 1

    work = tempfile.mkdtemp(prefix="coda-preflight-")
    ok = False
    try:
        yml_path = os.path.join(repo_root, ".github", "workflows", "build-ios-v2.yml")
        if not os.path.isfile(yml_path):
            if repo_root_explicit:
                raise RuntimeError(f"--repo-root 指定目录找不到 CI workflow: {yml_path}")
            print(f"[..] 当前未在配方仓库目录内，自动拉取远端配方快照：{RECIPE_REPO}（ref={recipe_ref}）...")
            if re.fullmatch(r"[0-9a-fA-F]{40}", recipe_ref):
                recipe_commit = recipe_ref.lower()
            else:
                ls = run(["git", "ls-remote", f"https://github.com/{RECIPE_REPO}.git", recipe_ref], capture=True).stdout.splitlines()
                exact = [ln for ln in ls if ln.endswith(f"refs/heads/{recipe_ref}") or ln.endswith(f"refs/tags/{recipe_ref}")]
                chosen = exact or ls
                if not chosen:
                    raise RuntimeError(f"远端找不到配方分支/引用: {recipe_ref}")
                recipe_commit = chosen[0].split()[0]
            rtb = os.path.join(work, "recipe.tar.gz")
            fetch(f"https://codeload.github.com/{RECIPE_REPO}/tar.gz/{recipe_commit}", rtb)
            rdir = os.path.join(work, "recipe")
            os.makedirs(rdir, exist_ok=True)
            run(["tar", "-xzf", rtb, "-C", rdir, "--strip-components=1"], capture=True)
            repo_root = rdir
            yml_path = os.path.join(repo_root, ".github", "workflows", "build-ios-v2.yml")
            if not os.path.isfile(yml_path):
                raise RuntimeError(f"远端配方快照中缺少 CI workflow: {yml_path}")
            print(f"[OK] 远端配方快照就绪（commit {recipe_commit}）")

        with open(yml_path, "r", encoding="utf-8") as f:
            yml_text = f.read()
        upstream_sha, base_url, v2_rel, recipe = parse_workflow_recipe(yml_text)

        print(f"CI 配方：上游 {UPSTREAM_REPO}@{upstream_sha[:12]}，V2 基础补丁 + 带 sha256 校验补丁 {len(recipe)} 个")
        tb = upstream_tarball
        if not tb:
            tb = os.path.join(work, "upstream.tar.gz")
            print("[..] 下载上游源码 tar.gz ...")
            fetch(f"https://codeload.github.com/{UPSTREAM_REPO}/tar.gz/{upstream_sha}", tb)
        src = os.path.join(work, "src")
        os.makedirs(src, exist_ok=True)
        run(["tar", "-xzf", tb, "-C", src, "--strip-components=1"], capture=True)
        run(["git", "init", "-q"], cwd=src, capture=True)

        v2_path = os.path.join(repo_root, v2_rel)
        if not os.path.isfile(v2_path):
            raise RuntimeError(f"仓库缺少 {v2_rel}")
        print(f"[OK] V2 基础补丁 sha256={sha256_file(v2_path)}（workflow 未固定此项 sha，已记录供核对）")
        git_apply(src, v2_path, apply_it=True)
        print("[OK] 01-v2-motion.patch 干净打上")

        parts_dir = os.path.join(work, "inc-parts")
        os.makedirs(parts_dir, exist_ok=True)
        for var, kind, val, expected in recipe:
            if kind == "local":
                pfile = os.path.join(repo_root, val)
                if not os.path.isfile(pfile):
                    raise RuntimeError(f"{var} 对应本地补丁不存在: {val}")
            elif kind == "remote":
                pfile = os.path.join(work, f"{var}.patch")
                fetch(f"{base_url}/{val}", pfile)
            elif kind == "concat":
                pfile = os.path.join(work, f"{var}.patch")
                with open(pfile, "wb") as out:
                    for part in val:
                        pp = os.path.join(repo_root, part)
                        if not os.path.isfile(pp):
                            raise RuntimeError(f"{var} 拼接分片缺失: {part}")
                        with open(pp, "rb") as inf:
                            out.write(inf.read())
            elif kind == "manifest":
                mdest = os.path.join(parts_dir, "manifest.txt")
                fetch(f"{base_url}/manifest.txt", mdest)
                pfile = os.path.join(work, "v2.1-incremental.patch")
                with open(pfile, "wb") as out:
                    with open(mdest, "r", encoding="utf-8") as mf:
                        for ln in mf.read().splitlines():
                            ln = ln.strip()
                            if not ln:
                                continue
                            part_local = os.path.join(parts_dir, ln)
                            fetch(f"{base_url}/{ln}", part_local)
                            with open(part_local, "rb") as inf:
                                out.write(inf.read())
            else:
                raise RuntimeError(f"未知补丁来源类型: {kind}")

            actual = sha256_file(pfile)
            if actual != expected:
                print(f"[FAIL] {var} sha256 不符！期望 {expected}，实际 {actual}（推送字节偏差或补丁被改）")
                return 1
            if kind == "manifest":
                label = "manifest 分片拼接"
            elif kind == "concat":
                label = "+".join(os.path.basename(x) for x in val)
            else:
                label = val
            git_apply(src, pfile, apply_it=True)
            print(f"[OK] {label} sha256={actual[:12]}… 干净打上")

        digest, nfiles = content_digest(src)
        run(["git", "add", "-A"], cwd=src, capture=True)
        tree_hash = run(["git", "write-tree"], cwd=src, capture=True).stdout.strip()
        print(f"[OK] 基线重建完成：{nfiles} 个文件")
        print(f"     content_digest(sha256)= {digest}")
        print(f"     git write-tree         = {tree_hash}")
        ok = True

        if ok and patch_args:
            snap_before = take_snapshot(src)
            print(f"[..] 开始依次试打并检查 {len(patch_args)} 个新增补丁...")
            all_added_errors = []
            all_added_warnings = []
            touched_all = set()
            for pp in patch_args:
                print(f"--- 试打补丁: {pp} (sha256={sha256_file(pp)}) ---")
                try:
                    git_apply(src, pp, apply_it=True)
                    print("[OK] git apply --check 与实际 apply 干净通过")
                except Exception as e:
                    print(f"[FAIL] 补丁无法在当前基线上干净应用（基线不对或重复打旧补丁）: {e}")
                    ok = False
                    break
                e2, w2, t2 = scan_added_lines([pp], allow_protected=allow_protected, src_dir=src)
                all_added_errors.extend(e2)
                all_added_warnings.extend(w2)
                touched_all |= t2

            inv_errors, _ = check_tree_invariants(src, snap_before, allow_protected)
            for e in all_added_errors + inv_errors:
                print(f"[FAIL] {e}")
            for w in all_added_warnings:
                print(f"[WARN] {w}")
            if all_added_errors or inv_errors:
                ok = False
            elif ok:
                print(f"[OK] 补丁应用后树状态红线校验通过（歌单本体未变 / .styleA 原行保留 / 播放页 squareCoverMode 默认 false 且未开启）")
                digest2, _ = content_digest(src)
                print(f"     叠加新补丁后 content_digest(sha256)= {digest2}")
                if not run_swift_parse(src, touched_all):
                    ok = False
    except Exception as e:
        print(f"[FAIL] 基线重建或试打过程异常: {e}")
        ok = False
    finally:
        if keep_work:
            print(f"[INFO] --keep-work 已指定，临时目录保留在: {work}")
        else:
            shutil.rmtree(work, ignore_errors=True)
            print("[OK] 临时重建目录已自动清理")

    print("=" * 60)
    print("PREFLIGHT PASS：所执行检查全部通过" if ok else "PREFLIGHT FAIL：存在未通过项，禁止推送触发 CI")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
PYEOF
