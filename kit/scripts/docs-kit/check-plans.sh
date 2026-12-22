#!/bin/sh
# docs-kit: checks plan files in docs/plans/.
#   - names are <yyyymmdd-hhmm>-...md, statuses are valid
#   - archived plans are done or cancelled, with a Result
#   - an MR into a long-lived branch has no active plan (close it first);
#     a parent plan (kind: parent) may stay active while its children merge
#   - a child plan names a parent that exists
# In GitLab MR pipelines and GitHub PR workflows the target branch comes from CI; locally: TARGET=main ./scripts/docs-kit/check-plans.sh
set -eu

DIR="docs/plans"; ARCHIVE="$DIR/archive"
[ -d "$DIR" ] || { echo "check-plans: no $DIR, skipping"; exit 0; }
fail=0
err() { echo "✗ $*"; fail=1; }
field() { sed -n "1,/^---\$/!b; s/^$2:[[:space:]]*//p" "$1" | head -1; }
NAME_RE='^[0-9]{8}-[0-9]{4}-[A-Za-z0-9-]+\.md$'

for f in $(find "$DIR" -maxdepth 1 -name '*.md' ! -name README.md | sort); do
  basename "$f" | grep -Eq "$NAME_RE" || err "$f: name must be <yyyymmdd-hhmm>-<task>-<name>.md (use ./scripts/docs-kit/plan.sh new)"
  case "$(field "$f" status)" in
    draft|approved|in-progress) ;;
    done|cancelled) err "$f is $(field "$f" status) but not archived (use ./scripts/docs-kit/plan.sh close)" ;;
    *) err "$f: status must be draft, approved, or in-progress" ;;
  esac
done

for f in $(find "$ARCHIVE" -maxdepth 1 -name '*.md' 2>/dev/null | sort); do
  basename "$f" | grep -Eq "$NAME_RE" || err "$f: name must be <yyyymmdd-hhmm>-<task>-<name>.md"
  case "$(field "$f" status)" in
    done|cancelled) ;;
    *) err "$f is archived, so its status must be done or cancelled" ;;
  esac
  result=$(sed -n '/^## Result/,/^## /p' "$f" | sed '1d; /^## /d; /^<!--.*-->$/d; /^[[:space:]]*$/d')
  [ -n "$result" ] || err "$f: the '## Result' section is empty"
done

# A child plan names a parent that exists (active or archived) or docs/ui/revamp.md.
for f in $(find "$DIR" "$ARCHIVE" -maxdepth 1 -name '*.md' ! -name README.md 2>/dev/null | sort); do
  p=$(field "$f" parent)
  [ -n "$p" ] || continue
  [ "$p" = docs/ui/revamp.md ] && { [ -f "$p" ] || err "$f: its parent $p does not exist"; continue; }
  [ -f "$DIR/$p" ] || [ -f "$ARCHIVE/$p" ] || err "$f: its parent plan $p is not in $DIR or $ARCHIVE"
done

TARGET="${CI_MERGE_REQUEST_TARGET_BRANCH_NAME:-${GITHUB_BASE_REF:-${TARGET:-}}}"
if [ -n "$TARGET" ]; then
  long_lived="main"
  if [ -f .workflow.conf ]; then
    v=$(sed -n "s/^LONG_LIVED_BRANCHES='\(.*\)'[[:space:]]*\$/\1/p" .workflow.conf | tail -1)
    [ -n "$v" ] && long_lived="$v"
  fi
  for b in $long_lived; do
    if [ "$b" = "$TARGET" ]; then
      active=$(find "$DIR" -maxdepth 1 -name '*.md' ! -name README.md | sort)
      for f in $active; do
        # A parent plan stays active while its children merge one by one.
        [ "$(field "$f" kind)" = parent ] && continue
        err "$f is still active, and this MR/PR goes to '$TARGET'. Close it first: tell the AI the work is done, or run ./scripts/docs-kit/plan.sh close $f done"
      done
    fi
  done
fi

if [ "$fail" -eq 0 ]; then echo "✓ plans OK"; fi
exit "$fail"
