// Static checks on the built artboards: dead links between artboards, and colours that are not tokens.
// usage: node preview/lint.js [prefix]
const fs = require('fs'); const path = require('path');
const P = path.join(__dirname, '..', 'project'); const prefix = process.argv[2] || '';
const { DARK, LIGHT, D } = require('../gen/kit');
const files = fs.readdirSync(P).filter((f) => f.endsWith('.dc.html'));
const norm = (h) => h.toUpperCase();
const allowed = new Set();
for (const t of [DARK, LIGHT]) for (const v of Object.values(t)) if (/^#/.test(v)) allowed.add(norm(v));
for (const a of D.ALBUMS) for (const k of ['a', 'b', 'accent', 'glow', 'deep']) allowed.add(norm(a[k]));
for (const m of [...D.MIXES, ...D.ARTISTS]) { allowed.add(norm(m.a)); allowed.add(norm(m.b)); }
['#26221F', '#0E0D0C', '#000000'].forEach((x) => allowed.add(x)); // vinyl grooves, scrim base
const { dataTone } = require('../gen/datatone'); for (const a of D.ALBUMS) allowed.add(norm(dataTone(a.accent))); // chart marks
let dead = 0, odd = 0, links = 0; const oddSet = {};
for (const f of files.filter((x) => x.startsWith(prefix))) {
  const t = fs.readFileSync(path.join(P, f), 'utf8'); const body = t.slice(t.indexOf('<x-dc>'), t.indexOf('</x-dc>'));
  for (const m of body.matchAll(/href="([^"#][^"]*\.dc\.html)"/g)) { links++; if (!files.includes(m[1])) { dead++; console.log('DEAD LINK', f, '->', m[1]); } }
  const markup = body.replace(/<helmet>[\s\S]*?<\/helmet>/, '');
  for (const m of markup.matchAll(/#[0-9a-fA-F]{6}\b/g)) if (!allowed.has(norm(m[0]))) { odd++; (oddSet[m[0]] = oddSet[m[0]] || new Set()).add(f); }
}
for (const [c, s] of Object.entries(oddSet)) console.log('OFF-SYSTEM COLOUR', c, 'in', [...s].slice(0, 4).join(', '));
console.log(`linted ${files.filter((x) => x.startsWith(prefix)).length} artboards: ${links} links between artboards, ${dead} dead; ${odd} off-system colour uses`);
