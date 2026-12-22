# Threat model: <system name>
<!-- threat-model-format: 1 -->
<!--
docs-kit template for docs/threat-model.md. The headings and IDs follow the threat model
file format of cloudflare/security-audit-skill (MIT), so its audit and diff review read
this file too. Rules:
- At most 250 lines. Five strong invariants for a surface beat twenty weak ones.
- IDs (P1, A1, W1, N1, V1, S1, I1, G1) never change. Mark a removed entry "(retired)".
- Never write here: open defects, secrets, internal host names, customer names.
- A draft by the AI marks each guess "(assumed)". An owner reads the draft, fixes it,
  and removes the marks.
-->

## System
<!-- Three to six lines: what it is, how it runs (service, web app, CLI, library), who runs it,
     and which folders do not ship (tests, examples, tools).
     Facts that the code does not show: internet-facing or internal, single or multi-tenant,
     behind which proxy, gateway, or login service, where it is deployed. -->

## Principals
<!-- Every party whose input reaches the code, least trusted first. Example:
- P1 Anonymous visitor: anyone on the internet. Controls: URL, query, form fields. Trusted for: nothing.
- P2 Branch admin: a logged-in staff user. Controls: order forms. Trusted for: the orders of their own branch.
- P3 Partner webhook: the payment provider. Controls: the webhook body. Trusted for: payment status, after the signature check.
-->

## Assets
<!-- What an attacker gains, or what the owner loses. Example:
- A1 Customer personal data (name, phone, NIK, address).
- A2 Order and payment records.
-->

## Wanted
<!-- The results the owners want found, most important first, specific to this system. 3 to 8. Example:
- W1 A branch admin reads or changes the orders of another branch. Where: S2. Why: data of other branches.
- W2 Personal data in logs or in API responses that do not need it. Where: S1, S2. Why: privacy law.
-->

## Not wanted
<!-- Kinds of findings the owners do not act on, with the reason and the source. Example:
- N1 Missing security headers on the internal admin tool. Reason: only on the VPN. Source: infra decision 2026-03.
-->

## Validation
<!-- What a finding must show before the owners act on it, and how to check it here. Example:
- V1 A finding names the request, the principal that sends it, and the handler path to the operation.
- V2 Run `make test` with the test that shows the wrong result.
-->

## Surfaces
<!-- One surface is one place where input enters: a group of routes, a webhook, an upload,
     a message consumer, a command, a config loader. Example:

### S1 Public API
- paths: `internal/api/public/**`
- reached by: P1
- input: query parameters and JSON bodies
- invariants:
  - I1 Every handler validates the body with its schema before use. Enforced: `internal/api/validate.go` `Validate`.
- sinks: database queries, outgoing email

### S2 Admin API
- paths: `internal/api/admin/**`
- reached by: P2
- input: order forms
- invariants:
  - I2 Every handler calls `requireBranch(order)` before it reads or writes an order. Enforced: `internal/auth/branch.go` `requireBranch`.
  - I3 Responses mask the phone number and NIK. Enforced: `internal/api/admin/mask.go` `MaskCustomer`.
- sinks: order updates, CSV export
-->

## Global invariants
<!-- Properties for all surfaces. Example:
- G1 Database queries use parameters, never string concatenation. Enforced: `internal/store` (sqlc).
- G2 Secrets come only from the environment. Enforced: `internal/config/config.go` `Load`.
- G3 Logs never hold the fields of A1. Enforced: `internal/log/redact.go` `Redact`.
-->
