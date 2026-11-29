// Automated checks on every artboard (offline, through the shim):
//   targets  : links, buttons, inputs and sliders smaller than 44 x 44 px
//   overflow : content sticking out of the artboard horizontally (outside a scroller)
//   contrast : text below WCAG AA against its computed background (4.5:1, or 3:1 from 24 px)
//   clipped  : single-line text that is being truncated
// usage: node preview/check.js [prefix]      e.g. node preview/check.js A-
const fs = require('fs'); const path = require('path');
let chromium; try { ({ chromium } = require('playwright')); } catch (e) { ({ chromium } = require('/opt/npm-tools/node_modules/playwright')); }
const ROOT = path.join(__dirname, '..');
const URLS = require('../assets/urls.json'); const BYURL = Object.fromEntries(Object.entries(URLS).map(([k, v]) => [v, k]));
const FONTCSS = `@font-face{font-family:'Bricolage Grotesque';src:url(http://local/font.woff2) format('woff2');font-weight:200 800;font-stretch:75% 100%;font-style:normal}`;
(async () => {
  const prefix = process.argv[2] || '';
  const boards = JSON.parse(fs.readFileSync(path.join(ROOT, 'project', 'boards.json'), 'utf8')).filter((b) => b.file.startsWith(prefix));
  const b = await chromium.launch({ executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome', args: ['--no-sandbox'] });
  const totals = { targets: 0, overflow: 0, contrast: 0, clipped: 0, runtime: 0 }; const lines = [];
  for (const bd of boards) {
    const p = await b.newPage({ viewport: { width: bd.w, height: bd.h } });
    const rt = [];
    p.on('console', (m) => { if (/DC-|rror/.test(m.text())) rt.push(m.text()); }); p.on('pageerror', (e) => rt.push('PAGEERROR ' + e.message));
    await p.route('**/*', (r) => {
      const u = new URL(r.request().url());
      if (u.hostname === 'fonts.googleapis.com') return r.fulfill({ contentType: 'text/css', body: FONTCSS });
      if (u.pathname === '/font.woff2') return r.fulfill({ contentType: 'font/woff2', body: fs.readFileSync(path.join(ROOT, 'node_modules/@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-standard-normal.woff2')) });
      if (u.pathname.endsWith('/support.js')) return r.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(path.join(__dirname, 'shim.js')) });
      if (u.pathname.startsWith('/_blob/')) { const id = BYURL[u.pathname]; return id ? r.fulfill({ contentType: 'image/svg+xml', body: fs.readFileSync(path.join(ROOT, 'assets', id + '.svg')) }) : r.fulfill({ status: 404, body: '' }); }
      const f = path.join(ROOT, 'project', decodeURIComponent(u.pathname.replace(/^\/project\//, '')));
      return fs.existsSync(f) ? r.fulfill({ contentType: 'text/html', body: fs.readFileSync(f) }) : r.fulfill({ status: 404, body: 'nf' });
    });
    await p.goto('http://local/project/' + bd.file); await p.waitForTimeout(350);
    const res = await p.evaluate((W) => {
      const out = { targets: [], overflow: [], contrast: [], clipped: [] };
      const parse = (s) => { const m = /rgba?\(([^)]+)\)/.exec(s); if (!m) return null; const v = m[1].split(',').map((x) => parseFloat(x)); return { r: v[0], g: v[1], b: v[2], a: v.length > 3 ? v[3] : 1 }; };
      const lum = (c) => { const f = (x) => { x /= 255; return x <= 0.03928 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b); };
      const over = (top, under) => ({ r: top.r * top.a + under.r * (1 - top.a), g: top.g * top.a + under.g * (1 - top.a), b: top.b * top.a + under.b * (1 - top.a), a: 1 });
      const visible = (el) => { const r = el.getBoundingClientRect(); if (r.width === 0 || r.height === 0) return false; const s = getComputedStyle(el); return s.visibility !== 'hidden' && s.display !== 'none'; };
      const name = (el) => (el.getAttribute('aria-label') || el.textContent || el.tagName).trim().replace(/\s+/g, ' ').slice(0, 40);
      // background behind an element: walk up, blending solid colours; a gradient or image stops the walk (reported as unknown)
      const bgOf = (el) => { const stack = []; let n = el; let unknown = false; while (n && n.nodeType === 1) { const s = getComputedStyle(n); if (s.backgroundImage && s.backgroundImage !== 'none') { const c = parse(s.backgroundColor); if (c && c.a === 1) { stack.push(c); break; } unknown = true; break; } const c = parse(s.backgroundColor); if (c && c.a > 0) { stack.push(c); if (c.a === 1) break; } if (parseFloat(s.opacity) < 1) unknown = true; n = n.parentElement; } if (unknown || !stack.length) return null; let base = stack.pop(); if (base.a < 1) return null; while (stack.length) base = over(stack.pop(), base); return base; };
      const inScroller = (el) => { let n = el.parentElement; while (n) { const s = getComputedStyle(n); if (/auto|scroll|hidden/.test(s.overflowX) && n.scrollWidth > n.clientWidth + 1) return true; n = n.parentElement; } return false; };
      const dimmed = (el) => { let n = el; while (n && n.nodeType === 1) { if (parseFloat(getComputedStyle(n).opacity) < 1) return true; n = n.parentElement; } return false; };
      for (const el of document.querySelectorAll('x-dc a, x-dc button, x-dc input, x-dc [role=slider]')) {
        if (!visible(el)) continue; const r = el.getBoundingClientRect(); const s = getComputedStyle(el);
        if (s.position === 'absolute' && r.width >= W - 2) continue; // full-screen scrim buttons
        if (el.tagName === 'INPUT') { const lab = el.closest('label'); if (lab && lab.getBoundingClientRect().height >= 44) continue; }
        if (el.tagName === 'A' && el.closest('p')) continue;
        if (r.width < 43.5 || r.height < 43.5) out.targets.push(`${name(el)} ${Math.round(r.width)}x${Math.round(r.height)}`);
      }
      const walker = document.createTreeWalker(document.querySelector('x-dc'), NodeFilter.SHOW_TEXT);
      const seen = new Set();
      while (walker.nextNode()) {
        const t = walker.currentNode; if (!t.nodeValue.trim()) continue; const el = t.parentElement; if (!el || seen.has(el) || !visible(el)) continue; seen.add(el);
        const r = el.getBoundingClientRect(); const s = getComputedStyle(el);
        if (r.right > W + 1 && !inScroller(el)) out.overflow.push(`${name(el)} right=${Math.round(r.right)}`);
        if (s.textOverflow === 'ellipsis' && el.scrollWidth > el.clientWidth + 1) out.clipped.push(name(el));
        if (dimmed(el)) continue; // deliberately disabled content
        const fg = parse(s.color); const bg = bgOf(el); if (!fg || !bg) continue;
        const f2 = fg.a < 1 ? over(fg, bg) : fg; const L1 = lum(f2), L2 = lum(bg); const ratio = (Math.max(L1, L2) + 0.05) / (Math.min(L1, L2) + 0.05);
        const size = parseFloat(s.fontSize); const need = size >= 24 ? 3 : 4.5;
        if (ratio < need) out.contrast.push(`${name(el)} ${ratio.toFixed(2)}:1 (needs ${need}) ${s.color} on rgb(${Math.round(bg.r)},${Math.round(bg.g)},${Math.round(bg.b)})`);
      }
      return out;
    }, bd.w);
    res.runtime = rt;
    for (const k of Object.keys(totals)) { totals[k] += res[k].length; }
    const bad = ['runtime', 'targets', 'overflow', 'contrast'].filter((k) => res[k].length);
    if (bad.length || res.clipped.length) lines.push(`${bd.file}\n` + ['runtime', 'targets', 'overflow', 'contrast', 'clipped'].filter((k) => res[k].length).map((k) => `   ${k}: ${[...new Set(res[k])].join(' | ')}`).join('\n'));
    await p.close();
  }
  await b.close();
  console.log(lines.join('\n'));
  console.log(`\nchecked ${boards.length} artboards -> runtime ${totals.runtime}, small targets ${totals.targets}, overflow ${totals.overflow}, contrast ${totals.contrast}, truncated ${totals.clipped}`);
})();
