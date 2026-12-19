# Flow: <from what to what>

<Two lines: which business process this is, what starts it, and when it ends.>

## Steps

```mermaid
sequenceDiagram
    participant U as <user or system that starts it>
    participant A as <module, for example order>
    participant B as <module or external system, for example payment gateway>
    U->>A: <action or event>
    A->>B: <call>
    B-->>A: <result>
```

## Failure paths
<!-- What happens when a step fails, times out, or comes twice. One line each,
     for example: "Payment times out → order stays PENDING_PAYMENT; the reconcile
     job checks it after 15 minutes." Auth flows: wrong password, expired link,
     reused token. Delete the section only if no step can fail. -->

## Statuses
<!-- Only if the process has statuses: each status, what moves it to the next one,
     and how long it can wait there. Delete if none. -->

## Data mapping across steps
| Field | <step or module 1> | <step or module 2> | <external system> |
|---|---|---|---|

⚠ Note the rows where the name, type, unit, or timezone changes.

## Rules and traps
<!-- Links, not copies: the rules in docs/domain.md, the traps in docs/pitfalls.md,
     the external systems in docs/integrations/. -->

## Machine-readable contracts
- <links into contracts/, or delete>

## Outside this repo
- <links to docs of other teams, or delete>

<!-- Never write secrets here: no keys, tokens, passwords, or real customer data.
     Name the setting instead, for example JWT_SIGNING_KEY from the environment. -->
