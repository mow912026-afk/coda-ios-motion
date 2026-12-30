#!/usr/bin/env bash
set -uo pipefail

STATE_TEXT="${1:-UNKNOWN}"
{
  echo "# Build Status"
  echo ""
  echo "- state: $STATE_TEXT"
  echo "- run_id: ${GITHUB_RUN_ID:-}"
  echo "- run_number: ${GITHUB_RUN_NUMBER:-}"
  echo "- commit: ${GITHUB_SHA:-}"
  echo "- updated_utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "- run_url: https://github.com/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}"
  echo ""
  if [ -f "${RUNNER_TEMP:-/tmp}/xcodebuild.log" ]; then
    echo "## Compile errors (first 60)"
    echo '```'
    grep -E "error:" "$RUNNER_TEMP/xcodebuild.log" | head -n 60 || true
    echo '```'
    echo "## Log tail (last 80 lines)"
    echo '```'
    tail -n 80 "$RUNNER_TEMP/xcodebuild.log" || true
    echo '```'
  fi
} > "$RUNNER_TEMP/BUILD_STATUS.md"

B64=$(base64 < "$RUNNER_TEMP/BUILD_STATUS.md" | tr -d '\n')

MAIN_SHA=$(gh api "repos/$GITHUB_REPOSITORY/git/ref/heads/main" --jq '.object.sha' 2>/dev/null || true)
if [ ${#MAIN_SHA} -eq 40 ]; then
  gh api -X POST "repos/$GITHUB_REPOSITORY/git/refs" -f ref="refs/heads/build-status" -f sha="$MAIN_SHA" >/dev/null 2>&1 || true
fi

EXISTING_SHA=$(gh api "repos/$GITHUB_REPOSITORY/contents/BUILD_STATUS.md?ref=build-status" --jq '.sha' 2>/dev/null || true)
if [ ${#EXISTING_SHA} -eq 40 ]; then
  gh api -X PUT "repos/$GITHUB_REPOSITORY/contents/BUILD_STATUS.md" \
    -f message="ci: update build status" -f branch="build-status" -f sha="$EXISTING_SHA" -f content="$B64" >/dev/null || true
else
  gh api -X PUT "repos/$GITHUB_REPOSITORY/contents/BUILD_STATUS.md" \
    -f message="ci: init build status" -f branch="build-status" -f content="$B64" >/dev/null || true
fi
