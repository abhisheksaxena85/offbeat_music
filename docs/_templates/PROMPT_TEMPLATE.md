# Prompt — WI-NNN: <Title>

> Execute only after the previous WI is Done. Follow CLAUDE.md §3 exactly.

## Context

- Project: offbeat_music (Flutter). Current architecture: `docs/architecture/ARCHITECTURE.md` vN.
- Feature: FEAT-NNN — <name>. Requirement: `docs/features/FEAT-NNN-<name>/requirement.md`.
- Completed before this: WI-NNN (what it delivered).

## Task

Precise instruction of what to build or change. Include names of classes, functions, widgets, and behaviours.

## Files allowed to change

- `lib/...` (new)
- `test/...` (new)

Do **not** modify any other file. If another file must change, stop and record it in the WI.

## Constraints

- Follow existing conventions in ARCHITECTURE.md §5.
- No new dependencies unless listed here: …
- Keep public APIs from earlier WIs unchanged unless stated.

## Steps

1. Mark WI-NNN In Progress (WI file + BACKLOG); fill "Before".
2. …
3. …

## Verification

```bash
dart format .
flutter analyze
flutter test
```

Plus check each acceptance criterion in the WI file.

## Close-out

Fill "After" in the WI, add CHANGELOG entry, update ARCHITECTURE (snapshot first) if structure changed, mark Done in WI + BACKLOG, report to the user, then move to the next WI.
