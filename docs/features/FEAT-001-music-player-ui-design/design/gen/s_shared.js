// Screens that exist in both variants (Studio adds density and controls inside the same skeleton).
const { DARK, LIGHT, FONT, T, NUM, ELL, CENTER, hexA, esc, ic, sleeve, face, kit, artboard, D, URLS, names, MODE_FILE, mini } = require('./kit');
const { vName, lt, homePhone } = require('./s_core');
const brass = D.album('summer'); // the brass fallback palette, used when nothing is playing
const tag = (v) => `(${vName(v)})`;
const INNER = 844 - 54 - 34; // usable height of a screen without a dock

// ---------- S-01 Launch ----------
function launch(v) {
  const K = kit(DARK, brass, v), { c, N } = K;
  const body = `<a href="${N.welcome}" aria-label="Offbeat. Continue" style="height:${INNER}px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:28px"><span aria-hidden="true" style="position:relative;width:140px;height:92px;display:block"><span style="position:absolute;left:48px;top:0;width:92px;height:92px;border-radius:50%;background:${c.brass}"></span><span style="position:absolute;left:0;top:0;width:92px;height:92px;border-radius:12px;background:${c.t1}"></span></span><span style="${T.dxl};color:${c.t1}">Offbeat</span></a>`;
  artboard({ file: N.launch, title: `S-01 Launch ${tag(v)}`, body: K.phone(body, { glow: true }), group: 'first', variant: v, interactive: true });
}

// ---------- S-02 Welcome ----------
function welcome(v) {
  const K = kit(DARK, brass, v), { c, N } = K;
  const fan = `<div aria-hidden="true" style="position:relative;height:300px;margin-top:36px;flex:none">${sleeve('nightbus', 180, '', 'position:absolute;left:28px;top:56px;transform:rotate(-10deg)')}${sleeve('lanterns', 180, '', 'position:absolute;right:28px;top:56px;transform:rotate(9deg)')}${sleeve('lowtide', 210, '', 'position:absolute;left:90px;top:24px;box-shadow:0 18px 40px rgba(0,0,0,.45)')}</div>`;
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column">${fan}<div style="flex:1"></div><div style="padding:0 20px;display:flex;flex-direction:column;gap:14px"><h1 style="${T.dxl};margin:0;color:${c.t1}">Just press play.</h1><p style="${T.bodyL};font-weight:400;color:${c.t2};margin:0;text-wrap:pretty">Offbeat keeps the screen quiet so the music does the talking. The colours come from whatever you put on.</p></div><div style="padding:28px 20px 8px;display:flex;flex-direction:column;gap:6px">${K.pill('Get started', { href: N.mode, primary: true })}${v === 'B' ? `<a href="${N.signin}" style="height:48px;${CENTER};${T.label};color:${c.t2}">I already have an account</a>` : ''}</div></div>`;
  artboard({ file: N.welcome, title: `S-02 Welcome ${tag(v)}`, body: K.phone(body, { glow: true }), group: 'first', variant: v, interactive: true });
}

// ---------- S-06 Choose your mode (one screen, shared by both modes) ----------
// Asked once, between Welcome and Music access. Each answer is one link: it shows that mode's real Home in miniature,
// carries the mode's name on a button, and says in one sentence what the mode is. Nothing is pre-selected.
// Nothing is playing yet during first run, so the screen is brass; the two miniatures play "Second Summer",
// the brass sleeve, so the whole screen keeps to one accent.
const MODES = [
  ['A', 'Simple', 'Play, search and your library. Nothing else in the way.'],
  ['B', 'Studio', 'All of Simple, plus an equalizer, stats and more tools.'],
];
function chooseMode() {
  const K = kit(DARK, brass, 'A'), { c } = K;
  const answer = ([v, name, text]) => `<a href="${names(v).access}" style="display:flex;flex-direction:column;min-width:0;padding:8px 8px 16px;border-radius:14px;background:${c.s1}">${mini(homePhone(v, DARK, { playing: 'Second Summer' }), 153, { st: `box-shadow:0 0 0 1px ${c.line}` })}<span style="height:52px;margin-top:12px;border-radius:26px;${CENTER};${T.bodyL};font-weight:600;background:${K.fill};color:${K.onFill}">${name}</span><span style="${T.body};color:${c.t2};padding:12px 6px 0;text-wrap:pretty">${text}</span></a>`;
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column">${K.topBar({ back: names('A').welcome })}<div style="padding:28px 20px 0;display:flex;flex-direction:column;gap:10px"><h1 style="${T.dxl};margin:0;color:${c.t1}">Simple or Studio?</h1><p style="${T.bodyL};font-weight:400;color:${c.t2};margin:0;text-wrap:pretty">Choose a mode to start. You can switch any time in Settings.</p></div><div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:12px;padding:28px 20px 0">${MODES.map(answer).join('')}</div></div>`;
  artboard({ file: MODE_FILE, title: 'S-06 Choose your mode', body: K.phone(body, { glow: true }), group: 'first', variant: 'AB', interactive: true });
}

// ---------- S-03 Music access ----------
function access(v) {
  const K = kit(DARK, brass, v), { c, N } = K;
  const point = (t) => `<li style="display:flex;gap:12px;align-items:flex-start"><span style="color:${K.acc};flex:none;margin-top:1px">${ic('check', { s: 20 })}</span><span style="${T.body};color:${c.t1}">${t}</span></li>`;
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column">${K.topBar({ back: N.mode })}<div style="padding:28px 20px 0;display:flex;flex-direction:column;gap:16px"><span aria-hidden="true" style="width:88px;height:88px;border-radius:50%;background:${c.s1};${CENTER};color:${K.acc}">${ic('folder-open', { s: 36 })}</span><h1 style="${T.dl};margin:8px 0 0;color:${c.t1}">Let Offbeat find your music</h1><p style="${T.bodyL};font-weight:400;color:${c.t2};margin:0;text-wrap:pretty">Offbeat reads the songs stored on this phone so you can play them here. Nothing leaves your phone.</p><ul style="list-style:none;margin:8px 0 0;padding:0;display:flex;flex-direction:column;gap:12px">${point('Songs, albums and playlists appear in your Library')}${point('New files are picked up when you add them')}${point('You can change this in Settings at any time')}</ul></div><div style="flex:1"></div>
<sc-if value="{{asking}}" hint-placeholder-val="{{true}}"><div style="padding:0 20px 8px;display:flex;flex-direction:column;gap:6px"><button type="button" onClick="{{allow}}" style="height:52px;border-radius:26px;${CENTER};${T.bodyL};font-weight:600;background:${K.fill};color:${K.onFill}">Allow access</button><a href="${N.home}" style="height:48px;${CENTER};${T.label};color:${c.t2}">Not now</a></div></sc-if>
<sc-if value="{{scanning}}" hint-placeholder-val="{{false}}"><div style="margin:0 20px 8px;padding:18px;border-radius:14px;background:${c.s1};display:flex;flex-direction:column;gap:12px"><div style="${T.title};color:${c.t1}">Finding your music</div><div role="progressbar" aria-label="Scan progress" aria-valuemin="0" aria-valuemax="100" aria-valuenow="62" style="height:6px;border-radius:3px;background:${c.s3};overflow:hidden"><div style="width:62%;height:6px;background:${K.acc}"></div></div><div style="${T.body};color:${c.t2};${NUM}">1,248 songs in 96 albums so far</div>${K.pill('Continue', { href: N.home, primary: true, st: 'margin-top:4px' })}</div></sc-if></div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { scanning: false };
}
renderVals() {
return { asking: !this.state.scanning, scanning: this.state.scanning, allow: () => this.setState({ scanning: true }) };
}
}`;
  artboard({ file: N.access, title: `S-03 Music access ${tag(v)}`, body: K.phone(body), script, group: 'first', variant: v, interactive: true });
}

// ---------- S-11 Search: browse ----------
const BROWSE = [['mix-rain', 'Unwind'], ['halfblue', 'Jazz'], ['nightbus', 'Electronic'], ['kitchen', 'Indie'], ['marine', 'Film songs'], ['velvet', 'Soul']];
function searchField(K, o = {}) {
  const { c, N, variant } = K;
  const trail = o.value ? K.iconBtn('x', 'Clear search', { href: N.search, color: c.t2, is: 20, st: 'margin-right:-12px' }) : (variant === 'B' ? K.iconBtn('mic', 'Search by voice', { color: c.t2, is: 20, st: 'margin-right:-12px' }) : '');
  return K.field('Songs, artists or a lyric', { value: o.value, trail, label: 'Search', m: o.m });
}
function search(v) {
  const K = kit(DARK, lt, v), { c, N } = K;
  const recent = (q) => `<div style="display:flex;align-items:center;gap:4px;padding:0 12px 0 20px;min-height:48px"><a href="${N.results}" style="display:flex;align-items:center;gap:12px;flex:1;min-width:0;min-height:48px"><span style="color:${c.t3};flex:none">${ic('clock', { s: 20 })}</span><span style="${T.bodyL};font-weight:400;color:${c.t1};${ELL}">${q}</span></a>${K.iconBtn('x', `Remove ${q} from recent searches`, { color: c.t3, is: 18 })}</div>`;
  const tile = ([id, label]) => `<a href="${v === 'A' ? N.results : N.genre}" style="display:flex;align-items:center;gap:12px;padding:8px;border-radius:14px;background:${c.s1};min-height:64px;box-sizing:border-box">${sleeve(id, 48)}<span style="${T.bodyL};font-weight:600;color:${c.t1}">${label}</span></a>`;
  const body = `<h1 style="${v === 'A' ? T.dl : T.dm};margin:0;padding:8px 20px 16px;color:${c.t1}">Search</h1>${searchField(K)}
${K.head('Recent', { link: 'Clear', mt: 24, mb: 4 })}${recent('low tide')}${recent('juno varela')}${recent('songs for rain')}
${K.head('Browse', { mt: 20 })}<div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:8px;padding:0 20px">${BROWSE.map(tile).join('')}</div>`;
  artboard({ file: N.search, title: `S-11 Search ${tag(v)}`, body: K.phone(body, { dock: K.dock('search') }), group: 'main', variant: v, interactive: true });
}

// ---------- S-12 Search: results ----------
function results(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const top = `<a href="${N.album}" style="display:flex;align-items:center;gap:14px;margin:0 20px;padding:12px;border-radius:14px;background:${c.s1}">${sleeve('lowtide', 72)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:2px"><span style="${T.dm};color:${c.t1};${ELL}">Low Tide Radio</span><span style="${T.label};font-weight:400;color:${c.t2}">Album by Mira Solanke</span></span><span style="width:48px;height:48px;border-radius:50%;background:${K.fill};color:${K.onFill};${CENTER};flex:none">${ic('play', { s: 20, f: 'currentColor', st: 'margin-left:2px' })}</span></a>`;
  const lyric = K.row({ lead: sleeve('lowtide', B ? 40 : 48), title: 'Salt in the Wiring', sub: `<span style="color:${K.acc};font-weight:600">Low tide</span> radio, play it slow`, href: N.now, trail: K.iconBtn('ellipsis', 'More options for Salt in the Wiring', { href: N.options, color: c.t2, is: 20 }) });
  const artist = K.row({ lead: face('art-mira', B ? 40 : 48), title: 'Mira Solanke', sub: 'Artist', href: N.artist, trail: `<span style="width:44px;height:44px;${CENTER};color:${c.t3};flex:none">${ic('chevron-right', { s: 20 })}</span>` });
  const body = `<div style="display:flex;align-items:center;padding:4px 20px 0 8px">${K.iconBtn('chevron-left', 'Back to search', { href: N.search })}<div style="flex:1;min-width:0">${searchField(K, { value: 'low tide', m: 0 })}</div></div>
${B ? K.chips([K.chip('All', { on: true }), K.chip('Songs'), K.chip('Albums'), K.chip('Artists'), K.chip('Playlists'), K.chip('Lyrics')], 'margin-top:10px') : ''}
${K.head('Top result', { mt: B ? 14 : 22 })}${top}
${K.head('Songs', { mt: 22, mb: 4 })}${K.trackRow('Low Tide Radio', { trail: B ? 'both' : 'more' })}${K.trackRow('Slack Water', { trail: B ? 'both' : 'more' })}
${K.head('In the lyrics', { mt: 18, mb: 4 })}${lyric}
${K.head('Artists', { mt: 18, mb: 4 })}${artist}`;
  artboard({ file: N.results, title: `S-12 Search results ${tag(v)}`, body: K.phone(body, { dock: K.dock('search') }), group: 'main', variant: v, interactive: true });
}

// ---------- S-13 Library (+ S-72 Empty library) ----------
const PLAYLISTS = [['mix-monday', 'Monday, gently', '24 songs'], ['mix-drive', 'Long drive', '58 songs'], ['mix-rain', 'Rain on the window', '30 songs'], ['mix-late', 'Late shift', '40 songs'], ['mix-radio', 'Offbeat Radio', '50 songs']];
function libraryHead(K) {
  const { c, N, variant: v } = K, B = v === 'B';
  const tools = B ? K.iconBtn('arrow-up-down', 'Sort', { color: c.t2, is: 20 }) + K.iconBtn('layout-grid', 'Show as grid', { color: c.t2, is: 20 }) + K.iconBtn('list-checks', 'Select', { href: N.select, color: c.t2, is: 20 }) : '';
  const chips = B ? [K.chip('Playlists', { on: true }), K.chip('Albums'), K.chip('Artists'), K.chip('Songs'), K.chip('Folders', { href: N.folders }), K.chip('Downloads', { href: N.downloads })] : [K.chip('Playlists', { on: true }), K.chip('Albums'), K.chip('Artists'), K.chip('Songs'), K.chip('Downloaded')];
  return `<div style="display:flex;align-items:center;justify-content:space-between;padding:${B ? '4px 8px 4px' : '8px 8px 12px'} 20px"><h1 style="${B ? T.dm : T.dl};margin:0;color:${c.t1}">Library</h1><div style="display:flex">${tools}${K.iconBtn('plus', 'New playlist', { href: N.newpl, color: c.t1 })}</div></div>${K.chips(chips)}`;
}
function library(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const pin = (id, label, href) => `<a href="${href}" style="display:flex;flex-direction:column;gap:6px;min-width:0">${sleeve(id, 108)}<span style="${T.label};color:${c.t1};${ELL}">${label}</span></a>`;
  const done = `<span title="Downloaded" style="width:28px;height:44px;${CENTER};color:${c.ok};flex:none">${ic('circle-check', { s: 18 })}</span>`;
  const rows = PLAYLISTS.map(([id, t, n], i) => K.row({ lead: sleeve(id, B ? 40 : 48), title: t, sub: `Playlist, ${n}`, href: N.playlist, trail: (B && i % 2 === 0 ? done : '') + K.iconBtn('ellipsis', `More options for ${t}`, { href: N.options, color: c.t2, is: 20 }) })).join('');
  const body = `${libraryHead(K)}
<div style="display:flex;align-items:center;gap:6px;padding:0 20px;margin:${B ? 14 : 22}px 0 10px;color:${c.t2}">${ic('pin', { s: 16 })}<h2 style="${T.label};margin:0;color:${c.t2}">Pinned</h2></div>
<div style="display:grid;grid-template-columns:repeat(3, minmax(0, 1fr));gap:13px;padding:0 20px">${pin('liked', 'Liked songs', N.playlist)}${pin('lowtide', 'Low Tide Radio', N.album)}${pin('mix-drive', 'Long drive', N.playlist)}</div>
<div style="height:${B ? 12 : 18}px"></div>${rows}`;
  artboard({ file: N.library, title: `S-13 Library ${tag(v)}`, body: K.phone(body, { dock: K.dock('library') }), group: 'main', variant: v, interactive: true });
}
function emptyLibrary(v) {
  const K = kit(DARK, brass, v), { c, N } = K;
  const ghost = (rot, x) => `<span style="position:absolute;left:${x}px;top:10px;width:96px;height:96px;border-radius:10px;border:2px dashed rgba(244,238,230,.24);box-sizing:border-box;transform:rotate(${rot}deg);background:${c.bg}"></span>`;
  const body = `${libraryHead(K)}<div style="display:flex;flex-direction:column;align-items:flex-start;gap:12px;padding:56px 20px 0"><div aria-hidden="true" style="position:relative;width:220px;height:120px">${ghost(-8, 0)}${ghost(6, 110)}${ghost(0, 55)}</div><h2 style="${T.dm};margin:12px 0 0;color:${c.t1}">Nothing here yet</h2><p style="${T.bodyL};font-weight:400;color:${c.t2};margin:0;text-wrap:pretty">Songs you save, or copy onto this phone, show up here.</p><div style="display:flex;flex-direction:column;gap:10px;margin-top:12px;align-self:stretch">${K.pill('Find something to play', { href: N.search, primary: true })}${K.pill('Scan this phone', { href: N.access, icon: 'folder-open' })}</div></div>`;
  artboard({ file: N.empty, title: `S-72 Empty library ${tag(v)}`, body: K.phone(body, { dock: K.dock('library', { empty: true }) }), group: 'states', variant: v, interactive: true });
}

// ---------- S-20 Album (+ S-34 Track options, S-35 Add to playlist as sheets over it) ----------
function albumBody(K) {
  const { c, N, variant: v } = K, B = v === 'B';
  const vinyl = `<span aria-hidden="true" style="position:absolute;left:${B ? 78 : 96}px;top:8px;width:${B ? 152 : 184}px;height:${B ? 152 : 184}px;border-radius:50%;background:radial-gradient(circle, ${K.al.accent} 0 17%, rgba(0,0,0,0) 17.5%), repeating-radial-gradient(circle, #26221f 0 1px, #0e0d0c 1px 5px)"></span>`;
  const S = B ? 168 : 200;
  const names = ['Salt in the Wiring', 'Low Tide Radio', 'Harbour Lights, Off', 'Gulls Over the Car Park', 'Shipping Forecast', 'Borrowed Jacket', 'Pier Song', 'Slack Water'];
  const badge = `<span style="height:22px;padding:0 8px;border-radius:11px;border:1px solid ${c.line};display:inline-flex;align-items:center;${T.micro};color:${c.t2};box-sizing:border-box">FLAC 24-bit</span>`;
  return `${K.topBar({ right: (B ? K.iconBtn('circle-arrow-down', 'Download album', { color: c.t1, is: 22 }) : '') + K.iconBtn('ellipsis', 'More options', { href: N.options }) })}
<div style="padding:8px 20px 0"><div style="position:relative;height:${S}px">${vinyl}${sleeve('lowtide', S, 'Album cover: Low Tide Radio', 'position:relative;box-shadow:10px 0 24px rgba(0,0,0,.35)')}</div>
<h1 style="${T.dl};margin:${B ? 16 : 20}px 0 8px;color:${c.t1}">Low Tide Radio</h1>
<div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap"><a href="${N.artist}" style="display:flex;align-items:center;gap:8px;min-height:44px;margin:-6px 0">${face('art-mira', 24)}<span style="${T.label};color:${c.t1}">Mira Solanke</span></a><span style="${T.label};font-weight:400;color:${c.t3};${NUM}">2025, 8 songs, 31 min</span>${B ? badge : ''}</div>
<div style="display:flex;align-items:center;gap:10px;margin-top:${B ? 14 : 18}px">${K.pill('Play', { icon: 'play', primary: true, f: 'currentColor', href: N.now, h: B ? 48 : 52 })}${K.pill('Shuffle', { icon: 'shuffle', href: N.now, h: B ? 48 : 52 })}<span style="flex:1"></span>${K.iconBtn('heart', 'Unlike album', { color: K.acc, f: 'currentColor' })}</div></div>
<div style="height:${B ? 10 : 14}px"></div>
${names.map((n, i) => K.trackRow(n, { lead: 'index', index: i + 1, current: i === 0, trail: B ? 'both' : 'dur', sub: '', h: B ? 46 : 52 })).join('')}
${B ? `<a href="${N.info}" style="display:block;padding:14px 20px 0;${T.label};font-weight:400;color:${c.t3}">Released 14 March 2025 on Harbour &amp; Tide. Credits and details</a>` : ''}`;
}
function album(v) {
  const K = kit(DARK, lt, v), { N } = K;
  artboard({ file: N.album, title: `S-20 Album ${tag(v)}`, body: K.phone(albumBody(K), { dock: K.dock('home'), glow: true }), group: 'collections', variant: v, interactive: true });
}
function trackOptions(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const quick = (icon, label, href, o = {}) => `<${href ? `a href="${href}"` : 'button type="button"'} style="flex:1;height:76px;border-radius:14px;background:${c.s3};display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;color:${o.color || c.t1};${T.label}">${ic(icon, { s: 22, f: o.f || 'none' })}${label}</${href ? 'a' : 'button'}>`;
  const item = (icon, label, href) => `<a href="${href || N.now}" style="display:flex;align-items:center;gap:16px;min-height:52px;padding:0 20px"><span style="color:${c.t2};flex:none">${ic(icon, { s: 22 })}</span><span style="${T.bodyL};color:${c.t1}">${label}</span></a>`;
  const body = `<div style="display:flex;align-items:center;gap:12px;padding:6px 12px 14px 20px">${sleeve('lowtide', 48)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1};${ELL}">Harbour Lights, Off</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">Mira Solanke</span></span>${K.iconBtn('x', 'Close', { href: N.album, color: c.t2, is: 20 })}</div>
<div style="display:flex;gap:8px;padding:0 20px 10px">${quick('heart', 'Like')}${quick('circle-plus', 'Add to playlist', N.addto)}${quick('share-2', 'Share')}</div>
${item('list-start', 'Play next')}${item('list-plus', 'Add to queue')}${item('disc-3', 'Go to album', N.album)}${item('user', 'Go to artist', N.artist)}${item('moon', 'Sleep timer', N.sleep)}${B ? item('circle-arrow-down', 'Download') + item('info', 'Track info', N.info) + item('tag', 'Edit tags', N.tags) : ''}`;
  artboard({ file: N.options, title: `S-34 Track options ${tag(v)}`, body: K.phone(albumBody(K), { dock: K.dock('home'), glow: true, scroll: false, over: K.sheet(body, { label: 'Track options', pb: 30 }) }), group: 'playback', variant: v, interactive: true });
}
function addToPlaylist(v) {
  const K = kit(DARK, lt, v), { c, N } = K;
  const mark = (on) => `<span style="width:44px;height:44px;${CENTER};color:${on ? K.acc : c.t3};flex:none">${ic(on ? 'circle-check' : 'circle', { s: 24 })}</span>`;
  const rows = [['liked', 'Liked songs', '212 songs', false], ...PLAYLISTS.slice(0, 4).map((p, i) => [...p, i === 0])].map(([id, t, n, on]) => `<button type="button" aria-pressed="${on}" style="display:flex;align-items:center;gap:12px;width:100%;min-height:60px;padding:0 12px 0 20px;box-sizing:border-box">${sleeve(id, 48)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1};${ELL}">${t}</span><span style="${T.label};font-weight:400;color:${c.t2}">${on ? 'Added' : n}</span></span>${mark(on)}</button>`).join('');
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:4px 20px 14px"><h2 style="${T.title};margin:0;color:${c.t1}">Add to playlist</h2>${K.pill('Done', { href: N.album, primary: true, h: 44 })}</div>
${K.field('Find a playlist', { icon: 'search' })}
<a href="${N.newpl}" style="display:flex;align-items:center;gap:12px;min-height:60px;padding:0 20px;margin-top:8px"><span style="width:48px;height:48px;border-radius:6px;background:${c.s3};${CENTER};color:${c.t1};flex:none">${ic('plus', { s: 22 })}</span><span style="${T.bodyL};color:${c.t1}">New playlist</span></a>${rows}`;
  artboard({ file: N.addto, title: `S-35 Add to playlist ${tag(v)}`, body: K.phone(albumBody(K), { dock: K.dock('home'), glow: true, scroll: false, over: K.sheet(body, { label: 'Add to playlist', pb: 30 }) }), group: 'playback', variant: v, interactive: true });
}

// ---------- S-21 Playlist ----------
function playlist(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const list = ['Salt in the Wiring', 'Tin Roof Rain', 'Borrowed Sunlight', 'Chai at Midnight', 'Velvet Static', 'Windowseat', 'Small Hours', 'Loose Change'];
  const people = B ? `<div style="display:flex;align-items:center;gap:10px;padding:14px 20px 0"><span style="display:flex">${['art-mira', 'art-juno', 'art-asha'].map((id, i) => face(id, 28, '', `border:2px solid ${c.bg};box-sizing:border-box${i ? ';margin-left:-8px' : ''}`)).join('')}</span><span style="${T.label};font-weight:400;color:${c.t2};flex:1">You and 2 others add to this</span><a href="#" style="${T.label};color:${c.t1};height:44px;margin:-8px -8px -8px 0;padding:0 8px;display:flex;align-items:center">Invite</a></div>` : '';
  const sort = B ? `<div style="display:flex;align-items:center;justify-content:space-between;padding:12px 8px 0 20px"><button type="button" style="height:44px;display:flex;align-items:center;gap:8px;${T.label};color:${c.t2}">${ic('arrow-up-down', { s: 16 })}Custom order</button><span style="display:flex">${K.iconBtn('search', 'Find in playlist', { color: c.t2, is: 20 })}${K.iconBtn('list-checks', 'Select', { href: N.select, color: c.t2, is: 20 })}</span></div>` : '';
  const body = `${K.topBar({ back: N.library, right: (B ? K.iconBtn('circle-arrow-down', 'Download playlist', { color: c.ok, is: 22 }) : '') + K.iconBtn('ellipsis', 'More options', { href: N.options }) })}
<div style="display:flex;gap:16px;align-items:flex-end;padding:8px 20px 0">${sleeve('mix-monday', B ? 120 : 140, 'Playlist cover: Monday, gently')}<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:6px;padding-bottom:2px"><h1 style="${T.dl};margin:0;color:${c.t1}">Monday, gently</h1><span style="${T.label};color:${c.t2}">Made for you</span><span style="${T.label};font-weight:400;color:${c.t3};${NUM}">24 songs, 1 hr 32 min</span></div></div>
${people}
<div style="display:flex;align-items:center;gap:10px;padding:${B ? 14 : 20}px 20px 0">${K.pill('Play', { icon: 'play', primary: true, f: 'currentColor', href: N.now, h: B ? 48 : 52 })}${K.pill('Shuffle', { icon: 'shuffle', href: N.now, h: B ? 48 : 52 })}<span style="flex:1"></span>${K.iconBtn('circle-plus', 'Add songs', { color: c.t1 })}</div>
${sort}<div style="height:${B ? 2 : 14}px"></div>
${list.map((n) => K.trackRow(n, { trail: B ? 'both' : 'more' })).join('')}`;
  artboard({ file: N.playlist, title: `S-21 Playlist ${tag(v)}`, body: K.phone(body, { dock: K.dock('library') }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-22 Artist ----------
function artist(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const about = B ? `${K.head('About', { mt: 22 })}<p style="${T.body};color:${c.t2};margin:0;padding:0 20px;text-wrap:pretty">Mira Solanke writes slow, salt-air songs from a harbour town. Low Tide Radio is her second album.</p>${K.head('Fans also like', { mt: 22 })}${K.shelf([K.card('art-juno', 'Juno Varela', '', N.artist, 96, true), K.card('art-riya', 'Riya Fontaine', '', N.artist, 96, true), K.card('art-kavya', 'Kavya Meridian', '', N.artist, 96, true), K.card('art-asha', 'Asha & The Offbeats', '', N.artist, 96, true)])}` : '';
  const body = `${K.topBar({ right: K.iconBtn('ellipsis', 'More options', { href: N.options }) })}
<div style="display:flex;gap:16px;align-items:center;padding:8px 20px 0">${face('art-mira', B ? 104 : 120, 'Mira Solanke')}<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:6px"><h1 style="${T.dxl};margin:0;color:${c.t1}">Mira Solanke</h1><span style="${T.label};font-weight:400;color:${c.t2};${NUM}">3 albums, 26 songs in your library</span></div></div>
<div style="display:flex;align-items:center;gap:10px;padding:${B ? 16 : 20}px 20px 0">${K.pill('Play', { icon: 'play', primary: true, f: 'currentColor', href: N.now, h: B ? 48 : 52 })}${B ? K.pill('Following', { icon: 'check', h: 48 }) : K.pill('Shuffle', { icon: 'shuffle', href: N.now })}<span style="flex:1"></span>${B ? K.iconBtn('shuffle', 'Shuffle', { color: c.t1, href: N.now }) : ''}</div>
${K.head('Popular', { mt: B ? 20 : 26, mb: 4 })}${['Salt in the Wiring', 'Low Tide Radio', 'Harbour Lights, Off', 'Slack Water'].slice(0, B ? 3 : 4).map((n, i) => K.trackRow(n, { current: i === 0, trail: B ? 'both' : 'more', sub: 'Low Tide Radio' })).join('')}
${K.head('Albums', { mt: 20 })}${K.shelf([K.card('lowtide', 'Low Tide Radio', '2025', N.album, 132), K.card('mix-rain', 'Slack Water EP', '2023', N.album, 132), K.card('marine', 'Harbour Sessions', '2021', N.album, 132)])}${about}`;
  artboard({ file: N.artist, title: `S-22 Artist ${tag(v)}`, body: K.phone(body, { dock: K.dock('home'), glow: true }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-31 Dock states ----------
function dockStates(v) {
  const K = kit(DARK, lt, v), { c } = K, A = v === 'A';
  const shell = (inner, w) => `<div style="width:${w}px;border-radius:${A ? 32 : 28}px;background:${c.s2};border:1px solid ${c.line};box-sizing:border-box">${inner}</div>`;
  const state = (label, inner, w = A ? 358 : 366) => `<div style="display:flex;flex-direction:column;gap:10px"><div style="${T.label};color:${c.t2}">${label}</div>${shell(inner, w)}</div>`;
  const rows = A
    ? [state('Playing: the sleeve turns and the ring fills', K.dockA('home', { wrap: false })), state('Paused: the sleeve stops and the button squares off', K.dockA('home', { wrap: false, playing: false })), state('Track changed: the title shows for a moment', K.dockA('search', { wrap: false, label: true, t: D.track('Night Bus to Nowhere'), pct: 2 })), state('Nothing queued: navigation only', K.dockA('library', { wrap: false, empty: true }), 226)]
    : [state('Playing', K.dockB('home', { wrap: false })), state('Paused', K.dockB('library', { wrap: false, playing: false })), state('Nothing queued: navigation only', K.dockB('studio', { wrap: false, empty: true }))];
  const h = A ? 520 : 500, w = A ? 430 : 438;
  const body = `<div style="width:${w}px;height:${h}px;box-sizing:border-box;padding:36px;background:${c.bg};color:${c.t1};font-family:${FONT};font-stretch:100%;display:flex;flex-direction:column;gap:28px">${rows.join('')}</div>`;
  artboard({ file: K.N.dock, title: `S-31 Dock states ${tag(v)}`, w, h, body, group: 'playback', variant: v });
}

// ---------- S-36 Sleep timer ----------
function sleepTimer(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const extra = B ? `<div style="display:flex;align-items:center;gap:12px;padding:14px 20px 0"><span style="flex:1;${T.bodyL};color:${c.t1}">Custom</span><div style="display:flex;align-items:center;gap:4px;border-radius:24px;background:${c.s3};padding:2px">${K.iconBtn('minus', 'Five minutes less', { color: c.t1, is: 18 })}<span style="${T.bodyL};color:${c.t1};${NUM};min-width:64px;text-align:center">25 min</span>${K.iconBtn('plus', 'Five minutes more', { color: c.t1, is: 18 })}</div></div><div style="margin:8px 4px 0">${K.switchRow('Fade out', true, 'Lowers the volume over the last 30 seconds')}</div>` : '';
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:4px 12px 14px 20px"><h2 style="${T.title};margin:0;color:${c.t1}">Stop playing in</h2>${K.iconBtn('x', 'Close', { href: N.now, color: c.t2, is: 20 })}</div>
<div style="display:grid;grid-template-columns:repeat(3, minmax(0, 1fr));gap:8px;padding:0 20px"><sc-for list="{{options}}" as="o" hint-placeholder-count="6"><button type="button" aria-pressed="{{o.on}}" onClick="{{o.pick}}" style="height:56px;border-radius:14px;${CENTER};${T.bodyL};font-weight:600;background:{{o.bg}};color:{{o.color}};${NUM}">{{o.label}}</button></sc-for></div>
<div style="padding:8px 20px 0"><button type="button" aria-pressed="{{endOn}}" onClick="{{pickEnd}}" style="width:100%;height:56px;border-radius:14px;${CENTER};gap:8px;${T.bodyL};font-weight:600;background:{{endBg}};color:{{endColor}}">When this track ends</button></div>${extra}
<div style="padding:16px 20px 0;display:flex;flex-direction:column;gap:10px"><div style="${T.body};color:${c.t2};text-align:center;${NUM}">{{summary}}</div><button type="button" onClick="{{off}}" style="height:48px;${CENTER};${T.label};color:${c.t1}">Turn timer off</button></div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { sel: '30 min' };
}
renderVals() {
const sel = this.state.sel;
const paint = (on) => ({ bg: on ? '${K.fill}' : '${c.s3}', color: on ? '${K.onFill}' : '${c.t1}' });
const options = ['15 min', '30 min', '45 min', '1 hour', '90 min', '2 hours'].map((label) => Object.assign({ label: label, on: sel === label, pick: () => this.setState({ sel: label }) }, paint(sel === label)));
const end = paint(sel === 'end');
const summary = sel === 'off' ? 'No timer set' : (sel === 'end' ? 'Music stops when this track ends' : 'Music stops in ' + sel);
return { options: options, endOn: sel === 'end', endBg: end.bg, endColor: end.color, pickEnd: () => this.setState({ sel: 'end' }), off: () => this.setState({ sel: 'off' }), summary: summary };
}
}`;
  // The sheet sits over a dimmed, static Now Playing backdrop.
  const backdrop = `<div style="padding:0 20px">${sleeve('lowtide', 310, '', 'margin-top:56px')}</div>`;
  artboard({ file: N.sleep, title: `S-36 Sleep timer ${tag(v)}`, body: K.phone(backdrop, { glow: true, scroll: false, over: K.sheet(body, { label: 'Sleep timer', pb: 30 }) }), script, group: 'playback', variant: v, interactive: true });
}

// ---------- S-60 Settings ----------
function settings(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const body = B
    ? `${K.topBar({ back: N.you, right: K.modeSwitch() })}<h1 style="${T.dm};margin:0;padding:0 20px 14px;color:${c.t1}">Settings</h1>
${K.group([K.navRow('Appearance', { icon: 'palette', href: N.appearance, value: 'Dark' }), K.navRow('Playback', { icon: 'gauge', href: N.playback, sub: 'Crossfade, gapless, speed' }), K.navRow('Equalizer', { icon: 'sliders-vertical', href: N.eq, value: 'Warm' }), K.navRow('Sleep timer', { icon: 'moon', href: N.sleep, value: 'Off' })])}
${K.caption('Library')}
${K.group([K.navRow('Music folders', { icon: 'folder', href: N.folders, value: '2' }), K.navRow('Downloads and storage', { icon: 'circle-arrow-down', href: N.downloads, value: '4.2 GB' }), K.navRow('Scan for new music', { icon: 'refresh-cw', plain: true, value: 'Today, 6:40 pm' })])}
${K.caption('More')}
${K.group([K.navRow('Car mode', { icon: 'car', href: N.car }), K.navRow('Account', { icon: 'user', href: N.signin, value: 'Not signed in' }), K.navRow('About Offbeat', { icon: 'info', value: '1.0.0' })])}`
    : `${K.topBar({ back: N.home, right: K.modeSwitch() })}<h1 style="${T.dl};margin:0;padding:0 20px 18px;color:${c.t1}">Settings</h1>
<div style="${T.label};color:${c.t2};padding:0 36px;margin:0 0 8px">Theme</div><div style="margin:0 20px">${K.segment(['System', 'Dark', 'Light'], 1)}</div>
${K.caption('Playback')}
${K.group([K.switchRow('Crossfade between songs', true), K.switchRow('Gapless playback', true), K.switchRow('Normalise volume', false, 'Keeps every song at a similar loudness')])}
${K.caption('Library')}
${K.group([K.navRow('Music folders', { value: '2 folders' }), K.navRow('Scan for new music', { plain: true, value: 'Today, 6:40 pm' })])}
${K.caption('About')}
${K.group([K.navRow('Version', { plain: true, value: '1.0.0' }), K.navRow('Open-source licences')])}`;
  artboard({ file: N.settings, title: `S-60 Settings ${tag(v)}`, body: K.phone(body), group: 'personal', variant: v, interactive: true });
}

// ---------- S-63 New playlist (Acoustic: a sheet) ----------
function newPlaylistSheet(v) {
  const K = kit(DARK, lt, v), { c, N } = K;
  const body = `<h2 style="${T.title};margin:0;padding:4px 20px 14px;color:${c.t1}">New playlist</h2>
${K.field('Playlist name', { icon: 'list-music', value: 'Sunday cooking', focus: true })}
<div style="display:flex;gap:10px;padding:16px 20px 0">${K.pill('Cancel', { href: N.library, bg: c.s3, st: 'flex:1' })}${K.pill('Create', { href: N.playlist, primary: true, st: 'flex:1' })}</div>`;
  const lib = `${libraryHead(K)}<div style="height:18px"></div>${PLAYLISTS.map(([id, t, n]) => K.row({ lead: sleeve(id, 48), title: t, sub: `Playlist, ${n}` })).join('')}`;
  artboard({ file: N.newpl, title: `S-63 New playlist ${tag(v)}`, body: K.phone(lib, { dock: K.dock('library'), scroll: false, over: K.sheet(body, { label: 'New playlist', pb: 40 }) }), group: 'personal', variant: v, interactive: true });
}

// ---------- S-70 Lock screen player ----------
function lockScreen(v) {
  const K = kit(DARK, lt, v), { c } = K, B = v === 'B';
  const card = `<div style="margin:0 12px;padding:16px;border-radius:28px;background:${c.dock};border:1px solid ${c.line};display:flex;flex-direction:column;gap:14px"><div style="display:flex;align-items:center;gap:12px">${sleeve('lowtide', 56)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};font-weight:600;color:${c.t1};${ELL}">Salt in the Wiring</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">Mira Solanke</span></span>${K.iconBtn('speaker', 'Choose output', { color: c.t2, is: 22 })}</div>${K.seek(38)}<div style="display:flex;align-items:center;justify-content:space-between">${K.iconBtn('heart', 'Like', { color: c.t1 })}${K.iconBtn('skip-back', 'Previous track', { color: c.t1, f: 'currentColor', size: 52 })}${K.iconBtn('pause', 'Pause', { size: 60, bg: K.fill, color: K.onFill, is: 26, f: 'currentColor' })}${K.iconBtn('skip-forward', 'Next track', { color: c.t1, f: 'currentColor', size: 52 })}${K.iconBtn(B ? 'moon' : 'ellipsis', B ? 'Sleep timer' : 'More', { color: c.t1 })}</div></div>`;
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column;align-items:stretch"><div style="flex:1;${CENTER}">${sleeve('lowtide', 300, 'Album cover: Low Tide Radio', 'box-shadow:0 24px 60px rgba(0,0,0,.5)')}</div>${card}</div>`;
  artboard({ file: K.N.lock, title: `S-70 Lock screen player ${tag(v)}`, body: K.phone(body, { glow: true, scroll: false }), group: 'states', variant: v });
}

// ---------- S-71 Home-screen widget ----------
function widget(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const small = `<a href="${N.now}" aria-label="Offbeat widget. Salt in the Wiring by Mira Solanke" style="width:170px;height:170px;border-radius:28px;background:${c.s2};padding:14px;box-sizing:border-box;display:flex;flex-direction:column;justify-content:space-between"><span style="display:flex;justify-content:space-between;align-items:flex-start">${sleeve('lowtide', 64)}<span style="width:44px;height:44px;border-radius:50%;background:${K.fill};color:${K.onFill};${CENTER}">${ic('pause', { s: 20, f: 'currentColor' })}</span></span><span style="display:flex;flex-direction:column;gap:1px"><span style="${T.label};color:${c.t1};${ELL}">Salt in the Wiring</span><span style="${T.micro};color:${c.t2};${ELL}">Mira Solanke</span></span></a>`;
  const ctl = (icon, label, o = {}) => K.iconBtn(icon, label, { color: c.t1, f: 'currentColor', is: 20, ...o });
  const wide = `<div style="width:358px;height:170px;border-radius:28px;background:${c.s2};padding:14px;box-sizing:border-box;display:flex;gap:14px">${sleeve('lowtide', 142)}<div style="flex:1;min-width:0;display:flex;flex-direction:column;justify-content:space-between"><span style="display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};font-weight:600;color:${c.t1};${ELL}">Salt in the Wiring</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">Mira Solanke</span></span><div style="height:4px;border-radius:2px;background:${c.s3};overflow:hidden"><div style="width:38%;height:4px;background:${K.acc}"></div></div><div style="display:flex;align-items:center;justify-content:space-between">${ctl('heart', 'Like', { f: 'none' })}${ctl('skip-back', 'Previous track')}${ctl('pause', 'Pause', { bg: K.fill, color: K.onFill })}${ctl('skip-forward', 'Next track')}</div></div></div>`;
  const qrow = (t) => { const x = D.track(t); return `<div style="display:flex;align-items:center;gap:10px;min-height:44px">${sleeve(x.album, 36)}<span style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="${T.label};color:${c.t1};${ELL}">${x.title}</span><span style="${T.micro};color:${c.t2};${ELL}">${x.artist}</span></span></div>`; };
  const large = `<div style="width:358px;border-radius:28px;background:${c.s2};padding:14px;box-sizing:border-box;display:flex;flex-direction:column;gap:12px"><div style="display:flex;gap:12px;align-items:center">${sleeve('lowtide', 64)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};font-weight:600;color:${c.t1};${ELL}">Salt in the Wiring</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">Mira Solanke</span></span>${ctl('pause', 'Pause', { bg: K.fill, color: K.onFill })}${ctl('skip-forward', 'Next track')}</div><div style="height:1px;background:${c.line}"></div><div style="${T.micro};color:${c.t2}">Up next</div>${qrow('Night Bus to Nowhere')}${qrow('Paper Lanterns')}${qrow('Kitchen Dancing')}</div>`;
  const cap = (t) => `<div style="${T.label};color:${c.t2}">${t}</div>`;
  const w = B ? 430 : 242, h = B ? 820 : 290;
  const body = `<div style="width:${w}px;height:${h}px;box-sizing:border-box;padding:36px;background:${c.bg};color:${c.t1};font-family:${FONT};font-stretch:100%;display:flex;flex-direction:column;gap:12px">${cap('Small')}${small}${B ? `<div style="height:8px"></div>${cap('Wide')}${wide}<div style="height:8px"></div>${cap('Large, with the queue')}${large}` : ''}</div>`;
  artboard({ file: N.widget, title: `S-71 Home-screen widget ${tag(v)}`, w, h, body, group: 'states', variant: v });
}

// ---------- S-73 No results ----------
function noResults(v) {
  const K = kit(DARK, lt, v), { c, N } = K;
  const tip = (t) => `<li style="display:flex;gap:12px;align-items:center;min-height:32px"><span style="width:6px;height:6px;border-radius:50%;background:${c.t3};flex:none;margin:0 7px"></span><span style="${T.body};color:${c.t2}">${t}</span></li>`;
  const body = `<div style="display:flex;align-items:center;padding:4px 20px 0 8px">${K.iconBtn('chevron-left', 'Back to search', { href: N.search })}<div style="flex:1;min-width:0">${searchField(K, { value: 'lwo tdie raido', m: 0 })}</div></div>
<div style="padding:44px 20px 0;display:flex;flex-direction:column;gap:12px"><h1 style="${T.dm};margin:0;color:${c.t1};text-wrap:balance">No matches for &ldquo;lwo tdie raido&rdquo;</h1><div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap"><span style="${T.bodyL};font-weight:400;color:${c.t2}">Did you mean</span>${K.chip('low tide radio', { href: N.results, on: true })}</div><ul style="list-style:none;margin:16px 0 0;padding:0;display:flex;flex-direction:column;gap:2px">${tip('Check the spelling')}${tip('Try a line from the song')}${tip('Search by artist or album')}</ul></div>`;
  artboard({ file: N.noresults, title: `S-73 No results ${tag(v)}`, body: K.phone(body, { dock: K.dock('search') }), group: 'states', variant: v, interactive: true });
}

// ---------- S-74 Offline ----------
function offline(v) {
  const K = kit(DARK, lt, v), { c, N } = K, B = v === 'B';
  const dim = (m) => `<div aria-disabled="true" style="opacity:.38">${m}</div>`;
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:8px 12px 14px 20px"><h1 style="${B ? T.dm : T.dl};margin:0;color:${c.t1}">Good evening</h1>${K.iconBtn('settings', 'Settings', { href: N.settings, color: c.t2 })}</div>
<div role="status" style="display:flex;align-items:center;gap:14px;margin:0 20px;padding:14px 12px 14px 16px;border-radius:14px;background:${c.s1}"><span style="color:${c.t2};flex:none">${ic('wifi-off', { s: 24 })}</span><span style="flex:1;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1}">You're offline</span><span style="${T.label};font-weight:400;color:${c.t2}">Downloaded music still plays.</span></span>${K.pill('Downloads', { href: B ? N.downloads : N.library, h: 44, bg: c.s3 })}</div>
${K.head('Ready to play', { mt: 24, mb: 4 })}${K.trackRow('Salt in the Wiring', { current: true })}${K.trackRow('Tin Roof Rain')}${K.trackRow('Small Hours')}
${K.head('Needs a connection', { mt: 20, mb: 4 })}${dim(K.trackRow('Marine Drive, 2 a.m.', { trail: 'none' }) + K.trackRow('Velvet Static', { trail: 'none' }))}`;
  artboard({ file: N.offline, title: `S-74 Offline ${tag(v)}`, body: K.phone(body, { dock: K.dock('home') }), group: 'states', variant: v, interactive: true });
}

module.exports = { launch, welcome, access, search, results, library, emptyLibrary, album, albumBody, trackOptions, addToPlaylist, playlist, artist, dockStates, sleepTimer, settings, newPlaylistSheet, lockScreen, widget, noResults, offline, libraryHead, PLAYLISTS, brass, tag, INNER, chooseMode };
