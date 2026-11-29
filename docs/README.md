# offbeat_music — Project Docs

This folder is the project's memory. Every feature, change, decision and architecture revision is recorded here **before or alongside** the code change, so nothing changes untracked.

The binding rules live in [`../CLAUDE.md`](../CLAUDE.md). This page is the quick guide.

## Lifecycle of a request

```
Request ──► PLAN ─────────────────────────────► EXECUTE (one WI at a time) ──────────────► CLOSE
            • FEAT folder + requirement.md       • In Progress                              • Done in BACKLOG
            • impact analysis (+ADR if needed)   • Before snapshot                          • next WI
            • work items + acceptance criteria   • run WI prompt
            • one prompt per WI                  • format / analyze / test
            • BACKLOG updated                    • After record, CHANGELOG, ARCHITECTURE
```

## Where things live

| Path | Purpose |
|---|---|
| `work-items/BACKLOG.md` | Single source of truth for what is planned, in progress, done |
| `features/FEAT-NNN-<name>/` | Requirement, work items and prompts for one feature/module |
| `architecture/ARCHITECTURE.md` | The **current** architecture |
| `architecture/history/` | Immutable snapshots of every previous architecture |
| `decisions/` | ADRs — why the architecture changed |
| `changelog/CHANGELOG.md` | Every shipped WI, newest first |
| `_templates/` | Templates for requirements, WIs, prompts, ADRs |

## Rules in one breath

Plan first, no code without a WI, one WI in progress at a time, verify before closing, document in the same step, never rewrite history.
