# Question layout and decision map

## Full question

Use this for every question unless the user said "quick".

```
**Question N of about M: <the decision, as a question>**

*Why now:* <one or two sentences on what this decision unblocks or what depends on it>

**Option A: <name>.** <What it means in practice. What it costs in effort, money or complexity. What it rules out or makes harder later.>

**Option B: <name>.** <Same three things.>

**Option C: <name>.** <Only if there is a real third option.>

**Recommendation: <letter>.** <Reasoning tied to the brief, the standards and earlier answers. Two to four sentences.>

**What would change this:** <the circumstance in which a different option is right>
```

Rules:

- Two or three options. Never one, never four.
- Each option gets all three parts: meaning, cost, what it rules out.
- The recommendation must give a reason, not restate the option.
- "What would change this" is required. It tells the user when to overrule you.
- If options were drawn in `<work>/decision-current.md`, say so in one line under the question.

## Quick question

When the user says "quick", for that question only:

```
**Question N: <the decision>** Recommend <option> because <one reason>. Alternative: <option>. OK?
```

## Probe batch

Use this in the adversarial sweep. At most five probes per batch.

```
**Sweep: <area> (batch N)**

1. <specific probe>? *Suggest:* <the answer you would give, if you have one>
2. ...

Answer by number. "Agree" accepts every suggestion.
```

Rules:

- Every probe is specific to this project. Name the actual page, record, endpoint or system.
- Give a suggested answer where you have a reasoned one, so the user can agree instead of composing.
- A probe whose answer needs trade-offs weighed is not a probe. Make it a decision node and ask it in the full layout.

## Decision map

`<records>/decision-map.md` holds one Mermaid flowchart. Rewrite the whole file after each answer.

````
# Decision map

```mermaid
flowchart TD
  root[<project name>]
  root --> d1[Interface: web UI]:::done
  root --> d2[Data: SQLite]:::done
  root --> d3[Stack]:::open
  d1 --> d4[State handling]:::open
  d2 --> d5[Backup]:::current
  d2 --> d6[Export format]:::parked
  classDef done fill:#d5f0e3,stroke:#0f6e56,color:#04342c
  classDef current fill:#faeeda,stroke:#854f0b,color:#412402
  classDef open fill:#f1efe8,stroke:#5f5e5a,color:#2c2c2a
  classDef parked fill:#ffffff,stroke:#888780,color:#5f5e5a,stroke-dasharray:4
```

Settled: 2. Current: 1. Open: 2. Parked: 1.
````

Rules:

- A done node's label is `<topic>: <choice>`.
- Sweep areas are nodes labelled `Sweep: <area>`, done as `Sweep: <area>: <result>`.
- An open contradiction is a node labelled `Conflict: <X> vs <Y>`, marked current until resolved.
- Exactly one node is current.
- An arrow means "depends on".
- Keep labels under about 30 characters.

## Option diagrams

`<work>/decision-current.md` holds the diagrams for the question being asked, one small Mermaid block per option under a heading with the option's letter and name. Replace the contents for each new question. Clear it when grilling ends.
