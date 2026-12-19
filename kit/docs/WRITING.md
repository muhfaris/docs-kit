# How to write docs here

These rules come from ASD-STE100 Simplified Technical English (STE).
We use a light version: the STE writing rules, without the STE dictionary.
The goal: every reader, human or AI, understands a sentence the same way.

The rules apply to `AGENTS.md`, `docs/`, and `SKILL.md` files.
They do not apply to code, identifiers, commands, or quoted error messages.

## The rules

### 1. One word, one meaning
Use one term for one thing. Use it every time.
The approved terms are in `docs/glossary.md`.
- ✗ "Create the parcel. Then track the package."
- ✓ "Create the shipment. Then track the shipment."

To add a new term, add it to `docs/glossary.md`.
To stop a wrong word, add it to `.vale/styles/ProjectTerms/Terms.yml`.

### 2. Short sentences
- Steps and rules: 20 words or fewer.
- Descriptions and explanations: 25 words or fewer.
- Paragraphs: 6 sentences or fewer.

If a sentence is too long, split it. Do not remove the meaning.

### 3. Active voice: say who does the action
- ✗ "The token is refreshed before the call."
- ✓ "The client refreshes the token before the call."

### 4. Clear words for rules
Use **must**, **can**, and **do not**.
Do not use: *should, probably, basically, ideally, try to, if possible, in most cases.*
- ✗ "You should probably avoid retrying this call."
- ✓ "Do not retry this call."

*May* and *might* are correct only for real uncertainty about the world,
for example "The webhook can arrive late." Not for rules.

### 5. One instruction in one sentence
Write each step as an order (imperative).
- ✗ "Refresh the token and then send the request again."
- ✓ 1. "Refresh the token."  2. "Send the request again."

Two actions can share one sentence only if you do them at the same time.

### 6. Condition first, then the action
- ✗ "Wait 1 second if the response is empty."
- ✓ "If the response is empty, wait 1 second."

### 7. Warning before the step
Put the danger before the action, not after it.
- ✗ "Run `make reset-db`. Note: this deletes all data."
- ✓ "⚠ This deletes all data. Back up the database first. Then run `make reset-db`."

### 8. Lists for steps and options
Use a numbered list for steps in order.
Use a bullet list for items in no order.
Use a table to compare items.

### 9. Give the reason
After a rule that is not obvious, give the reason in one sentence.
- ✓ "Do not retry `POST /v2/invoices`. The partner API is not idempotent. A retry can create a second invoice."

If you do not know the reason, ask. Do not invent one.

## Example: before and after
Before:
> In most cases you should probably avoid retrying the invoice creation call,
> since the partner's API might end up creating duplicate invoices if the
> original request actually went through.

After:
> Do not retry `POST /v2/invoices`. The partner API is not idempotent.
> A retry can create a second invoice.

## What the linter checks, and what people check
`scripts/docs-kit/check-writing.sh` runs Vale with these checks:

| Check | Level | Rule |
|---|---|---|
| Wrong term (from `Terms.yml`) | error, fails the build | 1 |
| Soft words in rules (*should, probably…*) | error, fails the build | 4 |
| Sentence longer than 25 words | warning | 2 |
| Passive voice | warning | 3 |
| Two instructions joined by "and then" | warning | 5 |
| Hedging words (*may, might, usually…*) | warning | 4 |

The linter cannot check rules 6 to 9 well. The reviewer checks them in the MR.

Files the linter skips: `docs/WRITING.md` (it shows bad examples on purpose)
and `docs/_templates/` (they contain placeholders).
