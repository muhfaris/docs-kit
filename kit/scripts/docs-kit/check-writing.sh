#!/bin/sh
# docs-kit: checks docs against docs/WRITING.md with Vale.
# Errors fail; warnings are shown but do not fail.
#
#   ./scripts/docs-kit/check-writing.sh          only the docs changed on this branch (the default, and CI)
#   ./scripts/docs-kit/check-writing.sh --all    every doc
#   ./scripts/docs-kit/check-writing.sh --kit    also the kit-owned files (for the docs-kit repo itself)
#   ./scripts/docs-kit/check-writing.sh <file>…  only these files
#
# Not checked:
#   - kit-owned files (listed in .docs-kit-manifest): the kit checks them in its own repo
#   - docs/WRITING.md (bad examples on purpose), docs/_templates/, docs/plans/
#   - WRITING_SKIP in .workflow.conf: this project's own list, for example
#     WRITING_SKIP='docs/PRD.md docs/imported/*'
#   - project folders with "Check writing: no" in docs/MAP.md (marketing, brand)
# POSIX sh, so it runs in the jdkato/vale image (CI installs git there).
set -eu

if ! command -v vale >/dev/null 2>&1; then
  echo "check-writing: vale not installed, skipping (CI runs it). Install: https://vale.sh/docs/install"
  exit 0
fi

mode=changed; kit=no; files_arg=""
for a in "$@"; do
  case "$a" in
    --all) mode=all ;;
    --kit) kit=yes ;;
    -*) echo "check-writing: unknown option $a" >&2; exit 2 ;;
    *) mode=files; files_arg="$files_arg
$a" ;;
  esac
done

skip_globs=""
if [ -f .workflow.conf ]; then
  skip_globs=$(sed -n "s/^WRITING_SKIP='\(.*\)'[[:space:]]*\$/\1/p" .workflow.conf | tail -1)
fi
# Project folders with "Check writing: no" in docs/MAP.md (comments are not rows).
if [ -f docs/MAP.md ]; then
  map_skip=$(awk '{ s = s $0 "\n" } END { while ((i = index(s, "<!--")) > 0) { j = index(substr(s, i), "-->"); if (j == 0) { s = substr(s, 1, i - 1); break }; s = substr(s, 1, i - 1) substr(s, i + j + 2) }; printf "%s", s }' docs/MAP.md |
    awk -F'|' '$2 ~ /`docs\/[^`]+`/ { c = $(NF-1); gsub(/[ \t`*]/, "", c); if (tolower(c) == "no") { d = $2; gsub(/[ \t`]/, "", d); sub(/\/$/, "", d); print d "/*" } }')
  skip_globs="$skip_globs $map_skip"
fi

# Worktrees inside this folder (WORKTREE_ROOT='.worktrees'): their files are copies, skip them.
wt_dirs=$(here=$(pwd -P); git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' |
  while IFS= read -r p; do case "$p" in "$here"/*) printf '%s\n' "${p#"$here"/}" ;; esac; done)

# Docs that follow WRITING.md.
in_scope() {
  case "$1" in
    AGENTS.md|*/AGENTS.md|docs/*.md|.agents/skills/*/SKILL.md) ;;
    *) return 1 ;;
  esac
  case "$1" in
    docs/WRITING.md|docs/_templates/*|docs/plans/*|*/_template.md|node_modules/*|vendor/*) return 1 ;;
  esac
  # Manifest lines: "<checksum>  <path>" (1.11.0+) or "<path>" (1.10.x).
  if [ "$kit" = no ] && [ -f .docs-kit-manifest ] && grep -v '^#' .docs-kit-manifest | awk '{print $NF}' | grep -qxF "$1"; then return 1; fi
  for w in $wt_dirs; do
    case "$1" in "$w"/*) return 1 ;; esac
  done
  for g in $skip_globs; do
    # shellcheck disable=SC2254
    case "$1" in $g) return 1 ;; esac
  done
  [ -f "$1" ]
}

case "$mode" in
  all)
    candidates=$( { [ -f AGENTS.md ] && echo AGENTS.md
      find . -name AGENTS.md -not -path './AGENTS.md' -not -path './node_modules/*' -not -path './vendor/*' -not -path './.git/*'
      [ -d docs ] && find docs -name '*.md'
      [ -d .agents/skills ] && find .agents/skills -name SKILL.md
    } | sed 's#^\./##' | sort -u) ;;
  files)
    candidates=$(printf '%s\n' "$files_arg" | sed '/^$/d; s#^\./##') ;;
  changed)
    BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
    BASE="${BASE:-origin/main}"
    if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
      echo "check-writing: base $BASE not found. Use --all, or set BASE=<branch>."
      exit 0
    fi
    candidates=$( { git diff --name-only --diff-filter=d "$BASE"...HEAD
      git diff --name-only --diff-filter=d
      git diff --name-only --diff-filter=d --cached
      git ls-files --others --exclude-standard
    } | sort -u) ;;
esac

files=""
for f in $candidates; do
  if in_scope "$f"; then files="$files $f"; fi
done

if [ -z "$files" ]; then
  echo "check-writing: no docs to check ($mode)"
  exit 0
fi
echo "check-writing: $(echo $files | wc -w | tr -d ' ') doc(s) ($mode)"
# shellcheck disable=SC2086
vale --no-wrap $files
