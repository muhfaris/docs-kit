# Flow: <from what to what>

<2 lines: which business process this is and when it runs.>

## Sequence

```mermaid
sequenceDiagram
    participant A as <system>
    participant S as <this service>
    A->>S: <call / event>
```

## Data mapping across systems
| Our field | <system A> | <event> | <system B> |
|---|---|---|---|

⚠ Note the rows where type, unit or timezone changes.

## Machine-readable contracts
- <links into contracts/>

## Outside this repo
- <link to the knowledge center for the parts other teams own>
