// Follows links through the prototype offline and prints where each tap lands.
// usage: node preview/flow.js Start.dc.html "selector or text=Label" ["selector" ...] [--shot out.png]
// A step written as "back" goes back in history; a step like "expect:File.dc.html" fails the run if the current artboard differs.
const fs = require('fs'); const path = require('path');
let chromium; try { ({ chromium } = require('playwright')); } catch (e) { ({ chromium } = require('/opt/npm-tools/node_modules/playwright')); }
const ROOT = path.join(__dirname, '..');
const URLS = require('../assets/urls.json'); const BYURL = Object.fromEntries(Object.entries(URLS).map(([k, v]) => [v, k]));
const FONTCSS = `@font-face{font-family:'Bricolage Grotesque';src:url(http://local/font.woff2) format('woff2');font-weight:200 800;font-stretch:75% 100%;font-style:normal}`;
(async () => {
  const args = process.argv.slice(2); const si = args.indexOf('--shot'); let shot = null; if (si >= 0) { shot = args[si + 1]; args.splice(si, 2); }
  const start = args.shift();
  const b = await chromium.launch({ executablePath: process.env.CHROME_PATH || '/usr/bin/google-chrome', args: ['--no-sandbox'] });
  const p = await b.newPage({ viewport: { width: 390, height: 844 } });
  const problems = [];
  p.on('console', (m) => { if (/DC-|rror/.test(m.text())) problems.push(m.text()); }); p.on('pageerror', (e) => problems.push('PAGEERROR ' + e.message));
  await p.route('**/*', (r) => {
    const u = new URL(r.request().url());
    if (u.hostname === 'fonts.googleapis.com') return r.fulfill({ contentType: 'text/css', body: FONTCSS });
    if (u.pathname === '/font.woff2') return r.fulfill({ contentType: 'font/woff2', body: fs.readFileSync(path.join(ROOT, 'node_modules/@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-standard-normal.woff2')) });
    if (u.pathname.endsWith('/support.js')) return r.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(path.join(__dirname, 'shim.js')) });
    if (u.pathname.startsWith('/_blob/')) { const id = BYURL[u.pathname]; return id ? r.fulfill({ contentType: 'image/svg+xml', body: fs.readFileSync(path.join(ROOT, 'assets', id + '.svg')) }) : r.fulfill({ status: 404, body: '' }); }
    const f = path.join(ROOT, 'project', decodeURIComponent(u.pathname.replace(/^\/project\//, '')));
    return fs.existsSync(f) ? r.fulfill({ contentType: 'text/html', body: fs.readFileSync(f) }) : r.fulfill({ status: 404, body: 'nf' });
  });
  const here = () => decodeURIComponent(new URL(p.url()).pathname.split('/').pop());
  await p.goto('http://local/project/' + start); await p.waitForTimeout(400);
  console.log('start      ', here());
  let failed = false;
  for (const step of args) {
    if (step.startsWith('expect:')) { const want = step.slice(7); const ok = here() === want; if (!ok) failed = true; console.log(ok ? '  ok        ' : '  MISMATCH  ', 'on', here(), ok ? '' : '(expected ' + want + ')'); continue; }
    if (step === 'back') await p.goBack(); else await p.click(step, { timeout: 4000 });
    await p.waitForTimeout(400);
    console.log(step.padEnd(34).slice(0, 34), '->', here());
  }
  if (shot) await p.screenshot({ path: shot });
  await b.close();
  if (problems.length) { console.log('PROBLEMS:\n' + [...new Set(problems)].join('\n')); failed = true; }
  process.exit(failed ? 1 : 0);
})();
