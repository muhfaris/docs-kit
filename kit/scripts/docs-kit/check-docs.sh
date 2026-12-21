#!/usr/bin/env bash
# docs-kit: fails when code that has a doc changed but its doc did not.
# Project-specific rules live in .docs-map (this script is generic; don't edit
# it in a project, it is replaced on docs-kit update).
#
# Compares against BASE (default origin/main; in GitLab MR pipelines
# CI_MERGE_REQUEST_DIFF_BASE_SHA is used). Put [no-docs] in a commit message
# when the change really needs no doc update (pure refactor).
#
# Also warns (does not fail) when a changed doc is bigger than DOC_MAX_KB in
# .workflow.conf (default 8 KB, about 2,000 tokens or 2 minutes of reading).
# A big doc costs tokens on every read. Split it by what changes together.
set -euo pipefail

MAP=".docs-map"

BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
BASE="${BASE:-origin/main}"
if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
  echo "check-docs: base $BASE not found, skipping"; exit 0
fi
if git log --format=%B "$BASE"..HEAD | grep -q '\[no-docs\]'; then
  echo "check-docs: [no-docs] found in commits, skipping"; exit 0
fi

changed=$(git diff --name-only "$BASE"...HEAD; git diff --name-only; git diff --name-only --cached; git ls-files --others --exclude-standard)

# Size of changed docs (warning only).
max_kb=""
[ -f .workflow.conf ] && max_kb=$(sed -n "s/^DOC_MAX_KB='\([0-9]*\)'.*/\1/p" .workflow.conf | tail -1)
max_kb=${max_kb:-8}
for f in $(grep -E '(^|/)AGENTS\.md$|^docs/.*\.md$|/SKILL\.md$' <<<"$changed" | grep -vE '^docs/(plans|_templates)/' | sort -u || true); do
  [ -f "$f" ] || continue
  kb=$(( ($(wc -c <"$f") + 1023) / 1024 ))
  if [ "$kb" -gt "$max_kb" ]; then
    echo "! warning: $f is $kb KB (limit $max_kb KB, DOC_MAX_KB). Propose a split in the plan:"
    echo "  one topic per file, split by what changes together. See docs/README.md."
  fi
done

[ -f "$MAP" ] || { echo "check-docs: no $MAP, skipping the code-to-docs check"; exit 0; }
# A plan file is not a doc update: the docs must describe the result.
docs_changed=$(grep -v '^docs/plans/' <<<"$changed" || true)

fail=0
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in ''|'#'*) continue ;; esac
  code="${line%% :: *}"; rest="${line#* :: }"
  doc="${rest%% :: *}"; msg="${rest#* :: }"
  code_hits=$(grep -E "$code" <<<"$changed" | grep -Ev '(_test\.go|\.test\.[jt]sx?|_test\.py|Test\.java)$' || true)
  if [ -n "$code_hits" ] && ! grep -Eq "$doc" <<<"$docs_changed"; then
    echo "✗ $msg"; fail=1
  fi
done < "$MAP"

if [ "$fail" -eq 0 ]; then
  echo "✓ docs in sync with code"
else
  echo "  (if no doc really needs to change, add [no-docs] to a commit message and explain in the MR/PR)"
fi
exit "$fail"
