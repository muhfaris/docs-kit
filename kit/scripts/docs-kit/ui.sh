#!/usr/bin/env bash
# docs-kit: UI helpers. The mechanical parts of UI work, so the AI spends its
# tokens on decisions, not on reading every file.
#
#   ./scripts/docs-kit/ui.sh scan [path ...]
#       Counts the colors, fonts, sizes, spacing, radii, CSS variables, and Tailwind
#       classes in use. Input for the design-system skill. Default path: UI_SRC.
#   ./scripts/docs-kit/ui.sh preview
#       Writes docs/ui/tokens-preview.html: every token in the tokens file, visible.
#   ./scripts/docs-kit/ui.sh mockup <plan file> <screen> <state>
#       Creates docs/plans/<plan>/<screen>--<state>.html from the template,
#       linked to the tokens file.
#   ./scripts/docs-kit/ui.sh shots <mockup.html> <app path, e.g. /orders/new>
#       Screenshots of the mockup and the running app at each viewport, and a
#       side-by-side page: .ui-shots/<plan>/<screen--state>/compare.html
#   ./scripts/docs-kit/ui.sh look <file.html | /app/path | https://url> ...
#       Screenshots at each viewport, side by side on one page:
#       .ui-shots/look/<first name>/look.html. HTML files (design directions, mockups),
#       paths of the running app (on UI_DEV_URL), or full URLs. The AI looks at it before
#       it shows its work, and for a design audit; the developer picks from it.
#   ./scripts/docs-kit/ui.sh android-shot <name> [--font-scale 2.0] [--open <deep link>] [--serial <id>]
#       From an Android emulator or device (adb): a screenshot and the list of elements
#       with their positions (uiautomator), in .ui-shots/android/<name>[-fs<scale>].png/.xml.
#       --font-scale sets the system font size for the shot and sets it back after.
#       --open opens a deep link first, for example myapp://login or exp://.../--/login.
#       A report finding can then use "image" and "find" (see ui-report.cjs).
#   ./scripts/docs-kit/ui.sh report <findings.json>
#       A visual report (report.html next to the file): each finding with a screenshot
#       that marks the element with a red box, and a preview with the CSS fix added
#       (the code does not change). The file format is in scripts/docs-kit/ui-report.cjs.
#
# Settings in .workflow.conf: UI_TOKENS_FILE, UI_SRC, UI_DEV_URL, UI_VIEWPORTS,
# UI_PLAYWRIGHT_ARGS. UI_DEV_URL can also come from the environment (for a worktree
# on another port): UI_DEV_URL=http://localhost:3001 ./scripts/docs-kit/ui.sh shots ...
set -euo pipefail

die() { echo "ui: $*" >&2; exit 1; }
root=$(git rev-parse --show-toplevel 2>/dev/null) || die "not in a git repository"
cd "$root"
get() { [ -f .workflow.conf ] && sed -n "s/^$1='\(.*\)'[[:space:]]*$/\1/p" .workflow.conf | tail -1 || true; }
TOKENS=$(get UI_TOKENS_FILE)
SRC=$(get UI_SRC)
DEV_URL="${UI_DEV_URL:-$(get UI_DEV_URL)}"; DEV_URL="${DEV_URL:-http://localhost:3000}"
VIEWPORTS=$(get UI_VIEWPORTS); VIEWPORTS="${VIEWPORTS:-375x812 1440x900}"
PW_ARGS=$(get UI_PLAYWRIGHT_ARGS)

# Relative path from directory $1 to file $2 (both relative to the repo root).
relpath() {
  local from="$1" to="$2" up=""
  from="${from%/}"
  while [ -n "$from" ] && [ "${to#"$from"/}" = "$to" ]; do
    up="../$up"
    case "$from" in */*) from="${from%/*}" ;; *) from="" ;; esac
  done
  if [ -n "$from" ]; then echo "$up${to#"$from"/}"; else echo "$up$to"; fi
}

top() { sort | uniq -c | sort -rn | head -"${1:-15}" | sed 's/^ */  /'; }
# grep that does not fail when nothing matches (an empty section is fine).
g() { grep "$@" || true; }

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
scan)
  paths=("$@"); [ ${#paths[@]} -gt 0 ] || paths=("${SRC:-.}")
  files=$(find "${paths[@]}" -type f \( -name '*.css' -o -name '*.scss' -o -name '*.tsx' -o -name '*.jsx' \
    -o -name '*.ts' -o -name '*.js' -o -name '*.html' -o -name '*.vue' \) \
    -not -path '*/node_modules/*' -not -path '*/.next/*' -not -path '*/dist/*' -not -path '*/build/*' \
    -not -path '*/.ui-shots/*' 2>/dev/null | sort)
  [ -n "$files" ] || die "no UI files found in ${paths[*]}"
  echo "Scanned $(printf '%s\n' "$files" | wc -l | tr -d ' ') files in: ${paths[*]}"
  section() { echo; echo "## $1"; }
  # shellcheck disable=SC2086
  section "CSS variables already defined (existing tokens)"
  g -hoE -- '--[a-zA-Z0-9-]+:[[:space:]]*[^;}]+' $files | sed 's/[[:space:]]*$//' | top 40
  section "Color values"
  g -hoE '#[0-9a-fA-F]{8}\b|#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b|rgba?\([^)]*\)|hsla?\([^)]*\)|oklch\([^)]*\)' $files | tr 'A-F' 'a-f' | top 30
  section "Font families"
  g -hoE "font-family:[[:space:]]*[^;}]+" $files | top 10
  section "Font sizes"
  g -hoE "font-size:[[:space:]]*[0-9.]+(px|rem|em)" $files | top 15
  section "Spacing (margin, padding, gap)"
  g -hoE "(margin|padding|gap)(-[a-z]+)?:[[:space:]]*[0-9.]+(px|rem|em)" $files | sed 's/.*:[[:space:]]*//' | top 15
  section "Border radius"
  g -hoE "border-radius:[[:space:]]*[^;\"}]+" $files | top 10
  section "Tailwind color classes"
  g -hoE "\b(bg|text|border|ring|fill|stroke)-(slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose)-[0-9]{2,3}\b" $files | top 25
  section "Tailwind arbitrary values (raw values in class names)"
  g -hoE "\b[a-z-]+-\[[^]]+\]" $files | top 15
  section "Tailwind spacing, radius, and text size classes"
  g -hoE "\b(p|px|py|pt|pb|pl|pr|m|mx|my|mt|mb|gap|space-[xy])-[0-9.]+\b|\brounded(-[a-z0-9]+)?\b|\btext-(xs|sm|base|lg|xl|[2-9]xl)\b" $files | top 25
  section "Components (files in components folders)"
  printf '%s\n' "$files" | g -E '/components/' | g -E '\.(tsx|jsx|vue)$' | sed 's#.*/components/#components/#' | head -40
  ;;

preview)
  [ -n "$TOKENS" ] || die "set UI_TOKENS_FILE in .workflow.conf"
  [ -f "$TOKENS" ] || die "no tokens file $TOKENS (run the design-system skill)"
  mkdir -p docs/ui
  out="docs/ui/tokens-preview.html"; href=$(relpath docs/ui "$TOKENS")
  {
    echo "<!doctype html><html><head><meta charset=\"utf-8\"><title>Tokens preview</title>"
    echo "<link rel=\"stylesheet\" href=\"$href\">"
    echo "<style>body{font-family:system-ui,sans-serif;margin:24px}table{border-collapse:collapse}td{padding:6px 12px;border-bottom:1px solid #ddd;vertical-align:middle}.sw{width:48px;height:28px;border:1px solid #ccc;border-radius:4px}code{font-size:13px}</style></head><body>"
    echo "<h1>Tokens: $TOKENS</h1><p>Generated by <code>./scripts/docs-kit/ui.sh preview</code>. Do not edit.</p><table>"
    g -oE -- '--[a-zA-Z0-9-]+:[[:space:]]*[^;]+' "$TOKENS" | while IFS= read -r line; do
      name="${line%%:*}"; value="$(printf '%s' "${line#*:}" | sed 's/^[[:space:]]*//')"
      case "$name" in
        *color*|*bg*|*surface*|*border*|*text-*|*brand*|*primary*|*secondary*|*danger*|*success*|*warning*)
          sample="<div class=\"sw\" style=\"background:var($name)\"></div>" ;;
        *font-size*|*text-size*) sample="<span style=\"font-size:var($name)\">Aa Bb 123</span>" ;;
        *font*) sample="<span style=\"font-family:var($name)\">The quick brown fox</span>" ;;
        *radius*) sample="<div class=\"sw\" style=\"border-radius:var($name);background:#999\"></div>" ;;
        *space*|*gap*|*size*) sample="<div style=\"height:12px;width:var($name);background:#999\"></div>" ;;
        *shadow*) sample="<div class=\"sw\" style=\"box-shadow:var($name);border:0\"></div>" ;;
        *) sample="" ;;
      esac
      echo "<tr><td><code>$name</code></td><td><code>$value</code></td><td>$sample</td></tr>"
    done
    echo "</table></body></html>"
  } > "$out"
  echo "$out"
  ;;

mockup)
  plan="${1:?plan file}"; screen="${2:?screen name}"; state="${3:?state, e.g. default, loading, empty, error}"
  [ -f "$plan" ] || die "no plan file $plan"
  [ -n "$TOKENS" ] || die "set UI_TOKENS_FILE in .workflow.conf"
  [ -f "$TOKENS" ] || die "no tokens file $TOKENS (run the design-system skill first)"
  tpl="docs/_templates/mockup.html"; [ -f "$tpl" ] || die "no $tpl (install docs-kit)"
  slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//'; }
  dir="${plan%.md}"; mkdir -p "$dir"
  out="$dir/$(slug "$screen")--$(slug "$state").html"
  [ -e "$out" ] && die "$out exists"
  sed -e "s|__SCREEN__|$screen|g" -e "s|__STATE__|$state|g" "$tpl" > "$out"
  case "$TOKENS" in
    *.css|*.scss|*.sass|*.less)
      href=$(relpath "$dir" "$TOKENS"); sed -i.bak "s|__TOKENS__|$href|" "$out" && rm -f "$out.bak" ;;
    *)  # Tokens in code (TypeScript, Dart, Kotlin, Swift): the mockup holds a copy of the values.
      awk -v t="$TOKENS" '/<link rel="stylesheet" href="__TOKENS__">/ {
          print "  <style data-tokens-from=\"" t "\">"
          print "    /* Copy the theme values from " t " as CSS variables. Only here: no raw colors below. */"
          print "    :root { }"
          print "  </style>"; next } { print }' "$out" > "$out.tmp" && mv "$out.tmp" "$out" ;;
  esac
  echo "$out"
  ;;

look)
  [ $# -gt 0 ] || die "usage: ui.sh look <file.html | /app/path | https://url> ..."
  slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//'; }
  # Each argument → a URL to open, and a label.
  urls=""; labels=""
  for a in "$@"; do
    case "$a" in
      http://*|https://*) u="$a"; l="$a" ;;
      /*) u="${DEV_URL%/}/${a#/}"; l="$a" ;;
      *) [ -f "$a" ] || die "no file $a (an app path starts with /)"; u="file://$root/$a"; l=$(basename "$a" .html) ;;
    esac
    case "$u" in
      http*) if command -v curl >/dev/null 2>&1; then
               code=$(curl -s -o /dev/null -L --max-time 10 -w '%{http_code}' "$u" || true)
               case "$code" in
                 000) die "nothing answers at $u. Start the dev server, or set UI_DEV_URL." ;;
                 2??) ;;
                 *) die "$u returned HTTP $code" ;;
               esac
             fi ;;
    esac
    urls="$urls $u"; labels="$labels|$l"
  done
  first=$(slug "${1#/}"); [ -n "$first" ] || first=home
  out=".ui-shots/look/$first"; mkdir -p "$out"
  head=""; IFS='|' read -r -a lab <<<"${labels#|}"
  for l in "${lab[@]}"; do head="$head<th>$l</th>"; done
  rows=""
  for vp in $VIEWPORTS; do
    w="${vp%x*}"; h="${vp#*x}"; cells=""; i=0
    for u in $urls; do
      i=$((i + 1))
      # shellcheck disable=SC2086
      npx --no-install playwright screenshot $PW_ARGS --viewport-size="$w,$h" --full-page --wait-for-timeout=1000 \
        "$u" "$out/$i-$vp.png" >/dev/null || die "playwright failed (npm install -D playwright, then npx playwright install chromium)"
      cells="$cells<td><img src=\"$i-$vp.png\"></td>"
    done
    rows="$rows<tr><th colspan=$#>$vp</th></tr><tr>$cells</tr>"
  done
  cat > "$out/look.html" <<HTML
<!doctype html><html><head><meta charset="utf-8"><title>look: $first</title>
<style>body{font-family:system-ui,sans-serif;margin:16px}table{border-collapse:collapse;width:100%}
td{vertical-align:top;padding:8px;border:1px solid #ddd}th{text-align:left;padding:8px;background:#f3f3f3}
img{max-width:100%;border:1px solid #ccc}</style></head><body>
<table><tr>$head</tr>$rows</table></body></html>
HTML
  echo "$out/look.html"
  ;;

android-shot)
  name="${1:?usage: ui.sh android-shot <name> [--font-scale 2.0] [--open <deep link>] [--serial <id>]}"; shift
  fs=""; open=""; serial=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --font-scale) fs="$2"; shift 2 ;;
      --open) open="$2"; shift 2 ;;
      --serial) serial="$2"; shift 2 ;;
      *) die "unknown option $1" ;;
    esac
  done
  command -v adb >/dev/null 2>&1 || die "adb is not installed (Android SDK platform-tools)"
  A=(adb); [ -n "$serial" ] && A=(adb -s "$serial")
  [ "$("${A[@]}" get-state 2>/dev/null)" = device ] || die "no Android emulator or device ready (see: adb devices)"
  out=".ui-shots/android"; mkdir -p "$out"
  base="$out/$(printf '%s' "$name" | tr -c 'A-Za-z0-9_-' '-')${fs:+-fs$fs}"
  old_fs=$("${A[@]}" shell settings get system font_scale 2>/dev/null | tr -d '\r')
  case "$old_fs" in ''|null) old_fs=1.0 ;; esac
  restore() { [ -n "$fs" ] && "${A[@]}" shell settings put system font_scale "$old_fs" >/dev/null 2>&1; }
  trap restore EXIT
  if [ -n "$fs" ]; then "${A[@]}" shell settings put system font_scale "$fs" >/dev/null; sleep 2; fi
  if [ -n "$open" ]; then "${A[@]}" shell am start -W -a android.intent.action.VIEW -d "$open" >/dev/null; sleep 3; fi
  "${A[@]}" exec-out screencap -p > "$base.png" || die "screencap failed"
  "${A[@]}" shell uiautomator dump /sdcard/docs-kit-ui.xml >/dev/null 2>&1 \
    && "${A[@]}" exec-out cat /sdcard/docs-kit-ui.xml > "$base.xml" \
    || echo "ui: no element list (uiautomator dump failed); the report cannot mark elements in $base.png" >&2
  echo "$base.png"
  ;;

report)
  f="${1:?usage: ui.sh report <findings.json>}"
  [ -f "$f" ] || die "no file $f"
  command -v node >/dev/null 2>&1 || die "node is not installed"
  ch=$(sed -nE 's/.*--channel[ =]([^ ]+).*/\1/p' <<<"$PW_ARGS")
  DEV_URL="$DEV_URL" ROOT="$root" PW_CHANNEL="$ch" node "$root/scripts/docs-kit/ui-report.cjs" "$f"
  ;;

shots)
  mockup="${1:?mockup.html}"; path="${2:?app path, e.g. /orders/new}"
  [ -f "$mockup" ] || die "no mockup $mockup"
  url="${DEV_URL%/}/${path#/}"
  if command -v curl >/dev/null 2>&1; then
    code=$(curl -s -o /dev/null -L --max-time 10 -w '%{http_code}' "$url" || true)
    case "$code" in
      000) die "the app does not answer at $url. Start the dev server (for example: npm run dev), or set UI_DEV_URL." ;;
      2??) ;;
      *) die "$url returned HTTP $code. Check the app path (and the test data for this state)." ;;
    esac
  fi
  plan_dir=$(basename "$(dirname "$mockup")"); name=$(basename "$mockup" .html)
  out=".ui-shots/$plan_dir/$name"; mkdir -p "$out"
  abs="$root/$mockup"
  rows=""
  for vp in $VIEWPORTS; do
    w="${vp%x*}"; h="${vp#*x}"
    # shellcheck disable=SC2086
    npx --no-install playwright screenshot $PW_ARGS --viewport-size="$w,$h" --full-page --wait-for-timeout=500 \
      "file://$abs" "$out/mockup-$vp.png" >/dev/null
    # shellcheck disable=SC2086
    npx --no-install playwright screenshot $PW_ARGS --viewport-size="$w,$h" --full-page --wait-for-timeout=1500 \
      "$url" "$out/app-$vp.png" >/dev/null
    rows="$rows<tr><th colspan=2>$vp</th></tr><tr><td><img src=\"mockup-$vp.png\"></td><td><img src=\"app-$vp.png\"></td></tr>"
  done
  cat > "$out/compare.html" <<EOF
<!doctype html><html><head><meta charset="utf-8"><title>$name: mockup vs app</title>
<style>body{font-family:system-ui,sans-serif;margin:16px}table{border-collapse:collapse;width:100%}
td{vertical-align:top;width:50%;padding:8px;border:1px solid #ddd}th{text-align:left;padding:8px;background:#f3f3f3}
img{max-width:100%;border:1px solid #ccc}</style></head><body>
<h1>$name</h1><p>Left: approved mockup (<code>$mockup</code>). Right: app (<code>$url</code>).</p>
<table><tr><th>Mockup</th><th>App</th></tr>$rows</table></body></html>
EOF
  echo "$out/compare.html"
  ;;

*) sed -n '2,22p' "$0"; exit 1 ;;
esac
