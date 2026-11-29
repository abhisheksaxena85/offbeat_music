[PROJECT RULES — re-read CLAUDE.md before acting]
1. Read docs/work-items/BACKLOG.md: is a WI In Progress? Finish it before anything else.
2. New module/feature/change → PLAN first (CLAUDE.md §2): FEAT folder, requirement.md, impact analysis, WIs with acceptance criteria, one prompt per WI, BACKLOG updated. No code yet.
3. Existing architecture/behaviour changes → ADR + user confirmation before implementing.
4. EXECUTE one WI at a time (CLAUDE.md §3): In Progress → Before snapshot → run prompt → format/analyze/test → After record → CHANGELOG (+ARCHITECTURE w/ history snapshot) → Done → next.
5. Out-of-scope discoveries become new Proposed WIs. Never delete history.
