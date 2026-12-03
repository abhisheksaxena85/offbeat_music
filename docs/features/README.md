# Features

One folder per feature or module, created during planning (CLAUDE.md §2):

```
FEAT-NNN-<kebab-name>/
  requirement.md               from ../_templates/REQUIREMENT_TEMPLATE.md
  work-items/WI-NNN-<name>.md  from ../_templates/WORK_ITEM_TEMPLATE.md
  prompts/WI-NNN.prompt.md     from ../_templates/PROMPT_TEMPLATE.md
```

| ID | Feature | Folder |
|---|---|---|
| FEAT-001 | Music player UI/UX design (research → direction → all screens → two variants) | [`FEAT-001-music-player-ui-design/`](FEAT-001-music-player-ui-design/requirement.md) |
| FEAT-003 | Two modes in one app: the "Simple or Studio" question | [`FEAT-003-mode-question/`](FEAT-003-mode-question/requirement.md) |
| FEAT-002 | Build the Offbeat app in Flutter: both modes, every designed feature | [`FEAT-002-flutter-app/`](FEAT-002-flutter-app/requirement.md) |
| FEAT-004 | Studio extras on Android: visualizer, audio effects, WAV tags, icon package, voice search, cast | [`FEAT-004-studio-extras/`](FEAT-004-studio-extras/requirement.md) |
| FEAT-005 | Offbeat on macOS and Windows | [`FEAT-005-desktop-macos-windows/`](FEAT-005-desktop-macos-windows/requirement.md) |
