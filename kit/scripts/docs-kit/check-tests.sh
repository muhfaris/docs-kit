#!/usr/bin/env bash
# docs-kit: changes to EXISTING tests on this branch, matched with the plan.
# A changed test is fine when the behavior it checks changes on purpose, and the plan
# says why ("### Test changes"). This shows each change, so nobody bends a test to pass.
# A warning only: it never fails, except with --strict.
#
#   ./scripts/docs-kit/check-tests.sh            changes since BASE (committed and not)
#   ./scripts/docs-kit/check-tests.sh --strict   exit 1 when a change is not explained
#
# It reports, in test files that existed before this branch:
#   - a deleted test file
#   - a test case that is gone (func TestX, it(...), test(...), describe(...), def test_x)
#   - a new skip (t.Skip, .skip, xit, @pytest.mark.skip, ...) or .only (always marked)
#   - a changed assertion: the old line and the new line
#   - an updated snapshot or golden file
# New test files and new lines are not reported (except .only).
# BASE: CI_MERGE_REQUEST_DIFF_BASE_SHA, BASE, origin/<GITHUB_BASE_REF>, else origin/main.
set -uo pipefail

strict=no
for a in "$@"; do
  case "$a" in --strict) strict=yes ;; *) sed -n '2,19p' "$0"; exit 2 ;; esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "check-tests: not in a git repository"; exit 0; }

BASE="${CI_MERGE_REQUEST_DIFF_BASE_SHA:-${BASE:-${GITHUB_BASE_REF:+origin/$GITHUB_BASE_REF}}}"
BASE="${BASE:-origin/main}"
if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then
  echo "check-tests: base $BASE not found. Set BASE=<branch>."; exit 0
fi
mb=$(git merge-base "$BASE" HEAD 2>/dev/null || echo "$BASE")

TEST_RE='(_test\.go|\.(test|spec)\.[cm]?[jt]sx?|(^|/)test_[^/]*\.py|_test\.py|_spec\.rb|Test\.(java|kt)|Tests?\.cs)$|(^|/)(__tests__|tests?|spec)/'
SNAP_RE='(\.snap|\.golden)$|(^|/)__snapshots__/|(^|/)testdata/.*\.(golden|out|expected)'
CASE_RE='^[[:space:]]*func (\([^)]*\) )?Test[A-Za-z0-9_]*\(|(^|[^A-Za-z0-9_.])(it|test|describe|context)(\.each[^(]*)?\(|^[[:space:]]*(async[[:space:]]+)?def test_|@Test'
SKIP_RE='t\.Skip(f|Now)?\(|\b(it|test|describe)\.skip\b|\bx(it|describe|test)\(|@pytest\.mark\.(skip|xfail)|pytest\.skip\(|@unittest\.skip|@Disabled|@Ignore|\.todo\('
ONLY_RE='\b(it|test|describe)\.only\b|\bf(it|describe)\('
ASSERT_RE='assert|expect\(|require\.|\.Equal|\.NoError|\.Error|toBe|toEqual|toMatch|toHave|toThrow|\bwant\b|expected|should\.|Assert\.|assertThat'

# The plan's "Test changes": active plans that this branch changed.
explained=""
for p in $( { git diff --name-only "$mb" -- docs/plans; git ls-files --others --exclude-standard docs/plans; } 2>/dev/null | grep -E '^docs/plans/[^/]+\.md$' | sort -u); do
  [ -f "$p" ] || continue
  explained="$explained
$(awk '/^### Test changes/ { on = 1; next } /^##/ { on = 0 } on' "$p" | sed '/^<!--/,/-->/d')"
done
is_explained() { [ -n "$1" ] && [ -n "${explained//[[:space:]]/}" ] && grep -qF -- "$1" <<<"$explained"; }

# The name of each test case in the lines on stdin (Go, Python, JS/TS, Java/Kotlin).
case_names() {
  sed -nE \
    -e 's/^[[:space:]]*func (\([^)]*\) )?(Test[A-Za-z0-9_]*)\(.*/\2/p' \
    -e 's/^[[:space:]]*(async[[:space:]]+)?def (test_[A-Za-z0-9_]*).*/\2/p' \
    -e "s/.*(^|[^A-Za-z0-9_.])[fx]?(it|test|describe|context)(\.[a-z]+)*\([[:space:]]*['\"\`]([^'\"\`]*)['\"\`].*/\4/p" \
    | sort -u
}

n_bad=0; n_ok=0
mark() {  # file, test name (may be empty), message...
  # Explained: the plan names the file, and also the test when the finding is inside one.
  local f="$1" t="$2"; shift 2
  if { is_explained "$f" || is_explained "$(basename "$f")"; } && { [ -z "$t" ] || is_explained "$t"; }; then
    printf '  ✓ %s: %s (explained in the plan)\n' "$f" "$*"; n_ok=$((n_ok + 1))
  else
    printf '  ! %s: %s\n' "$f" "$*"; n_bad=$((n_bad + 1))
  fi
}

while IFS="$(printf '\t')" read -r st a b; do
  [ -n "$st" ] || continue
  f="$a"; old="$a"
  case "$st" in R*) f="$b" ;; esac
  is_test=no; is_snap=no
  grep -qE -- "$TEST_RE" <<<"$old" && is_test=yes
  grep -qE -- "$SNAP_RE" <<<"$old" && is_snap=yes
  [ "$is_test" = no ] && [ "$is_snap" = no ] && continue

  case "$st" in
    D) mark "$old" "" "test file deleted"; continue ;;
    A) # A new file: only .only matters.
       if grep -nE -- "$ONLY_RE" "$f" >/dev/null 2>&1; then
         printf '  ! %s: .only left in a new test (it runs only that test)\n' "$f"; n_bad=$((n_bad + 1))
       fi
       continue ;;
  esac
  if [ "$is_snap" = yes ] && [ "$is_test" = no ]; then mark "$f" "" "snapshot or golden file updated"; continue; fi

  if [ "$old" != "$f" ]; then d=$(git diff -U0 --no-color -M "$mb" -- "$old" "$f" 2>/dev/null)
  else d=$(git diff -U0 --no-color "$mb" -- "$f" 2>/dev/null); fi
  removed=$(grep -E '^-[^-]' <<<"$d" | cut -c2- || true)
  added=$(grep -E '^\+[^+]' <<<"$d" | cut -c2- || true)

  # Test cases that are gone: compare the names, so it(...) → it.only(...) is not "gone".
  gone=$(comm -23 <(case_names <<<"$removed") <(case_names <<<"$added") || true)
  while IFS= read -r l; do [ -n "$l" ] && mark "$f" "$l" "test case removed: $l"; done <<<"$gone"

  while IFS= read -r l; do
    [ -n "$l" ] && { printf '  ! %s: .only added (it runs only that test): %s\n' "$f" "$(sed -E 's/^[[:space:]]+//' <<<"$l" | cut -c1-70)"; n_bad=$((n_bad + 1)); }
  done < <(grep -E -- "$ONLY_RE" <<<"$added" || true)

  # Per hunk: the test it is in (from the hunk header, or the last test line above it),
  # its new skips, and its changed assertions.
  while IFS="$(printf '\t')" read -r name kind line; do
    case "$kind" in
      skip) mark "$f" "$name" "skip added${name:+ in $name}: $line" ;;
      assert) mark "$f" "$name" "assertion changed${name:+ in $name}:"; printf '%s\n' "$line" | sed 's/ ⟶ /\n/' | sed -n '1s/^/      - /p; 2s/^/      + /p' | cut -c1-110 ;;
    esac
  done < <(awk -v SKIP="$SKIP_RE" -v ASSERT="$ASSERT_RE" -v FILE="$f" '
    function name(x,   m) {
      if (match(x, /func (\([^)]*\) )?Test[A-Za-z0-9_]*/)) { m = substr(x, RSTART, RLENGTH); sub(/.*[ )]/, "", m); return m }
      if (match(x, /def test_[A-Za-z0-9_]*/)) { m = substr(x, RSTART + 4, RLENGTH - 4); return m }
      if (match(x, /(it|test|describe|context)(\.[a-z]+)*\([ \t]*["\047`][^"\047`]*/)) { m = substr(x, RSTART, RLENGTH); sub(/^[^"\047`]*["\047`]/, "", m); return m }
      return ""
    }
    function flush() {
      for (i = 1; i <= nr; i++) {
        if (r[i] ~ ASSERT && name(r[i]) == "") {
          keep = 1; for (j = 1; j <= na; j++) if (a[j] == r[i]) keep = 0
          if (keep) { best = ""; for (j = 1; j <= na; j++) if (a[j] ~ ASSERT && name(a[j]) == "" && !(a[j] in used)) { best = a[j]; used[a[j]] = 1; break }
                      printf "%s\tassert\t%s ⟶ %s\n", ctx, r[i], (best == "" ? "(removed)" : best) }
        }
      }
      nr = 0; na = 0; delete used
    }
    BEGIN { while ((getline l < FILE) > 0) src[++ns] = l }
    # The test around a hunk: the nearest test line above it in the file (new version).
    /^@@ / { flush(); split($3, p, ","); at = substr(p[1], 2) + 0; ctx = ""
             for (k = at; k >= 1 && ctx == ""; k--) ctx = name(src[k])
             if (ctx == "") { h = $0; sub(/^@@[^@]*@@ ?/, "", h); ctx = name(h) }
             next }
    /^-[^-]/ { l = substr($0, 2); gsub(/^[ \t]+/, "", l); r[++nr] = l; n = name(l); if (n != "") ctx = n; next }
    /^\+[^+]/ { l = substr($0, 2); gsub(/^[ \t]+/, "", l); a[++na] = l; n = name(l); if (n != "") ctx = n
               if (l ~ SKIP) printf "%s\tskip\t%s\n", ctx, substr(l, 1, 80); next }
    END { flush() }' <<<"$d")
done < <(git diff --name-status -M "$mb" 2>/dev/null; git ls-files --others --exclude-standard | sed 's/^/A\t/')

if [ $((n_bad + n_ok)) -eq 0 ]; then
  echo "✓ check-tests: no existing test changed"; exit 0
fi
echo "check-tests: $n_bad not explained, $n_ok explained (warning)."
if [ "$n_bad" -gt 0 ]; then
  echo "  Each change to an existing test needs a reason in the plan, under \"### Test changes\":"
  echo "  the behavior that changes on purpose. A test that fails for other behavior means the"
  echo "  code is wrong: undo the test change and fix the code."
  [ "$strict" = yes ] && exit 1
fi
exit 0
