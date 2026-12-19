#!/bin/sh
# docs-kit: checks branch rules from .workflow.conf.
#   1. branch name format
#   2. the branch started from the right base branch
#   3. the MR goes to an allowed target branch
#   4. commit message format
#   5. cherry-pick branches only contain `git cherry-pick -x` commits
# The script is kit-owned (same everywhere). The rules are in .workflow.conf
# (project-owned), so each project can have different rules.
#
# Local use: TARGET=staging ./scripts/docs-kit/check-workflow.sh   (TARGET is optional)
# In GitLab MR pipelines and GitHub PR workflows, the source and target branch come from CI variables.
set -eu

CONF=".workflow.conf"
[ -f "$CONF" ] || { echo "check-workflow: no $CONF, skipping"; exit 0; }

# Read KEY='value' lines without running the file as code.
get() { sed -n "s/^$1='\(.*\)'[[:space:]]*$/\1/p" "$CONF" | tail -1; }
BRANCH_PATTERN=$(get BRANCH_PATTERN)
COMMIT_PATTERN=$(get COMMIT_PATTERN)
LONG_LIVED=$(get LONG_LIVED_BRANCHES)
CHERRY_PICK_BRANCH=$(get CHERRY_PICK_BRANCH)
REMOTE=$(get REMOTE); REMOTE=${REMOTE:-origin}

# Source and target of the MR (GitLab) or PR (GitHub); locally: the current branch, TARGET from env.
SOURCE="${CI_MERGE_REQUEST_SOURCE_BRANCH_NAME:-${GITHUB_HEAD_REF:-${SOURCE:-$(git rev-parse --abbrev-ref HEAD)}}}"
TARGET="${CI_MERGE_REQUEST_TARGET_BRANCH_NAME:-${GITHUB_BASE_REF:-${TARGET:-}}}"
fail=0
err() { echo "✗ $*"; fail=1; }
trim() { printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# A long-lived branch as a git ref: prefer the remote copy.
ref() { if git rev-parse --verify -q "$REMOTE/$1" >/dev/null 2>&1; then echo "$REMOTE/$1"; else echo "$1"; fi; }
exists() { git rev-parse --verify -q "$(ref "$1")" >/dev/null 2>&1; }

is_long_lived=0
for b in $LONG_LIVED; do [ "$SOURCE" = "$b" ] && is_long_lived=1; done
if [ "$is_long_lived" -eq 1 ] && [ -z "$TARGET" ]; then
  echo "check-workflow: on long-lived branch '$SOURCE', nothing to check"; exit 0
fi

# Branch rules: the lines inside BRANCH_RULES='...' have the format
#   <source branch regex> :: <must start from, or -> :: <allowed MR targets>
sed -n "/^BRANCH_RULES='/,/'[[:space:]]*$/p" "$CONF" \
  | sed "s/^BRANCH_RULES='//; s/'[[:space:]]*$//" \
  | grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' > "$tmp/rules" || true

matched=""
while IFS= read -r line; do
  re=$(trim "${line%% :: *}")
  if printf '%s\n' "$SOURCE" | grep -Eq "$re"; then matched="$line"; break; fi
done < "$tmp/rules"

# 1. Branch name
if [ "$is_long_lived" -eq 0 ] && [ -n "$BRANCH_PATTERN" ] \
   && ! printf '%s\n' "$SOURCE" | grep -Eq "$BRANCH_PATTERN"; then
  err "Branch '$SOURCE' does not match $BRANCH_PATTERN (see docs/WORKFLOW.md)"
fi
if [ -s "$tmp/rules" ] && [ -z "$matched" ]; then
  err "No BRANCH_RULES line in .workflow.conf matches branch '$SOURCE' (see docs/WORKFLOW.md)"
fi

if [ -n "$matched" ]; then
  rest="${matched#* :: }"
  base=$(trim "${rest%% :: *}")
  targets=$(trim "${rest#* :: }")

  # 2. Started from the right base. A branch that started from the wrong
  #    long-lived branch carries commits that are on that branch but not on
  #    its base (for example: unreleased staging work inside a main fix).
  if [ "$base" != "-" ] && [ "$is_long_lived" -eq 0 ]; then
    if exists "$base"; then
      git rev-list HEAD "^$(ref "$base")" | sort > "$tmp/mine"
      for other in $LONG_LIVED; do
        [ "$other" = "$base" ] && continue
        exists "$other" || continue
        git rev-list "$(ref "$other")" "^$(ref "$base")" | sort > "$tmp/other"
        n=$(comm -12 "$tmp/mine" "$tmp/other" | wc -l | tr -d ' ')
        if [ "$n" -gt 0 ]; then
          err "Branch '$SOURCE' must start from '$base', but it has $n commit(s) from '$other' that are not in '$base'. Create the branch again from '$base' (see docs/WORKFLOW.md)."
        fi
      done
    else
      echo "check-workflow: base branch '$base' not found, skipping the start-point check"
    fi
  fi

  # 3. MR target
  if [ -n "$TARGET" ]; then
    ok=0
    for t in $targets; do [ "$t" = "$TARGET" ] && ok=1; done
    [ "$ok" -eq 1 ] || err "Branch '$SOURCE' can only have an MR/PR to: $targets (this one goes to '$TARGET'). See docs/WORKFLOW.md."
  fi
fi

# 4 + 5. Commits on this branch (only for short-lived branches).
if [ "$is_long_lived" -eq 0 ]; then
  cmp_base=""
  if [ -n "$matched" ] && [ "$base" != "-" ] && exists "$base"; then cmp_base="$(ref "$base")"
  elif [ -n "$TARGET" ] && exists "$TARGET"; then cmp_base="$(ref "$TARGET")"
  fi
  if [ -n "$cmp_base" ]; then
    git log --no-merges --format='%H' "$cmp_base"..HEAD > "$tmp/commits"
    while IFS= read -r sha; do
      subject=$(git log -1 --format=%s "$sha"); short=$(git rev-parse --short "$sha")
      if [ -n "$COMMIT_PATTERN" ] && ! printf '%s\n' "$subject" | grep -Eq "$COMMIT_PATTERN"; then
        err "Commit $short '$subject' does not match $COMMIT_PATTERN"
      fi
      if [ -n "$CHERRY_PICK_BRANCH" ] && printf '%s\n' "$SOURCE" | grep -Eq "$CHERRY_PICK_BRANCH" \
         && ! git log -1 --format=%B "$sha" | grep -q '(cherry picked from commit '; then
        err "Commit $short on cherry-pick branch was not made with 'git cherry-pick -x <sha>'"
      fi
    done < "$tmp/commits"
  fi
fi

if [ "$fail" -eq 0 ]; then echo "✓ workflow rules OK ($SOURCE${TARGET:+ → $TARGET})"; fi
exit "$fail"
