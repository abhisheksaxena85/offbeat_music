// Builds every artboard into project/, plus canvas.json (layout) and boards.json (for the preview tool).
const fs = require('fs'); const path = require('path');
const kit = require('./kit');
const OUT = path.join(__dirname, '..', 'project');
fs.mkdirSync(OUT, { recursive: true });
for (const f of fs.readdirSync(OUT)) if (f.endsWith('.dc.html')) fs.unlinkSync(path.join(OUT, f));
const only = process.argv[2] || 'all';
require('./screens').build(only);
const B = kit.BOARDS;
// Canvas layout: Foundations on top; below it one row per group, Simple mode (Variant A "Acoustic") on the left, Studio mode (Variant B) on the right.
const GROUPS = [['first', 'first run'], ['main', 'main destinations'], ['collections', 'collections'], ['playback', 'playback'], ['tools', 'sound tools'], ['personal', 'personal'], ['states', 'system surfaces and states']];
const GAP = 80, PITCH = 1300, Y0 = 980 + 520, XB = 3840;
const boards = {}, order = [], notes = {};
const main = B.find((b) => b.file === 'Main.dc.html');
if (main) { boards[main.file] = { x: 0, y: 0, w: main.w, h: main.h, title: main.title }; order.push(main.file); }
GROUPS.forEach(([g, label], gi) => {
  const y = Y0 + gi * PITCH;
  for (const [v, x0, name] of [['A', 0, 'Simple mode'], ['B', XB, 'Studio mode']]) {
    const list = B.filter((b) => b.group === g && b.variant === v);
    if (!list.length) continue;
    let x = x0;
    for (const b of list) { const e = { x, y, w: b.w, h: b.h, title: b.title.replace(/ \((Acoustic|Studio)\)$/, '') }; if (b.interactive) e.is_interactive = true; if (b.w === 390 && b.h === 844) e.radius = 36; boards[b.file] = e; order.push(b.file); x += b.w + GAP; }
    notes[`t-${v}-${g}`] = { x: x0, y: y - 250, text: `${name}: ${label}`, kind: 'title1', maxW: Math.max(900, x - x0 - GAP) };
  }
});
// A screen that belongs to both modes sits half-way between the two blocks, level with its group, with a sticky note beside it.
const SHARED_NOTE = { first: 'One question, asked once, right after Welcome.\n\nSimple continues in the screens on the left. Studio continues in the screens on the right.' };
GROUPS.forEach(([g], gi) => {
  const list = B.filter((b) => b.group === g && b.variant === 'AB');
  if (!list.length) return;
  const y = Y0 + gi * PITCH;
  const endA = Math.max(0, ...Object.entries(boards).filter(([, e]) => e.y === y && e.x < XB).map(([, e]) => e.x + e.w));
  const total = list.reduce((s, b) => s + b.w, 0) + GAP * (list.length - 1);
  let x = Math.round((endA + XB - total) / 2);
  for (const b of list) { boards[b.file] = { x, y, w: b.w, h: b.h, title: b.title, is_interactive: true, radius: 36 }; order.push(b.file); x += b.w + GAP; }
  if (SHARED_NOTE[g]) notes[`n-AB-${g}`] = { x, y, w: 360, text: SHARED_NOTE[g] };
});
const canvas = { v: 3, createdOnFiles: { v: 1, at: '2026-11-30T00:00:00Z' }, title: 'Offbeat music player: two design variants', launch: { view: 'canvas' }, pages: [], boards, order, notes, designSystems: [] };
fs.writeFileSync(path.join(OUT, 'canvas.json'), JSON.stringify(canvas, null, 1));
fs.writeFileSync(path.join(OUT, 'boards.json'), JSON.stringify(B, null, 1));
const tot = B.reduce((s, b) => s + b.bytes, 0);
console.log(`built ${B.length} artboards, ${(tot / 1024).toFixed(0)} KB; largest: ` + [...B].sort((a, b) => b.bytes - a.bytes).slice(0, 3).map((b) => `${b.file} ${(b.bytes / 1024).toFixed(1)}K`).join(', '));
