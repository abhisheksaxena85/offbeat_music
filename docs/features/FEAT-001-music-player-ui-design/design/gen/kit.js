// Lamplight kit: tokens + inline-styled building blocks shared by both variants.
// Everything returns literal markup with inline styles, as the Design canvas format expects.
const fs = require('fs');
const path = require('path');
const URLS = require('../assets/urls.json');
const NODES = require('lucide-static/icon-nodes.json');
const D = require('./data');

const DARK = { name: 'dark', bg: '#131110', s1: '#1C1917', s2: '#272320', s3: '#35302B', line: 'rgba(244,238,230,.10)', t1: '#F4EEE6', t2: '#B8AFA4', t3: '#988F84', danger: '#FF7A6B', ok: '#8FD9A8', onAcc: '#1B1505', dock: 'rgba(39,35,32,.80)', scrim: 'rgba(0,0,0,.55)', brass: '#F2C14E' };
const LIGHT = { name: 'light', bg: '#EDEAE4', s1: '#F6F4F0', s2: '#FFFFFF', s3: '#E2DED6', line: 'rgba(23,20,17,.10)', t1: '#171411', t2: '#575049', t3: '#6F675E', danger: '#B3261E', ok: '#1A6E3D', onAcc: '#1B1505', dock: 'rgba(255,255,255,.82)', scrim: 'rgba(23,20,17,.35)', brass: '#7A5A00' };
const FONT = "'Bricolage Grotesque','Arial Narrow',system-ui,sans-serif";
const T = {
  dxl: 'font-size:44px;line-height:44px;font-weight:800;font-stretch:75%;letter-spacing:-0.02em',
  dl: 'font-size:34px;line-height:36px;font-weight:800;font-stretch:75%;letter-spacing:-0.015em',
  dm: 'font-size:26px;line-height:28px;font-weight:700;font-stretch:75%;letter-spacing:-0.01em',
  title: 'font-size:20px;line-height:24px;font-weight:700;font-stretch:85%;letter-spacing:0',
  bodyL: 'font-size:16px;line-height:22px;font-weight:500;font-stretch:100%;letter-spacing:0',
  body: 'font-size:14px;line-height:20px;font-weight:400;font-stretch:100%;letter-spacing:0',
  label: 'font-size:13px;line-height:16px;font-weight:600;font-stretch:100%;letter-spacing:0',
  micro: 'font-size:11px;line-height:14px;font-weight:500;font-stretch:100%;letter-spacing:0',
};
const NUM = 'font-variant-numeric:tabular-nums';
const ELL = 'white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
const CENTER = 'display:flex;align-items:center;justify-content:center';

const hexA = (hex, a) => { const h = hex.replace('#', ''); return `rgba(${parseInt(h.slice(0, 2), 16)},${parseInt(h.slice(2, 4), 16)},${parseInt(h.slice(4, 6), 16)},${a})`; };
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');

function ic(name, o = {}) {
  const { s = 24, c = 'currentColor', w = 2, f = 'none', st = '' } = o;
  const n = NODES[name];
  if (!n) throw new Error('missing icon: ' + name);
  const kids = n.map(([tag, at]) => `<${tag} ${Object.entries(at).map(([k, v]) => `${k}="${v}"`).join(' ')}></${tag}>`).join('');
  return `<svg aria-hidden="true" width="${s}" height="${s}" viewBox="0 0 24 24" fill="${f}" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" style="flex:none;display:block${st ? ';' + st : ''}">${kids}</svg>`;
}
const img = (id, size, r, alt = '', extra = '') => { if (!URLS[id]) throw new Error('missing image: ' + id); return `<img src="${URLS[id]}" alt="${esc(alt)}" style="width:${size}px;height:${size}px;border-radius:${r};display:block;flex:none;object-fit:cover${extra ? ';' + extra : ''}">`; };
const sleeve = (id, size, alt = '', extra = '') => img(id, size, (size <= 64 ? 6 : 10) + 'px', alt, extra);
const face = (id, size, alt = '', extra = '') => img(id, size, '50%', alt, extra);

// File names. Stems must be unique across the canvas, so every file carries its variant letter.
// The mode question is the one screen that belongs to both modes: it has a single file, prefixed AB.
const MODE_FILE = 'AB-S06-ChooseMode.dc.html';
const names = (v) => { const f = (id, n) => `${v}-${id}-${n}.dc.html`; return {
  mode: MODE_FILE,
  launch: f('S01', 'Launch'), welcome: f('S02', 'Welcome'), access: f('S03', 'MusicAccess'), taste: f('S04', 'PickTaste'), signin: f('S05', 'SignIn'),
  home: f('S10', 'Home'), search: f('S11', 'Search'), results: f('S12', 'Results'), library: f('S13', 'Library'), studio: f('S14', 'Studio'), you: f('S15', 'You'),
  album: f('S20', 'Album'), playlist: f('S21', 'Playlist'), artist: f('S22', 'Artist'), genre: f('S23', 'Genre'), folders: f('S24', 'Folders'), downloads: f('S25', 'Downloads'), history: f('S26', 'History'),
  now: f('S30', 'NowPlaying'), dock: f('S31', 'Dock'), upnext: f('S32', 'UpNext'), lyrics: f('S33', 'Lyrics'), options: f('S34', 'TrackOptions'), addto: f('S35', 'AddToPlaylist'), sleep: f('S36', 'SleepTimer'),
  output: f('S37', 'OutputDevice'), share: f('S38', 'LyricShare'), viz: f('S39', 'Visualizer'), car: f('S40', 'CarMode'),
  eq: f('S50', 'Equalizer'), playback: f('S51', 'PlaybackSettings'), smart: f('S52', 'SmartPlaylist'), tags: f('S53', 'TagEditor'), info: f('S54', 'TrackInfo'),
  settings: f('S60', 'Settings'), appearance: f('S61', 'Appearance'), stats: f('S62', 'ListeningStats'), newpl: f('S63', 'NewPlaylist'),
  lock: f('S70', 'LockScreen'), widget: f('S71', 'Widget'), empty: f('S72', 'EmptyLibrary'), noresults: f('S73', 'NoResults'), offline: f('S74', 'Offline'), select: f('S75', 'SelectMode'),
  lightHome: f('S76a', 'LightHome'), lightNow: f('S76b', 'LightNowPlaying'),
}; };

// A real screen shown small and inert, for places where a choice has to show what it leads to.
// still(): links, buttons, headings and landmarks become plain boxes, so the copy can sit inside a link and stays out of the tab order.
function still(markup) {
  // every link and button the kit makes is a flex box, so a div lays out exactly the same
  for (const m of markup.matchAll(/<(a|button)\b[^>]*>/g)) if (!/display:(flex|grid|block)/.test(m[0])) throw new Error('still(): inline link or button: ' + m[0].slice(0, 90));
  if (/<(input|select|textarea)\b|\{\{/.test(markup)) throw new Error('still(): form fields and holes cannot be shown inert');
  return markup.replace(/<(\/?)(a|button|nav|h1|h2)\b/g, '<$1div').replace(/ (href|type|role|tabindex|aria-[a-z]+)="[^"]*"/g, '');
}
// mini(): a 390 x 844 screen scaled to the given width. The scale is a transform, so the copy lays out exactly like the real screen.
function mini(markup, w, o = {}) {
  const s = w / 390, h = Math.round(844 * s);
  return `<div aria-hidden="true" style="width:${w}px;height:${h}px;border-radius:${o.r ?? 10}px;overflow:hidden;position:relative;flex:none${o.st ? ';' + o.st : ''}"><div style="width:390px;height:844px;transform:scale(${s.toFixed(4)});transform-origin:0 0;pointer-events:none">${still(markup)}</div></div>`;
}

// A kit is bound to a theme, the album that is "playing" (it supplies the accent) and a variant.
function kit(theme, al, variant) {
  const c = theme, dark = c.name === 'dark', N = names(variant);
  const acc = dark ? al.accent : al.deep;            // accent as foreground
  const fill = dark ? al.accent : c.t1;              // primary fill
  const onFill = dark ? c.onAcc : c.bg;              // content on the primary fill
  const soft = dark ? hexA(al.accent, 0.16) : hexA(al.deep, 0.12);
  const glow = dark ? al.glow : hexA(al.accent, 0.55);
  const K = { c, dark, N, acc, fill, onFill, soft, glow, al, variant, T, ic, img, sleeve, face };

  K.txt = (style, color, content, o = {}) => `<${o.tag || 'div'} style="${T[style] || style};color:${color};margin:0${o.st ? ';' + o.st : ''}">${content}</${o.tag || 'div'}>`;
  K.iconBtn = (icon, label, o = {}) => {
    const { href, size = 44, color = c.t1, bg = 'transparent', is = 24, f = 'none', st = '', on = '' } = o;
    const style = `width:${size}px;height:${size}px;border-radius:50%;${CENTER};flex:none;color:${color};background:${bg}${st ? ';' + st : ''}`;
    return href ? `<a href="${href}" aria-label="${esc(label)}" style="${style}">${ic(icon, { s: is, f })}</a>` : `<button type="button" aria-label="${esc(label)}"${on} style="${style}">${ic(icon, { s: is, f })}</button>`;
  };
  K.pill = (label, o = {}) => {
    const { href, icon, primary = false, h = 52, st = '', f = 'none', on = '', bg = c.s2 } = o;
    const style = `height:${h}px;padding:0 ${icon ? 24 : 26}px 0 ${icon ? 20 : 26}px;border-radius:${h / 2}px;display:flex;align-items:center;justify-content:center;gap:8px;box-sizing:border-box;${T.bodyL};font-weight:600;background:${primary ? fill : bg};color:${primary ? onFill : c.t1}${st ? ';' + st : ''}`;
    const inner = (icon ? ic(icon, { s: 20, f }) : '') + label;
    return href ? `<a href="${href}" style="${style}">${inner}</a>` : `<button type="button"${on} style="${style}">${inner}</button>`;
  };
  // Chip: 44 px target with a 36 px visible pill.
  K.chip = (label, o = {}) => {
    const { on = false, href, icon } = o;
    const pill = `<span style="height:36px;padding:0 ${icon ? 14 : 16}px 0 ${icon ? 12 : 16}px;border-radius:18px;display:flex;align-items:center;gap:6px;${T.label};background:${on ? fill : c.s1};color:${on ? onFill : c.t1};border:1px solid ${on ? 'transparent' : c.line};box-sizing:border-box;white-space:nowrap">${icon ? ic(icon, { s: 16 }) : ''}${label}</span>`;
    const style = 'height:44px;display:flex;align-items:center;flex:none';
    return href ? `<a href="${href}" style="${style}">${pill}</a>` : `<button type="button" aria-pressed="${on}" style="${style}">${pill}</button>`;
  };
  K.chips = (items, st = '') => `<div class="sc" style="display:flex;gap:8px;padding:0 20px;overflow-x:auto${st ? ';' + st : ''}">${items.join('')}</div>`;
  K.head = (title, o = {}) => `<div style="display:flex;align-items:baseline;justify-content:space-between;gap:12px;padding:0 20px;margin:${o.mt ?? 28}px 0 ${o.mb ?? 12}px"><h2 style="${T.title};color:${c.t1};margin:0">${title}</h2>${o.link ? `<a href="${o.href || '#'}" style="${T.label};color:${c.t2};height:44px;margin:-14px -8px -14px 0;padding:0 8px;display:flex;align-items:center">${o.link}</a>` : ''}</div>`;
  // Small animated bars: marks the track that is playing.
  K.eqBars = (color = acc, s = 16) => `<span aria-hidden="true" style="display:flex;align-items:flex-end;gap:2px;height:${s}px;flex:none">${[0, 0.3, 0.15].map((d) => `<span style="width:3px;height:${s}px;border-radius:2px;background:${color};transform-origin:bottom;animation:eq 0.9s ease-in-out ${d}s infinite"></span>`).join('')}</span>`;
  // One list row. lead / trail are markup; title and sub are text.
  K.row = (o) => {
    const { lead = '', title, sub, trail = '', href, h = variant === 'A' ? 60 : 52, current = false, pad = 20, titleSt = '' } = o;
    const text = `<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${current ? acc : c.t1};${ELL}${titleSt ? ';' + titleSt : ''}">${title}</span>${sub ? `<span style="${T.label};font-weight:400;color:${c.t2};${ELL}">${sub}</span>` : ''}</span>`;
    const main = `display:flex;align-items:center;gap:12px;flex:1;min-width:0;min-height:${h}px`;
    return `<div style="display:flex;align-items:center;gap:4px;padding:0 ${trail ? pad - 8 : pad}px 0 ${pad}px;min-height:${h}px">${href ? `<a href="${href}" style="${main}">${lead}${text}</a>` : `<div style="${main}">${lead}${text}</div>`}${trail}</div>`;
  };
  K.trackRow = (title, o = {}) => {
    const t = D.track(title), dense = variant === 'B';
    const { lead = 'sleeve', index, current = false, trail = 'more', href = N.now, sub = t.artist } = o;
    const size = dense ? 40 : 48;
    let leadM = '';
    if (lead === 'sleeve') leadM = sleeve(t.album, size);
    if (lead === 'index') leadM = `<span style="width:24px;flex:none;${CENTER};${T.body};color:${c.t3};${NUM}">${current ? K.eqBars() : index}</span>`;
    const dur = `<span style="${T.label};font-weight:400;color:${c.t3};${NUM};flex:none;padding:0 4px">${t.dur}</span>`;
    const more = K.iconBtn('ellipsis', `More options for ${t.title}`, { href: N.options, color: c.t2, is: 20 });
    const trailM = { more, dur: dur + `<span style="width:8px;flex:none"></span>`, both: dur + more, drag: `<span style="width:44px;height:44px;${CENTER};color:${c.t3};flex:none">${ic('grip-vertical', { s: 20 })}</span>`, none: '' }[trail] ?? trail;
    return K.row({ lead: leadM, title: t.title, sub, trail: trailM, href, current, h: o.h });
  };
  // Compact tile for "Jump back in".
  K.tile = (id, label, href) => `<a href="${href}" style="display:flex;align-items:center;gap:10px;padding:6px;border-radius:14px;background:${c.s1};min-height:56px;box-sizing:border-box;min-width:0">${sleeve(id, 44)}<span style="${T.label};color:${c.t1};min-width:0;overflow:hidden;display:block;max-height:32px">${label}</span></a>`;
  // Shelf card: a sleeve with two lines under it.
  K.card = (id, title, sub, href, size = 148, round = false) => `<a href="${href}" style="display:flex;flex-direction:column;gap:8px;width:${size}px;flex:none">${round ? face(id, size) : sleeve(id, size)}<span style="display:flex;flex-direction:column;gap:1px${round ? ';align-items:center;text-align:center' : ''}"><span style="${T.body};font-weight:600;color:${c.t1};${round ? 'text-wrap:balance' : ELL};max-width:${size}px">${title}</span>${sub ? `<span style="${T.label};font-weight:400;color:${c.t2};${ELL};max-width:${size}px">${sub}</span>` : ''}</span></a>`;
  K.shelf = (cards) => `<div class="sc" style="display:flex;gap:14px;padding:0 20px;overflow-x:auto">${cards.join('')}</div>`;
  K.switchRow = (label, on, sub) => `<button type="button" role="switch" aria-checked="${on}" style="display:flex;align-items:center;gap:12px;width:100%;min-height:56px;padding:6px 16px;box-sizing:border-box"><span style="flex:1;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1}">${label}</span>${sub ? `<span style="${T.label};font-weight:400;color:${c.t2}">${sub}</span>` : ''}</span><span aria-hidden="true" style="width:52px;height:32px;border-radius:16px;background:${on ? fill : c.s3};display:flex;align-items:center;justify-content:${on ? 'flex-end' : 'flex-start'};padding:4px;box-sizing:border-box;flex:none"><span style="width:24px;height:24px;border-radius:50%;background:${on ? onFill : c.t2}"></span></span></button>`;
  K.navRow = (label, o = {}) => `<a href="${o.href || '#'}" style="display:flex;align-items:center;gap:12px;min-height:56px;padding:6px 12px 6px 16px;box-sizing:border-box">${o.icon ? `<span style="color:${c.t2};flex:none">${ic(o.icon, { s: 22 })}</span>` : ''}<span style="flex:1;display:flex;flex-direction:column;gap:1px;min-width:0"><span style="${T.bodyL};color:${o.danger ? c.danger : c.t1}">${label}</span>${o.sub ? `<span style="${T.label};font-weight:400;color:${c.t2};${ELL}">${o.sub}</span>` : ''}</span>${o.value ? `<span style="${T.body};color:${c.t2};flex:none">${o.value}</span>` : ''}${o.plain ? '' : `<span style="color:${c.t3};flex:none">${ic('chevron-right', { s: 20 })}</span>`}</a>`;
  K.group = (rows, st = '') => `<div style="margin:0 20px;border-radius:14px;background:${c.s1};display:flex;flex-direction:column;overflow:hidden${st ? ';' + st : ''}">${rows.join(`<div style="height:1px;background:${c.line};margin:0 16px"></div>`)}</div>`;
  K.caption = (text) => `<div style="${T.label};color:${c.t2};padding:0 36px;margin:24px 0 8px">${text}</div>`;
  K.segment = (items, on) => `<div role="radiogroup" style="display:flex;gap:4px;padding:4px;border-radius:26px;background:${c.s3}">${items.map((x, i) => `<button type="button" role="radio" aria-checked="${i === on}" style="flex:1;height:44px;border-radius:22px;${CENTER};${T.label};background:${i === on ? c.s2 : 'transparent'};color:${i === on ? c.t1 : c.t2}">${x}</button>`).join('')}</div>`;
  // Mode switch: the compact two-way control at the top of Settings, the same in both modes (FEAT-003).
  // The mode that is on is a pressed button; the other one is a link to the same screen in the other mode.
  // Same look as segment() one size down, so it fits the 48 px top bar: 44 px targets with a 36 px visible pill.
  K.modeSwitch = (o = {}) => {
    const opt = (label, on, href) => {
      const pill = `<span style="height:36px;padding:0 14px;border-radius:18px;display:flex;align-items:center;${T.label};background:${on ? c.s2 : 'transparent'};color:${on ? c.t1 : c.t2}">${label}</span>`;
      const style = 'height:44px;display:flex;align-items:center;flex:none';
      return on ? `<button type="button" aria-pressed="true" style="${style}">${pill}</button>` : `<a href="${href}" aria-label="Switch to ${label} mode" style="${style}">${pill}</a>`;
    };
    const A = variant === 'A';
    return `<div style="display:flex;align-items:center;gap:10px;margin-right:12px;flex:none"><span id="mode-label" style="${T.label};color:${c.t2}">Mode</span><div role="group" aria-labelledby="mode-label" style="display:flex;align-items:center;height:44px;padding:0 4px;border-radius:22px;background:${c.s3}">${opt('Simple', A, names('A').settings)}${opt('Studio', !A, names('B').settings)}</div></div>`;
  };
  // Seek bar: thick, rounded; shows the played part in the accent.
  K.seek = (pct, o = {}) => `<div style="display:flex;flex-direction:column;gap:8px"><div role="slider" aria-label="Position in track" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(pct)}" tabindex="0" style="height:44px;margin:-12px 0;display:flex;align-items:center;position:relative"><div style="width:100%;height:6px;border-radius:3px;background:${c.s3};overflow:hidden"><div style="width:${o.w || pct + '%'};height:6px;background:${acc}"></div></div><div style="position:absolute;left:${o.w || pct + '%'};width:16px;height:16px;margin-left:-8px;border-radius:50%;background:${c.t1}"></div></div><div style="display:flex;justify-content:space-between;${T.micro};color:${c.t2};${NUM}"><span>${o.t0 || '1:24'}</span><span>${o.t1 || '3:42'}</span></div></div>`;
  K.field = (placeholder, o = {}) => `<label style="display:flex;align-items:center;gap:10px;height:52px;padding:0 16px;border-radius:16px;background:${c.s1};border:1px solid ${o.focus ? acc : c.line};box-sizing:border-box;margin:0 ${o.m ?? 20}px"><span style="color:${c.t2};flex:none">${ic(o.icon || 'search', { s: 20 })}</span><input type="text" aria-label="${esc(o.label || placeholder)}" placeholder="${esc(placeholder)}" value="${esc(o.value || '')}" style="flex:1;min-width:0;background:transparent;border:0;outline:none;${T.bodyL};font-family:inherit;color:${c.t1}">${o.trail || ''}</label>`;
  // Top bar of a pushed screen.
  K.topBar = (o = {}) => `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 8px">${K.iconBtn(o.icon || 'chevron-left', o.backLabel || 'Back', { href: o.back || N.home })}${o.title ? `<div style="${T.label};color:${c.t1};flex:1;text-align:center;${ELL}">${o.title}</div>` : '<div style="flex:1"></div>'}${o.right || '<div style="width:44px"></div>'}</div>`;

  // ---- The dock (signature element 1) ----
  const tab = (key, icon, label, href, active, compact) => compact
    ? (active
      ? `<a href="${href}" aria-current="page" style="height:48px;padding:0 16px 0 14px;border-radius:24px;display:flex;align-items:center;gap:8px;background:${soft};color:${acc};${T.label};flex:none">${ic(icon, { s: 22 })}${label}</a>`
      : `<a href="${href}" aria-label="${label}" style="width:48px;height:48px;border-radius:24px;${CENTER};color:${c.t2};flex:none">${ic(icon, { s: 22 })}</a>`)
    : `<a href="${href}"${active ? ' aria-current="page"' : ''} style="flex:1;height:56px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;color:${active ? acc : c.t2};${T.micro};font-weight:600"><span style="width:52px;height:28px;border-radius:14px;${CENTER};background:${active ? soft : 'transparent'}">${ic(icon, { s: 20 })}</span>${label}</a>`;
  K.disc = (size, o = {}) => {
    const { pct = 38, playing = true, href = N.now, t = D.track('Salt in the Wiring'), ring = `conic-gradient(${acc} ${pct}%, ${c.s3} 0)` } = o;
    const inner = size - 8;
    return `<a href="${href}" aria-label="Open player. ${esc(t.title)} by ${esc(t.artist)}" style="width:${size}px;height:${size}px;border-radius:50%;background:${ring};${CENTER};flex:none;position:relative">${face(t.album, inner, '', playing ? 'animation:spin 9s linear infinite' : '')}<span aria-hidden="true" style="position:absolute;width:8px;height:8px;border-radius:50%;background:${c.s2}"></span></a>`;
  };
  const dockShell = (inner, o = {}) => `<nav aria-label="Main" style="position:absolute;left:${o.x ?? 16}px;right:${o.x ?? 16}px;bottom:22px;box-sizing:border-box;border-radius:${o.r ?? 32}px;background:${c.dock};backdrop-filter:blur(24px) saturate(1.4);border:1px solid ${c.line};${dark ? '' : 'box-shadow:0 8px 24px rgba(23,20,17,.12);'}${o.st || ''}">${inner}</nav>`;
  K.fade = (h = 150) => `<div aria-hidden="true" style="position:absolute;left:0;right:0;bottom:0;height:${h}px;background:linear-gradient(to top, ${c.bg} 22%, ${hexA(c.bg.length === 7 ? c.bg : '#131110', 0)});pointer-events:none"></div>`;
  // Variant A: tabs + spinning sleeve with progress ring + play/pause, in one bar.
  K.dockA = (active, o = {}) => {
    const { playing = true, empty = false, label = false, wrap = true } = o;
    const defs = [['home', 'house', 'Home', N.home], ['search', 'search', 'Search', N.search], ['library', 'library', 'Library', N.library]];
    const t = o.t || D.track('Salt in the Wiring');
    let left;
    if (label) {
      const d = defs.find((x) => x[0] === active);
      left = `<a href="${d[3]}" aria-current="page" aria-label="${d[2]}" style="width:48px;height:48px;border-radius:24px;${CENTER};background:${soft};color:${acc};flex:none">${ic(d[1], { s: 22 })}</a><span style="flex:1;min-width:0;display:flex;flex-direction:column;padding:0 8px"><span style="${T.micro};color:${c.t2}">Now playing</span><span style="${T.label};color:${c.t1};${ELL}">${t.title}</span></span>`;
    } else left = defs.map(([k, i, l, h]) => tab(k, i, l, h, k === active, true)).join('') + (empty ? '' : '<span style="flex:1"></span>');
    const player = empty ? '' : K.disc(48, { playing, t, pct: o.pct ?? 38 }) + K.iconBtn(playing ? 'pause' : 'play', playing ? 'Pause' : 'Play', { bg: fill, color: onFill, is: 20, f: 'currentColor', st: playing ? '' : 'border-radius:14px' });
    const inner = `<div style="height:64px;display:flex;align-items:center;gap:4px;padding:0 8px${empty ? ';justify-content:center' : ''}">${left}${player}</div>`;
    return wrap ? dockShell(inner, { x: empty ? 82 : 16 }) : inner;
  };
  // Variant B: full mini-player row above a five-tab bar.
  K.dockB = (active, o = {}) => {
    const { playing = true, empty = false, wrap = true, pct = 38 } = o;
    const t = o.t || D.track('Salt in the Wiring');
    const mini = empty ? '' : `<div style="display:flex;align-items:center;gap:10px;padding:8px 6px 8px 10px"><a href="${N.now}" style="display:flex;align-items:center;gap:10px;flex:1;min-width:0;min-height:44px">${sleeve(t.album, 40)}<span style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="${T.label};color:${c.t1};${ELL}">${t.title}</span><span style="${T.micro};color:${c.t2};${ELL}">${t.artist}</span></span></a>${K.iconBtn('skip-back', 'Previous track', { color: c.t1, is: 20, f: 'currentColor' })}${K.iconBtn(playing ? 'pause' : 'play', playing ? 'Pause' : 'Play', { bg: fill, color: onFill, is: 20, f: 'currentColor', st: playing ? '' : 'border-radius:14px' })}${K.iconBtn('skip-forward', 'Next track', { color: c.t1, is: 20, f: 'currentColor' })}</div><div aria-hidden="true" style="height:2px;background:${c.s3};margin:0 14px;border-radius:1px;overflow:hidden"><div style="width:${pct}%;height:2px;background:${acc}"></div></div>`;
    const tabs = [['home', 'house', 'Home', N.home], ['search', 'search', 'Search', N.search], ['library', 'library', 'Library', N.library], ['studio', 'sliders-vertical', 'Studio', N.studio], ['you', 'user', 'You', N.you]].map(([k, i, l, h]) => tab(k, i, l, h, k === active, false)).join('');
    const inner = `${mini}<div style="display:flex;align-items:center;padding:2px 6px 4px">${tabs}</div>`;
    return wrap ? dockShell(inner, { x: 12, r: 28 }) : inner;
  };
  K.dock = (active, o) => (variant === 'A' ? K.dockA(active, o) : K.dockB(active, o));

  // ---- Sheets ----
  K.sheet = (body, o = {}) => `<div style="position:absolute;inset:0;background:${c.scrim}"></div><div role="dialog" aria-label="${esc(o.label || 'Sheet')}" style="position:absolute;left:0;right:0;bottom:0;${o.top != null ? `top:${o.top}px;` : ''}border-radius:28px 28px 0 0;background:${c.s2};display:flex;flex-direction:column;box-sizing:border-box;padding-bottom:${o.pb ?? 34}px;overflow:hidden"><div aria-hidden="true" style="width:36px;height:4px;border-radius:2px;background:${c.s3};align-self:center;margin:10px 0 ${o.gap ?? 8}px;flex:none"></div>${body}</div>`;

  // ---- Phone frame ----
  // No status bar is drawn: the top 54 px and the bottom strip are left empty for the real system chrome.
  K.phone = (body, o = {}) => {
    const { dock, glow: g = false, over = '', pad = dock ? (variant === 'A' ? 120 : 172) : 34, scroll = true, bg = c.bg, fade = !!dock, glowColor = glow } = o;
    const back = g ? `radial-gradient(130% 62% at 15% 0%, ${glowColor} 0%, ${hexA(dark ? '#131110' : '#EDEAE4', 0)} 100%), ${bg}` : bg;
    return `<div style="width:390px;height:844px;box-sizing:border-box;position:relative;overflow:hidden;background:${back};color:${c.t1};font-family:${FONT};font-stretch:100%">` +
      `<div class="sc" style="position:absolute;inset:0;overflow-y:${scroll ? 'auto' : 'hidden'};padding:54px 0 ${pad}px;box-sizing:border-box">${body}</div>` +
      (fade ? K.fade(variant === 'A' ? 150 : 210) : '') + (dock || '') + over + `</div>`;
  };
  return K;
}

// ---- Artboard file + registry ----
const BOARDS = [];
const HELMET = `<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wdth,wght@12..96,75..100,200..800&display=swap" rel="stylesheet">
<style>
body{margin:0}
a{color:inherit;text-decoration:none}
button{font:inherit;color:inherit;background:none;border:0;padding:0;margin:0;cursor:pointer;text-align:inherit}
input{font:inherit}
:focus-visible{outline:2px solid currentColor;outline-offset:2px}
.sc{scrollbar-width:none}
.sc::-webkit-scrollbar{display:none}
@keyframes spin{to{transform:rotate(360deg)}}
@keyframes eq{0%,100%{transform:scaleY(.35)}50%{transform:scaleY(1)}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>`;
const STATIC = `class Component extends DCLogic {\nrenderVals() {\nreturn {};\n}\n}`;
function artboard(o) {
  const { file, title, w = 390, h = 844, body, script = STATIC, props = {}, group, variant, interactive = false, radius } = o;
  const dp = JSON.stringify({ ...props, $preview: { width: w, height: h } }).replace(/&/g, '&amp;').replace(/'/g, '&#39;');
  const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>${esc(title)}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
${HELMET}
</helmet>
${body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='${dp}'>
${script}
</script>
</body>
</html>
`;
  BOARDS.push({ file, title, w, h, group, variant, interactive, radius, bytes: html.length });
  fs.mkdirSync(path.join(__dirname, '..', 'project'), { recursive: true });
  fs.writeFileSync(path.join(__dirname, '..', 'project', file), html);
  return html;
}
module.exports = { DARK, LIGHT, FONT, T, NUM, ELL, CENTER, hexA, esc, ic, img, sleeve, face, names, MODE_FILE, still, mini, kit, artboard, BOARDS, D, URLS };
