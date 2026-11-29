# Runbook: building Offbeat with Claude Code

This folder holds 41 work items (WI-013 to WI-053). Each has a self-contained prompt for Claude Code in `prompts/`. `CLAUDE.md` in the project root makes Claude Code follow the process: one work item at a time, checks must pass, docs updated, one commit per work item.

## 1. Before the first run

| Need | Why |
|---|---|
| Flutter SDK (stable), Xcode with an iOS simulator, CocoaPods, Android Studio with an emulator (API 34+) | Every work item builds and tests on both platforms |
| Node.js 18+ | To build the design artboards (`node gen/build.js all`), which are the exact screen specs |
| An Android emulator or phone with some music files on it | Library scan and playback (from WI-019) |
| **A real iPhone with synced, non-DRM music** | The iOS simulator has no music library; WI-019 and WI-022 need a device for the iOS part |
| Your approval of ADR-001 to ADR-008 (`docs/decisions/`) | CLAUDE.md §2.3: no code work item after WI-013 starts before the decisions are approved |

Approve the decisions by telling Claude Code (or this chat): "ADR-001 to ADR-008 accepted". It sets each to `Accepted` with the date. To change one, say what you want instead; the ADR is revised before any code depends on it.

## 2. Running the work items

In a terminal at the project root:

```
claude
```

Then say:

- `Run WI-013` for the first one (git and baseline; it needs no approval).
- `continue` (or `next`) to start the next `Ready` work item after the previous one is `Done`.

Claude Code reads `CLAUDE.md`, the backlog and the work item's prompt, does the work, runs `dart format`, `flutter analyze` and `flutter test`, fills in the work item's "Before" and "After" sections, updates the changelog and backlog, commits as `WI-NNN: <title>`, reports in a few lines and stops.

Tips:
- Start each work item in a fresh session (`/clear`) so the context stays small. Each prompt carries everything it needs.
- Review the report and the screenshots in `screenshots/WI-NNN/` before saying `continue`.
- If Claude Code stops with `Blocked`, it says what it needs (a decision, a device, an answer). Answer, then say `continue`.
- To change something already done, ask for it as a change; it becomes a new feature or bug item that references the original work item (CLAUDE.md §1).

## 3. Order and checkpoints

| Phase | Work items | Checkpoint for you |
|---|---|---|
| A. Foundation | WI-013 – WI-018 | Look at the component gallery screenshots (WI-018) |
| B. Library | WI-019 – WI-023 | **Read the spike report (WI-019).** If ADR-005 needs to change, that happens before WI-022 |
| C. Playback | WI-024 – WI-025 | Try background playback and lock-screen controls on your phone |
| D. Shell and mode | WI-026 – WI-029 | First run with the mode question, both shells |
| E. Shared screens | WI-030 – WI-039 | The app is usable end to end in both modes after WI-039 |
| F. Studio tools | WI-040 – WI-049 | Equalizer on Android (WI-041), crossfade (WI-043) |
| G. System and quality | WI-050 – WI-053 | **WI-053 asks you for the app identifier** |

## 4. What is not in this plan

Streaming, accounts, downloads, the visualizer and a few effects are deferred (ADR-008, and "Proposed / parked" in the backlog). If the music-source question (FEAT-002 Q1) is answered "streaming" or "both", they become a new feature.

## 5. Optional: rules reminder hook

`CLAUDE.md` mentions a hook that re-injects `docs/RULES_REMINDER.md` on every message. It is not installed (there is no `.claude/` folder in the project). To install it, place the `settings.json` sent earlier in this chat at `.claude/settings.json`. Claude Code loads `CLAUDE.md` either way.
