# Offbeat design sources

Generator for the artboards on the Design canvas (see [`../design-artifact.md`](../design-artifact.md)).

```
npm install              # lucide-static (icons), Bricolage Grotesque (offline preview font)
node gen/sleeves.js      # writes assets/*.svg
node gen/build.js        # writes project/*.dc.html and project/canvas.json   (arguments: main | A | all)

# checks and previews (need Playwright and Chrome; set CHROME_PATH if Chrome is elsewhere)
node preview/check.js    # touch targets, overflow, contrast, truncated text, runtime errors
node preview/lint.js     # dead links between artboards, colours outside the palette
node preview/render.js out.png A-S10-Home.dc.html
node preview/flow.js A-S02-Welcome.dc.html "text=Get started" expect:AB-S06-ChooseMode.dc.html   # follow links, check where they land
sh preview/sheets.sh A acoustic previews
```

| Folder | Contents |
|---|---|
| `gen/` | `kit.js` (tokens and shared components), `data.js` (fictional catalogue), `sleeves.js`, `datatone.js` (chart colour), `s_core.js` / `s_shared.js` / `s_studio.js` (screens), `screens.js`, `build.js` |
| `assets/` | 24 generated sleeve and artist images, and `urls.json` with their addresses on the canvas |
| `preview/` | Offline preview and checking tools. `shim.js` is a local stand-in for the canvas runtime and is never published |
| `previews/` | Contact sheets: `foundations.png`, `acoustic-*.png`, `studio-*.png`, and `modes-*.png` for the screens that connect the two modes |

`project/` (the built artboards) is not kept in the repo. The build reproduces it byte for byte; this was checked against the published canvas on 2026-11-30, and again after the mode question was added (WI-010, 74 artboards).
