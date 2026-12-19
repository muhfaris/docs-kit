#!/usr/bin/env bash
# docs-kit: stops a push when a branch being pushed has uncommitted changes in
# any worktree (the developer's folder or an ai-/dev- worktree).
# Why: the AI can edit files in its worktree but run `git push` from another
# folder. The push then sends the branch without the code.
#
# Used by scripts/docs-kit/git-hooks/pre-push, which passes git's pre-push lines on stdin:
#   <local ref> <local sha> <remote ref> <remote sha>
# By hand: ./scripts/docs-kit/check-push.sh <branch>
set -euo pipefail

branches=()
if [ $# -gt 0 ]; then
  branches=("$@")
else
  while read -r local_ref _ _ _; do
    case "$local_ref" in refs/heads/*) branches+=("${local_ref#refs/heads/}") ;; esac
  done
fi
[ ${#branches[@]} -gt 0 ] || exit 0

fail=0
# Every worktree and the branch it has checked out.
wt_list=$(git worktree list --porcelain | awk '
  /^worktree /{p=substr($0,10)} /^branch /{print substr($0,19)"\t"p}')

for b in "${branches[@]}"; do
  while IFS=$'\t' read -r wb path; do
    [ "$wb" = "$b" ] || continue
    dirty=$(git -C "$path" status --porcelain 2>/dev/null || true)
    if [ -n "$dirty" ]; then
      echo "✗ Branch '$b' has uncommitted changes in $path:"
      printf '%s\n' "$dirty" | head -8 | sed 's/^/    /'
      n=$(printf '%s\n' "$dirty" | wc -l | tr -d ' '); [ "$n" -le 8 ] || echo "    ... and $((n-8)) more"
      echo "  Commit them first: git -C \"$path\" add -A && git -C \"$path\" commit"
      fail=1
    fi
  done <<<"$wt_list"
done

exit "$fail"
