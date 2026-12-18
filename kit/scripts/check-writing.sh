#!/bin/sh
# docs-kit: checks docs against docs/WRITING.md with Vale.
# Errors fail; warnings are shown but do not fail.
# POSIX sh so it runs in the jdkato/vale CI image.
set -eu

if ! command -v vale >/dev/null 2>&1; then
  echo "check-writing: vale not installed, skipping (CI runs it). Install: https://vale.sh/docs/install"
  exit 0
fi

# Files that follow WRITING.md. Skip the guide itself (bad examples on
# purpose) and templates (placeholders).
files=$(
  { [ -f AGENTS.md ] && echo AGENTS.md
    find . -name AGENTS.md -not -path './AGENTS.md' -not -path './node_modules/*' -not -path './vendor/*'
    [ -d docs ] && find docs -name '*.md'
    [ -d .agents/skills ] && find .agents/skills -name SKILL.md
  } | sed 's#^\./##' | grep -v -e '^docs/WRITING\.md$' -e '^docs/_templates/' -e '^docs/plans/' | sort -u
)

[ -n "$files" ] || { echo "check-writing: no docs found"; exit 0; }

# shellcheck disable=SC2086
vale --no-wrap $files
