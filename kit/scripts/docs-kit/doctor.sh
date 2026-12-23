#!/usr/bin/env bash
# docs-kit: checks that this project has every part of the current docs-kit setup,
# from every version, not only the newest one. A step skipped in an old upgrade
# shows here too. It changes nothing.
#
#   ./scripts/docs-kit/doctor.sh
#
#   ✗  missing, the kit needs it    (exit 1 if any)
#   –  optional, or for this clone only
# The exact lines to copy are in docs/_templates/starter-AGENTS.md and
# docs/_templates/starter-workflow.conf (the kit's starter files, kept current).
# The skill upgrade-docs-kit uses this list.
set -uo pipefail

need=0; opt=0; good=0
REF_AGENTS="docs/_templates/starter-AGENTS.md"
REF_CONF="docs/_templates/starter-workflow.conf"
version=$(cat .docs-kit-version 2>/dev/null || echo unknown)

# check <need|opt> <since> <what> <fix> -- <test command...>
check() {
  local level="$1" since="$2" what="$3" fix="$4"; shift 5
  if "$@" >/dev/null 2>&1; then good=$((good + 1)); return; fi
  if [ "$level" = need ]; then mark="✗"; need=$((need + 1)); else mark="–"; opt=$((opt + 1)); fi
  printf '%s [%s] %s\n    Fix: %s\n' "$mark" "$since" "$what" "$fix"
}
has() { grep -qE -- "$2" "$1"; }
key() { grep -qE "^$2=" "$1"; }

echo "docs-kit doctor: project at $version"
echo

# AGENTS.md: the lines and sections each version added.
if [ ! -f AGENTS.md ]; then
  echo "✗ AGENTS.md is missing. Fix: run install.sh again; it adds the starter AGENTS.md."; need=$((need + 1))
else
  a=AGENTS.md; s="$REF_AGENTS"
  check need 1.1.0  "AGENTS.md does not point to docs/WRITING.md" "copy the WRITING.md lines of \"Where to find more\" from $s" -- has $a 'docs/WRITING\.md'
  check need 1.2.0  "AGENTS.md does not point to docs/WORKFLOW.md" "copy the WORKFLOW.md lines from $s" -- has $a 'docs/WORKFLOW\.md'
  check need 1.3.1  "AGENTS.md has no \"## Before any code change\" section" "copy the section from $s" -- has $a '^## Before any code change'
  check need 1.4.0  "AGENTS.md has no plan-first rule (STOP and wait for approval)" "copy step 2 of \"Before any code change\" from $s" -- has $a 'STOP and wait for approval'
  check need 1.5.0  "AGENTS.md has no \"## Talking with the developer\" section" "copy the section from $s" -- has $a '^## Talking with the developer'
  check need 1.6.0  "AGENTS.md does not use plan files (plan.sh list)" "copy step 1 of \"Before any code change\" from $s" -- has $a 'plan\.sh list'
  check need 1.7.0  "AGENTS.md does not use the AI worktree (worktree.sh)" "copy the worktree lines of step 2 from $s" -- has $a 'worktree\.sh'
  check need 1.8.0  "AGENTS.md does not point to the UI docs (docs/ui/README.md)" "copy the UI line of \"Where to find more\" from $s" -- has $a 'docs/ui/README\.md'
  check need 1.9.1  "AGENTS.md does not say to commit in the worktree (git -C)" "copy the commit lines of step 2 from $s" -- has $a 'git -C'
  check need 1.10.2 "AGENTS.md does not point to flow docs for every multi-step process" "copy the flows line of \"Where to find more\" and its row in \"Keeping docs current\" from $s" -- has $a 'Multi-step processes'
  check need 1.11.1 "AGENTS.md does not point to the project's own docs folders (docs/MAP.md)" "copy the MAP.md line and the \"fits no folder\" row from $s" -- has $a 'docs/MAP\.md'
  check need 1.11.1 "AGENTS.md does not point to the product docs (docs/product/)" "copy the product line and the PRD row from $s" -- has $a 'docs/product/'
  check need 1.11.1 "AGENTS.md has no rule for files that the app reads" "copy the row \"a file that the app reads\" from $s" -- has $a 'app reads'
  check need 1.12.0 "AGENTS.md does not say to read big docs in parts" "copy the line \"A doc over 8 KB\" from $s" -- has $a "grep -n '\^#'"
  check need 1.12.0 "AGENTS.md does not point to the skill additions (.agents/custom/)" "copy the \"Step-by-step procedures\" line from $s" -- has $a '\.agents/custom'
  check need 1.13.0 "AGENTS.md does not point to the threat model (docs/threat-model.md)" "copy the \"Security:\" lines and the threat-model row of \"Keeping docs current\" from $s" -- has $a 'docs/threat-model\.md'
  check need 1.15.0 "AGENTS.md does not point to the checkpoint and resume rules (docs/plans/README.md)" "copy the \"Long or big work\" lines from $s" -- has $a 'docs/plans/README\.md'
  check need 1.16.0 "AGENTS.md has no rule for test changes (Tests protect the behavior)" "copy step 5 of \"Before any code change\" from $s" -- has $a 'Tests protect the behavior'
  check need 1.16.0 "AGENTS.md does not ask for the users of a change in the plan (Impact)" "copy the plan line of step 2 of \"Before any code change\" from $s" -- has $a 'Impact'
fi

# Project-owned files that the starter adds (install.sh adds them only if missing).
for f in docs/WORKFLOW.md docs/domain.md docs/glossary.md docs/pitfalls.md .docs-map .workflow.conf; do
  check need 1.0.0 "$f is missing" "run install.sh again (it adds missing starter files)" -- test -f "$f"
done
check need 1.11.1 "docs/MAP.md is missing" "run install.sh again" -- test -f docs/MAP.md
check need 1.11.1 "docs/product/README.md is missing" "run install.sh again" -- test -f docs/product/README.md
check need 1.12.0 ".agents/custom/README.md is missing" "run install.sh again" -- test -f .agents/custom/README.md
check opt  1.12.1 ".docs-kit-source is missing (the upgrade skill cannot clone the kit)" "run install.sh again from a docs-kit clone, then commit .docs-kit-source" -- test -s .docs-kit-source
if [ -f .workflow.conf ] && grep -qE "^UI_TOKENS_FILE='.+'" .workflow.conf; then
  check opt 1.14.0 "the project has UI but no docs/ui/principles.md (its design taste)" "ask the AI: \"define our design principles\" (skill design-taste)" -- test -f docs/ui/principles.md
fi
check opt  1.13.0 "docs/threat-model.md is missing (who can attack, what to protect)" "ask the AI: \"draft the threat model\" (skill security-review). An owner checks the draft." -- test -f docs/threat-model.md
check opt  1.7.0  ".worktreeinclude is missing (ignored files to copy into worktrees)" "run install.sh again" -- test -f .worktreeinclude
check opt  1.1.0  ".vale/styles/ProjectTerms/Terms.yml is missing (this project's words)" "run install.sh again" -- test -f .vale/styles/ProjectTerms/Terms.yml

# .workflow.conf settings (empty values are fine; a missing line hides the setting).
if [ -f .workflow.conf ]; then
  c=.workflow.conf; s="$REF_CONF"
  check need 1.3.0  ".workflow.conf has no branch rules (LONG_LIVED_BRANCHES, BRANCH_RULES)" "copy them from $s, then fill them from docs/WORKFLOW.md" -- bash -c "grep -q '^LONG_LIVED_BRANCHES=' $c && grep -q '^BRANCH_RULES=' $c"
  check opt  1.7.0  ".workflow.conf has no WORKTREE_ROOT line" "copy the worktree lines from $s" -- key $c WORKTREE_ROOT
  check opt  1.8.0  ".workflow.conf has no UI_* lines (only needed with a UI)" "copy the UI lines from $s" -- key $c UI_SRC
  check opt  1.10.1 ".workflow.conf has no WRITING_SKIP line" "copy it from $s" -- key $c WRITING_SKIP
  check opt  1.12.0 ".workflow.conf has no DOC_MAX_KB line (default 8)" "copy it from $s" -- key $c DOC_MAX_KB
fi

# AI tool setup.
for d in .claude .github .codex; do
  check need 1.0.0 "$d/skills is not a link to .agents/skills" "run install.sh again; move a real $d/skills folder into .agents/skills first" -- test -L "$d/skills"
done
check need 1.0.0 ".gemini/settings.json does not load AGENTS.md" "run install.sh again" -- has .gemini/settings.json 'AGENTS\.md'
check need 1.4.0 ".claude/settings.json does not start Claude Code in plan mode" "add \"permissions\": {\"defaultMode\": \"plan\"} (see the starter in the docs-kit repo)" -- has .claude/settings.json '"defaultMode"[[:space:]]*:[[:space:]]*"plan"'
check need 1.4.0 ".codex/config.toml does not start Codex read-only" "add sandbox_mode = \"read-only\" and approval_policy = \"on-request\"" -- has .codex/config.toml '^sandbox_mode[[:space:]]*=[[:space:]]*"read-only"'
check need 1.0.0 "a CLAUDE.md or GEMINI.md file is in the project (AGENTS.md is the only rules file)" "move its rules into AGENTS.md and delete it" -- bash -c '! ls CLAUDE.md GEMINI.md >/dev/null 2>&1'

# Git host and checks.
if [ -f .gitlab/ci/docs-kit.yml ]; then
  check need 1.0.0 ".gitlab-ci.yml does not include the docs-kit job" "add: include: [{ local: .gitlab/ci/docs-kit.yml }]" -- has .gitlab-ci.yml 'docs-kit\.yml'
fi
runner=$(cat Makefile makefile GNUmakefile justfile Justfile Taskfile.yml Taskfile.yaml package.json lefthook.yml .pre-commit-config.yaml 2>/dev/null || true)
miss=""
for sc in check-ai-config check-docs check-writing check-workflow check-plans check-ui; do
  grep -q "$sc" <<<"$runner" || miss="$miss ./scripts/docs-kit/$sc.sh"
done
check opt 1.6.0 "the check command (Makefile, package.json, ...) does not run:$miss (CI still runs them)" "add them to the check command, so developers run them before a push" -- test -z "$miss"
check opt 1.3.0 "the push check is off in this clone" "git config core.hooksPath scripts/docs-kit/git-hooks (each developer, once)" -- bash -c '[ "$(git config --get core.hooksPath)" = scripts/docs-kit/git-hooks ]'

# Add-ons: each one at the version that .docs-kit-addons records.
if [ -f .docs-kit-addons ]; then
  while read -r n r; do
    case "$n" in ''|'#'*) continue ;; esac
    have=$(sed -nE 's/^(Release|Commit): *//p' ".agents/skills/$n/UPSTREAM.md" 2>/dev/null | head -1)
    check need 1.13.0 "the add-on $n is missing or not at its version ($(echo "$r" | cut -c1-12))" "run install.sh again (it downloads the add-on from GitHub)" -- test "$have" = "$r"
  done < .docs-kit-addons
fi

# Kit-owned files: present and not edited.
if [ -f .docs-kit-manifest ]; then
  sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
  while read -r sum path; do
    case "$sum" in '#'*|'') continue ;; esac
    [ -n "$path" ] || continue
    if [ ! -f "$path" ]; then
      printf '✗ [kit] %s is missing\n    Fix: run install.sh again\n' "$path"; need=$((need + 1))
    elif [ "$(sha "$path")" != "$sum" ]; then
      case "$path" in
        .agents/skills/*/SKILL.md) f=".agents/custom/$(basename "$(dirname "$path")").md" ;;
        *) f="docs/WORKFLOW.md, AGENTS.md, or .workflow.conf" ;;
      esac
      printf '✗ [kit] %s was edited in the project (an upgrade stops on it)\n    Fix: move the change to %s, then run install.sh again\n' "$path" "$f"; need=$((need + 1))
    fi
  done < .docs-kit-manifest
else
  echo "✗ .docs-kit-manifest is missing. Fix: run install.sh again."; need=$((need + 1))
fi

echo
echo "doctor: $good OK, $need missing, $opt optional"
[ "$need" -eq 0 ]
