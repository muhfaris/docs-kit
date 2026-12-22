#!/usr/bin/env bash
# docs-kit: hotfixes in the production branch that the development branch does not
# have yet. Code and docs. A warning only: it never fails (except with --strict).
#
#   ./scripts/docs-kit/check-hotfix.sh             check for the current branch
#   ./scripts/docs-kit/check-hotfix.sh --fetch     git fetch first
#   ./scripts/docs-kit/check-hotfix.sh --branches  print "<production> <development>"
#   ./scripts/docs-kit/check-hotfix.sh --strict    exit 1 when hotfixes are missing
#
# On the production or development branch: lists the commits that are in production
# but not in development ("merge production into development").
# On any other branch (a feature): lists the commits in production that this branch
# does not have, and marks the ones that change the same files as this branch
# ("adjust the feature to the hotfix").
# Cherry-picked commits count as present (same change, other hash).
#
# Branches: PROD_BRANCH and DEV_BRANCH in .workflow.conf. Empty = the first one that
# exists: main, master / dev, development, staging, stg (from LONG_LIVED_BRANCHES if
# it names one). No development branch = nothing to check.
set -uo pipefail

fetch=no; only_branches=no; strict=no
for a in "$@"; do
  case "$a" in
    --fetch) fetch=yes ;;
    --branches) only_branches=yes ;;
    --strict) strict=yes ;;
    *) sed -n '2,20p' "$0"; exit 2 ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "check-hotfix: not in a git repository"; exit 0; }
# With --fetch, branch names come from the remote (CI often has only its own branch).
remote_heads=""
[ "$fetch" = yes ] && remote_heads=$(git ls-remote --heads origin 2>/dev/null | sed 's#.*refs/heads/##')

conf() { [ -f .workflow.conf ] && sed -n "s/^$1='\\(.*\\)'[[:space:]]*\$/\\1/p" .workflow.conf | tail -1; }
# A branch as a ref: origin/<b> if it exists, else the local <b>.
ref() {
  if git rev-parse -q --verify "refs/remotes/origin/$1" >/dev/null; then echo "origin/$1"
  elif git rev-parse -q --verify "refs/heads/$1" >/dev/null; then echo "$1"
  fi
}
pick() {
  local set="$1" names="$2" b
  for b in $names; do
    if [ -n "$set" ]; then case " $set " in *" $b "*) echo "$b"; return ;; esac
    elif [ -n "$(ref "$b")" ] || grep -qxF "$b" <<<"$remote_heads"; then echo "$b"; return
    fi
  done
}
long=$(conf LONG_LIVED_BRANCHES)
PROD=$(conf PROD_BRANCH); [ -n "$PROD" ] || PROD=$(pick "$long" "main master")
[ -n "$PROD" ] || PROD=$(pick "" "main master")
DEV=$(conf DEV_BRANCH); [ -n "$DEV" ] || DEV=$(pick "$long" "dev development staging stg")
[ -n "$DEV" ] || DEV=$(pick "" "dev development staging stg")

if [ "$only_branches" = yes ]; then echo "${PROD:--} ${DEV:--}"; exit 0; fi
if [ -z "$PROD" ] || [ -z "$DEV" ] || [ "$PROD" = "$DEV" ]; then
  echo "check-hotfix: no production and development branch pair (${PROD:-none}, ${DEV:-none}), skipping"; exit 0
fi
if [ "$fetch" = yes ]; then
  git fetch -q origin "+refs/heads/$PROD:refs/remotes/origin/$PROD" "+refs/heads/$DEV:refs/remotes/origin/$DEV" 2>/dev/null || true
fi
P=$(ref "$PROD"); D=$(ref "$DEV")
if [ -z "$P" ] || [ -z "$D" ]; then
  echo "check-hotfix: branch $PROD or $DEV not found here (run with --fetch), skipping"; exit 0
fi

cur=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
[ -n "${CI_COMMIT_REF_NAME:-}" ] && cur="$CI_COMMIT_REF_NAME"
[ -n "${GITHUB_HEAD_REF:-}" ] && cur="$GITHUB_HEAD_REF"
[ -z "${GITHUB_HEAD_REF:-}" ] && [ -n "${GITHUB_REF_NAME:-}" ] && cur="$GITHUB_REF_NAME"

# Commits in production that $1 does not have. A commit whose files are already the
# same in both (for example a squash-merged release) does not count.
missing() {
  local target="$1" h f same
  git log --cherry-pick --right-only --no-merges --format='%h' "$target...$P" | while read -r h; do
    same=yes
    for f in $(git diff-tree --no-commit-id --name-only -r "$h"); do
      git diff --quiet "$target" "$P" -- "$f" || { same=no; break; }
    done
    [ "$same" = no ] && echo "$h"
  done
}
show() {  # <commit> [files to mark]
  local h="$1" mine="${2:-}" files f out=""
  files=$(git diff-tree --no-commit-id --name-only -r "$h")
  for f in $files; do
    if [ -n "$mine" ] && grep -qxF "$f" <<<"$mine"; then out="$out $f (yours too)"; else out="$out $f"; fi
  done
  printf '    %s %s\n      %s\n' "$h" "$(git log -1 --format=%s "$h" | cut -c1-70)" "${out# }"
}

# A branch whose MR goes to production (a hotfix): after the merge, development needs it too.
target="${TARGET:-${CI_MERGE_REQUEST_TARGET_BRANCH_NAME:-}}"
if [ "$target" = "$PROD" ] && [ "$cur" != "$DEV" ] && [ "$cur" != "$PROD" ]; then
  own=$(git rev-list --no-merges "$P..HEAD")
  todo=$(git log --cherry-pick --right-only --no-merges --format='%H' "$D...HEAD" | grep -xFf <(printf '%s\n' "$own") || true)
  if [ -n "$todo" ]; then
    echo "! This branch goes to $PROD. After the merge, bring these commits to $DEV too:"
    for h in $todo; do show "$(git rev-parse --short "$h")"; done
    echo "  Merge $PROD into $DEV, or cherry-pick them (docs/WORKFLOW.md). Then features on $DEV adjust to them."
  fi
fi

case "$cur" in
  "$PROD"|"$DEV"|HEAD)
    list=$(missing "$D")
    if [ -z "$list" ]; then echo "✓ check-hotfix: $DEV has every hotfix of $PROD"; exit 0; fi
    echo "! $(wc -l <<<"$list" | tr -d ' ') hotfix commit(s) in $PROD are not in $DEV:"
    for h in $list; do show "$h"; done
    echo "  Merge $PROD into $DEV (or cherry-pick them, as docs/WORKFLOW.md says)."
    echo "  Features in progress on $DEV must then be adjusted to these changes."
    ;;
  *)
    list=$(missing HEAD)
    if [ -z "$list" ]; then echo "✓ check-hotfix: this branch has every hotfix of $PROD"; exit 0; fi
    base=$(git merge-base "$D" HEAD 2>/dev/null || git merge-base "$P" HEAD)
    mine=$( { git diff --name-only "$base" HEAD; git diff --name-only; git diff --name-only --cached; } | sort -u)
    hit=""; other=""
    for h in $list; do
      if git diff-tree --no-commit-id --name-only -r "$h" | grep -qxFf <(printf '%s\n' "$mine"); then hit="$hit $h"; else other="$other $h"; fi
    done
    if [ -n "$hit" ]; then
      echo "! This branch changes files that a hotfix in $PROD also changed. Adjust the feature:"
      for h in $hit; do show "$h" "$mine"; done
    fi
    if [ -n "$other" ]; then
      echo "! Other hotfix commits in $PROD that this branch does not have yet:"
      for h in $other; do show "$h"; done
    fi
    if [ -n "$(missing "$D")" ]; then
      echo "  First merge $PROD into $DEV. Then update this branch from $DEV (rebase or merge)."
    else
      echo "  $DEV has them already: update this branch from $DEV (rebase or merge)."
    fi
    echo "  Read each hotfix (git show <commit>), also its docs, and adjust the feature and its plan."
    ;;
esac
[ "$strict" = yes ] && exit 1
exit 0
