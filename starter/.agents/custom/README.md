# Additions to the kit skills

docs-kit never changes this folder. Use it to change how a kit skill works in this
project, without an edit to the kit skill itself.

- One file for each skill, with the skill's name: `new-feature.md`, `fix-bug.md`, `close-plan.md`.
- Write only what you add or change. The kit skill reads the file before it starts.
- If the file and the kit skill disagree, the file wins.
- `./scripts/docs-kit/ai-skills.sh` shows which skills have additions.
- A new procedure of your own is a new skill in `.agents/skills/`, not a file here.

Example, `new-feature.md`:

```markdown
# Additions to new-feature
- Before the plan, read docs/feature-flags.md. A new feature gets a flag, off by default.
- In the plan, put the flag name in "Code".
```
