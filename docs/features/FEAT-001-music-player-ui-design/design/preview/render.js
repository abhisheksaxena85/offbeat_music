// Render artboards offline through the shim. usage: node preview/render.js out.png file1 [file2 ...] [--cols N] [--scale S]
const fs = require('fs'); const path = require('path');
let chromium; try { ({ chromium } = require('playwright')); } catch (e) { ({ chromium } = require('/opt/npm-tools/node_modules/playwright')); }
const ROOT = path.join(__dirname, '..');
const URLS = require('../assets/urls.json'); const BYURL = Object.fromEntries(Object.entries(URLS).map(([k, v]) => [v, k]));
const FONTCSS = `@font-face{font-family:'Bricolage Grotesque';src:url(http://local/font.woff2) format('woff2');font-weight:200 800;font-stretch:75% 100%;font-style:normal}`;
async function route(page) {
  await page.route('**/*', (r) => {
    const u = new URL(r.request().url());
    if (u.hostname === 'fonts.googleapis.com') return r.fulfill({ contentType: 'text/css', body: FONTCSS });
    if (u.pathname === '/font.woff2') return r.fulfill({ contentType: 'font/woff2', body: fs.readFileSync(path.join(ROOT, 'node_modules/@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-standard-normal.woff2')) });
    if (u.pathname.endsWith('/support.js')) return r.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(path.join(__dirname, 'shim.js')) });
    if (u.pathname.startsWith('/_blob/')) { const id = BYURL[u.pathname]; return id ? r.fulfill({ contentType: 'image/svg+xml', body: fs.readFileSync(path.join(ROOT, 'assets', id + '.svg')) }) : r.fulfill({ status: 404, body: '' }); }
    if (u.pathname === '/sheet.html') return r.fulfill({ contentType: 'text/html', body: global.SHEET });
    const f = path.join(ROOT, 'project', decodeURIComponent(u.pathname.replace(/^\/project\//, '')));
    if (fs.existsSync(f)) return r.fulfill({ contentType: 'text/html', body: fs.readFileSync(f) });
    return r.fulfill({ status: 404, body: 'nf' });
  });
}
(async () => {
  const args = process.argv.slice(2); const out = args.shift();
  const opt = (n, d) => { const i = args.indexOf(n); if (i < 0) return d; const v = args[i + 1]; args.splice(i, 2); return v; };
  const cols = +opt('--cols', 5), scale = +opt('--scale', 1), click = opt('--click', ''), wait = +opt('--wait', 500);
  const boards = JSON.parse(fs.readFileSync(path.join(ROOT, 'project', 'boards.json'), 'utf8'));
  const files = args.length ? args : boards.map((b) => b.file);
  const dims = (f) => { const b = boards.find((x) => x.file === f) || { w: 390, h: 844 }; return b; };
  const b = await chromium.launch({ executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome', args: ['--no-sandbox'] });
  const problems = [];
  if (files.length === 1) {
    const d = dims(files[0]); const p = await b.newPage({ viewport: { width: d.w, height: d.h }, deviceScaleFactor: scale }); await route(p);
    p.on('console', (m) => { if (/DC-|rror/.test(m.text())) problems.push(files[0] + ': ' + m.text()); }); p.on('pageerror', (e) => problems.push(files[0] + ': PAGEERROR ' + e.message));
    await p.goto('http://local/project/' + files[0]); await p.waitForTimeout(wait);
    for (const sel of click ? click.split('|') : []) { await p.click(sel); await p.waitForTimeout(350); }
    await p.screenshot({ path: out });
  } else {
    const gap = 24; let x = 0, y = 0, rowH = 0, W = 0; const cells = [];
    files.forEach((f, i) => { const d = dims(f); if (i % cols === 0 && i) { x = 0; y += rowH + gap + 22; rowH = 0; } cells.push({ f, x, y, w: d.w, h: d.h }); x += d.w + gap; W = Math.max(W, x); rowH = Math.max(rowH, d.h); });
    const H = y + rowH + 22;
    global.SHEET = `<body style="margin:0;background:#3a3a3a;position:relative;width:${W}px;height:${H}px">` + cells.map((c) => `<div style="position:absolute;left:${c.x}px;top:${c.y}px;font:12px sans-serif;color:#fff">${c.f.replace('.dc.html', '')}</div><iframe src="/project/${c.f}" style="position:absolute;left:${c.x}px;top:${c.y + 18}px;width:${c.w}px;height:${c.h}px;border:0"></iframe>`).join('') + '</body>';
    const p = await b.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: scale }); await route(p);
    p.on('console', (m) => { if (/DC-|rror/.test(m.text())) problems.push(m.text()); }); p.on('pageerror', (e) => problems.push('PAGEERROR ' + e.message));
    await p.goto('http://local/sheet.html'); await p.waitForTimeout(wait + 600);
    await p.screenshot({ path: out });
  }
  await b.close();
  console.log(problems.length ? 'PROBLEMS:\n' + [...new Set(problems)].join('\n') : 'no runtime problems', '->', out);
})();
