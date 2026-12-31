#!/usr/bin/env bash
# 推送后逐字节核对远端文件：按 commit SHA 从 raw.githubusercontent.com 拉取并与本地 cmp。
# 用法：
#   bash scripts/verify-remote.sh <commit_sha> <本地文件> <仓库内路径> [<本地文件2> <仓库内路径2> ...]
# 可选环境变量：GH_REPO="owner/repo"（默认 mow912026-afk/coda-ios-motion）
# 退出码：0 = 全部逐字节一致；1 = 任一字节不一致或下载失败（绝不自动忽略差异去触发 CI）。
set -euo pipefail

if [ "$#" -lt 3 ] || [ $(( ($# - 1) % 2 )) -ne 0 ]; then
  echo "用法: $0 <commit_sha> <本地文件> <仓库内路径> [<本地文件2> <仓库内路径2> ...]" >&2
  exit 1
fi

SHA="$1"
shift
REPO="${GH_REPO:-mow912026-afk/coda-ios-motion}"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/coda-verify-remote.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

fail=0
idx=0
while [ "$#" -gt 0 ]; do
  local_file="$1"
  repo_path="$2"
  shift 2
  idx=$((idx + 1))
  out="$TMP_DIR/$idx.bin"
  if [ ! -f "$local_file" ]; then
    echo "[FAIL] 本地文件不存在: $local_file"
    fail=1
    continue
  fi
  if ! curl -fsSL --retry 4 --connect-timeout 15 --max-time 90 \
      "https://raw.githubusercontent.com/${REPO}/${SHA}/${repo_path}?cb=$(date +%s)-${idx}" -o "$out"; then
    echo "[FAIL] 拉取远端文件失败: $repo_path @ ${SHA}"
    fail=1
    continue
  fi
  if cmp -s "$local_file" "$out"; then
    SIZE=$(wc -c < "$out" | tr -d ' ')
    if command -v sha256sum >/dev/null 2>&1; then
      SHA256=$(sha256sum "$out" | awk '{print $1}')
    else
      SHA256=$(shasum -a 256 "$out" | awk '{print $1}')
    fi
    echo "[OK] cmp 逐字节一致: $repo_path (${SIZE} B, sha256=${SHA256})"
  else
    echo "[FAIL] 远端与本地不一致: $repo_path（本地 $(wc -c < "$local_file" | tr -d ' ') B，远端 $(wc -c < "$out" | tr -d ' ') B）"
    diff -u "$local_file" "$out" | head -n 30 || true
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "VERIFY REMOTE FAIL：不要推送触发 CI 的文件，先修正差异！"
  exit 1
fi
echo "VERIFY REMOTE PASS：全部文件按 commit SHA 拉取比对逐字节一致"
