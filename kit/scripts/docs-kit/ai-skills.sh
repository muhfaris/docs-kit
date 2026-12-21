#!/bin/sh
# docs-kit: lists what the AI can do in this project (every skill in
# .agents/skills, kit and project skills), for humans and for the AI.
# Usage: ./scripts/docs-kit/ai-skills.sh
set -eu

dir=".agents/skills"
[ -d "$dir" ] || { echo "No $dir folder."; exit 0; }

printf '%-20s %s\n' "SKILL" "USE IT WHEN"
printf '%-20s %s\n' "-----" "-----------"
for f in "$dir"/*/SKILL.md; do
  [ -f "$f" ] || continue
  name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -1)
  desc=$(sed -n 's/^description:[[:space:]]*//p' "$f" | head -1)
  # First sentence only, without the leading "Use when".
  short=$(printf '%s' "$desc" | sed 's/^Use when //; s/\. [A-Z].*$//; s/\.$//')
  extra=""
  [ -f ".agents/custom/$name.md" ] && extra=" [+ .agents/custom/$name.md]"
  printf '%-20s %s%s\n' "$name" "$short" "$extra"
done
