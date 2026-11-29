// Generates the two-colour geometric sleeves (design-direction.md, signature element 5) as SVG files.
const fs = require('fs');
const path = require('path');
const { ALBUMS, MIXES, ARTISTS } = require('./data');
const OUT = path.join(__dirname, '..', 'assets');
fs.mkdirSync(OUT, { recursive: true });

const P = {
  sun: (a, b) => `<circle cx="338" cy="186" r="112" fill="${b}"/>` +
    [0, 1, 2, 3].map((i) => `<rect x="${i % 2 ? 96 : 0}" y="${352 + i * 44}" width="${i % 2 ? 416 : 380}" height="22" fill="${b}"/>`).join(''),
  dots: (a, b) => { let s = ''; for (let r = 0; r < 4; r++) for (let c = 0; c < 4; c++) { const x = 88 + c * 112 + (r % 2 ? 56 : 0), y = 88 + r * 112; if (x > 470) continue; s += (r === 1 && c === 2) ? `<circle cx="${x}" cy="${y}" r="34" fill="none" stroke="${b}" stroke-width="12"/>` : `<circle cx="${x}" cy="${y}" r="40" fill="${b}"/>`; } return s; },
  diag: (a, b) => [0, 1, 2, 3, 4].map((i) => `<rect x="${-200 + i * 150}" y="-120" width="64" height="800" fill="${b}" transform="rotate(32 256 256)"/>`).join('') + `<circle cx="150" cy="372" r="74" fill="${a}"/><circle cx="150" cy="372" r="40" fill="${b}"/>`,
  halves: (a, b) => `<path d="M76 256a150 150 0 0 1 300 0z" fill="${b}"/><path d="M136 256a150 150 0 0 0 300 0z" fill="${b}" opacity=".55"/><rect x="76" y="250" width="360" height="12" fill="${a}"/>`,
  checker: (a, b) => { let s = ''; for (let r = 0; r < 4; r++) for (let c = -1; c < 4; c++) if ((r + c) % 2 === 0) s += `<rect x="${c * 128 + (r % 2 ? 32 : 0)}" y="${r * 128}" width="128" height="128" fill="${b}"/>`; return s; },
  arcs: (a, b) => [420, 330, 240, 150].map((r, i) => `<circle cx="0" cy="512" r="${r}" fill="${i % 2 ? a : b}"/>`).join('') + `<circle cx="398" cy="118" r="42" fill="${b}"/>`,
  bars: (a, b) => [[56, 250], [136, 400], [216, 170], [296, 330], [376, 90]].map(([x, h]) => `<rect x="${x}" y="${512 - h - 56}" width="56" height="${h}" fill="${b}"/>`).join('') + `<rect x="56" y="56" width="176" height="20" fill="${b}"/>`,
  waves: (a, b) => [0, 1, 2, 3, 4].map((i) => `<path d="M-20 ${130 + i * 70} Q 76 ${70 + i * 70} 172 ${130 + i * 70} T 364 ${130 + i * 70} T 556 ${130 + i * 70}" fill="none" stroke="${b}" stroke-width="${i === 2 ? 30 : 16}" stroke-linecap="round"/>`).join(''),
  rain: (a, b) => { let s = ''; for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) s += `<rect x="${40 + c * 84 + (r % 2 ? 42 : 0)}" y="${36 + r * 82}" width="14" height="${(r + c) % 3 === 0 ? 58 : 34}" rx="7" fill="${b}" transform="rotate(18 ${47 + c * 84} ${60 + r * 82})"/>`; return s; },
  crescent: (a, b) => `<circle cx="256" cy="256" r="150" fill="${b}"/><circle cx="318" cy="214" r="132" fill="${a}"/><circle cx="398" cy="392" r="16" fill="${b}"/>`,
  horizon: (a, b) => `<rect x="0" y="300" width="512" height="212" fill="${b}"/><path d="M146 300a110 110 0 0 1 220 0z" fill="${b}"/>` + [0, 1, 2].map((i) => `<rect x="${186 - i * 40}" y="${336 + i * 44}" width="${140 + i * 80}" height="14" fill="${a}"/>`).join(''),
  steps: (a, b) => [0, 1, 2, 3].map((i) => `<rect x="${64 + i * 96}" y="${352 - i * 96}" width="96" height="${96 + i * 96}" fill="${b}"/>`).join('') + `<circle cx="112" cy="112" r="40" fill="${b}"/>`,
  heart: (a, b) => `<path d="M256 396 C 120 300 96 220 150 170 C 196 128 240 150 256 186 C 272 150 316 128 362 170 C 416 220 392 300 256 396z" fill="${b}"/>`,
  person: (a, b) => `<circle cx="256" cy="200" r="92" fill="${b}"/><path d="M76 512a180 180 0 0 1 360 0z" fill="${b}"/>`,
};
const svg = (a, body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><rect width="512" height="512" fill="${a}"/>${body}</svg>\n`;
const files = [];
for (const x of ALBUMS) files.push([x.id, svg(x.a, P[x.p](x.a, x.b))]);
for (const x of MIXES) files.push([x.id, svg(x.a, P[x.p](x.a, x.b))]);
for (const x of ARTISTS) files.push([x.id, svg(x.a, P.person(x.a, x.b))]);
for (const [id, s] of files) fs.writeFileSync(path.join(OUT, `${id}.svg`), s);
console.log('sleeves written:', files.length);
