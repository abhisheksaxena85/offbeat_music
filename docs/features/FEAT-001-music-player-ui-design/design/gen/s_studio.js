// Screens that only exist in Variant B "Studio".
const { DARK, FONT, T, NUM, ELL, CENTER, hexA, esc, ic, sleeve, face, kit, artboard, D, URLS } = require('./kit');
const { vName, lt } = require('./s_core');
const { albumBody, libraryHead, PLAYLISTS, brass, INNER } = require('./s_shared');
const { dataTone } = require('./datatone');
const v = 'B', tg = '(Studio)';
const mk = (al = lt) => { const K = kit(DARK, al, v); K.data = dataTone(al.accent); return K; };
const input = (K, label, value, o = {}) => `<label style="display:flex;flex-direction:column;gap:6px;flex:${o.flex || 'none'};min-width:0"><span style="${T.label};color:${K.c.t2}">${label}</span><input type="text" value="${esc(value)}" style="height:52px;padding:0 16px;border-radius:16px;background:${K.c.s1};border:1px solid ${K.c.line};box-sizing:border-box;${T.bodyL};font-family:inherit;color:${K.c.t1};outline:none;width:100%"></label>`;
const title = (K, t, sub) => `<div style="padding:0 20px ${sub ? 12 : 14}px;display:flex;flex-direction:column;gap:6px"><h1 style="${T.dm};margin:0;color:${K.c.t1}">${t}</h1>${sub ? `<p style="${T.body};color:${K.c.t2};margin:0;text-wrap:pretty">${sub}</p>` : ''}</div>`;
const backdrop = (K) => `<div style="padding:0 20px">${sleeve('lowtide', 280, '', 'margin-top:48px')}</div>`;

// ---------- S-04 Pick your taste ----------
function taste() {
  const K = mk(brass), { c, N } = K;
  const picked = ['art-mira', 'art-juno', 'art-riya'];
  const person = (a) => { const on = picked.includes(a.id); return `<button type="button" aria-pressed="${on}" style="display:flex;flex-direction:column;align-items:center;gap:8px;min-width:0"><span style="position:relative;display:block;padding:3px;border-radius:50%;border:3px solid ${on ? K.acc : 'transparent'}">${face(a.id, 88)}${on ? `<span style="position:absolute;right:-2px;bottom:-2px;width:26px;height:26px;border-radius:50%;background:${K.fill};color:${K.onFill};${CENTER};border:3px solid ${c.bg};box-sizing:content-box">${ic('check', { s: 16, w: 3 })}</span>` : ''}</span><span style="${T.label};color:${c.t1};text-align:center;max-width:100px">${a.name}</span></button>`; };
  const genres = [['Indie', 1], ['Jazz', 0], ['Electronic', 1], ['Film songs', 0], ['Soul', 0], ['Hip-hop', 0], ['Classical', 0], ['Folk', 0]];
  const body = `<div style="min-height:${INNER}px;display:flex;flex-direction:column">${K.topBar({ back: N.access, right: `<a href="${N.home}" style="height:44px;padding:0 12px;display:flex;align-items:center;${T.label};color:${c.t2}">Skip</a>` })}
${title(K, 'What do you like?', 'Pick three or more. It tunes your first mixes.')}
<div style="display:grid;grid-template-columns:repeat(3, minmax(0, 1fr));gap:16px 8px;padding:8px 20px 0">${D.ARTISTS.map(person).join('')}</div>
${K.head('Genres', { mt: 24 })}<div style="display:flex;flex-wrap:wrap;gap:0 8px;padding:0 20px">${genres.map(([g, on]) => K.chip(g, { on: !!on })).join('')}</div>
<div style="flex:1;min-height:16px"></div><div style="padding:0 20px 8px">${K.pill('Continue with 3 artists', { href: N.home, primary: true, st: 'width:100%' })}</div></div>`;
  artboard({ file: N.taste, title: `S-04 Pick your taste ${tg}`, body: K.phone(body), group: 'first', variant: v, interactive: true });
}

// ---------- S-05 Sign in ----------
function signin() {
  const K = mk(brass), { c, N } = K;
  const body = `<div style="min-height:${INNER}px;display:flex;flex-direction:column">${K.topBar({ back: N.welcome })}
<div style="padding:20px 20px 0;display:flex;flex-direction:column;gap:14px"><h1 style="${T.dl};margin:0;color:${c.t1}">Sign in to sync</h1><p style="${T.bodyL};font-weight:400;color:${c.t2};margin:0;text-wrap:pretty">Keep your playlists, likes and history on every device. Offbeat works without an account too.</p></div>
<div style="padding:28px 20px 0;display:flex;flex-direction:column;gap:14px">${input(K, 'Email', 'you@example.com')}${K.pill('Continue', { href: N.taste, primary: true })}
<div style="display:flex;align-items:center;gap:12px;${T.label};font-weight:400;color:${c.t3}"><span style="flex:1;height:1px;background:${c.line}"></span>or<span style="flex:1;height:1px;background:${c.line}"></span></div>
${K.pill('Use a passkey', { icon: 'key-round', href: N.taste })}</div>
<div style="flex:1"></div><a href="${N.home}" style="height:48px;${CENTER};${T.label};color:${c.t2};margin-bottom:8px">Keep using Offbeat without an account</a></div>`;
  artboard({ file: N.signin, title: `S-05 Sign in ${tg}`, body: K.phone(body), group: 'first', variant: v, interactive: true });
}

// ---------- S-14 Studio (sound tools hub) ----------
// Seven bands, so every slider keeps a 44 px wide touch target on a 390 px screen.
const BANDS = ['60', '150', '400', '1k', '2.4k', '6k', '15k'];
const PRESETS = { Flat: [0, 0, 0, 0, 0, 0, 0], Warm: [4, 4, 2, 0, -1, 0, 2], 'Bass boost': [8, 6, 3, 0, 0, 0, 0], Vocal: [-2, -1, 1, 4, 4, 2, -1], Bright: [-1, -1, 0, 1, 3, 6, 7] };
function studio() {
  const K = mk(), { c, N } = K;
  const mini = PRESETS.Warm.map((db) => { const y = ((12 - db) / 24) * 56; return `<span style="flex:1;height:56px;position:relative;display:block"><span style="position:absolute;left:50%;top:0;bottom:0;width:2px;margin-left:-1px;background:${c.s3};border-radius:1px"></span><span style="position:absolute;left:50%;top:${Math.min(28, y)}px;height:${Math.abs(28 - y)}px;width:4px;margin-left:-2px;background:${K.acc};border-radius:2px"></span><span style="position:absolute;left:50%;top:${y - 5}px;width:10px;height:10px;margin-left:-5px;border-radius:50%;background:${c.t1}"></span></span>`; }).join('');
  const tile = (icon, label, value, href) => `<a href="${href}" style="display:flex;flex-direction:column;justify-content:space-between;gap:10px;padding:14px;min-height:92px;box-sizing:border-box;border-radius:14px;background:${c.s1}"><span style="color:${c.t2}">${ic(icon, { s: 22 })}</span><span style="display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1}">${label}</span><span style="${T.label};font-weight:400;color:${c.t2}">${value}</span></span></a>`;
  const body = `<h1 style="${T.dm};margin:0;padding:4px 20px 12px;color:${c.t1}">Studio</h1>
<a href="${N.eq}" style="display:flex;flex-direction:column;gap:12px;margin:0 20px;padding:16px;border-radius:14px;background:${c.s1}"><span style="display:flex;align-items:center;justify-content:space-between"><span style="display:flex;flex-direction:column;gap:1px"><span style="${T.title};color:${c.t1}">Equalizer</span><span style="${T.label};font-weight:400;color:${c.t2}">Warm, for Studio Buds</span></span><span style="color:${c.t3}">${ic('chevron-right', { s: 20 })}</span></span><span aria-hidden="true" style="display:flex;gap:2px">${mini}</span></a>
<div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:8px;padding:8px 20px 0">${tile('blend', 'Crossfade', '6 seconds', N.playback)}${tile('moon', 'Sleep timer', 'Off', N.sleep)}${tile('speaker', 'Output', 'Studio Buds', N.output)}${tile('gauge', 'Speed', 'Normal', N.playback)}${tile('car', 'Car mode', 'Big buttons for the road', N.car)}${tile('audio-lines', 'Visualizer', 'Full-screen ambience', N.viz)}</div>`;
  artboard({ file: N.studio, title: `S-14 Studio ${tg}`, body: K.phone(body, { dock: K.dock('studio') }), group: 'main', variant: v, interactive: true });
}

// ---------- Charts (dataviz rules: thin marks, rounded data end, text in text tokens, selective labels) ----------
const WEEK = [['Mon', 38], ['Tue', 64], ['Wed', 22], ['Thu', 71], ['Fri', 49], ['Sat', 96], ['Sun', 32]];
const fmtMin = (m) => (m >= 60 ? `${Math.floor(m / 60)} hr ${m % 60} min` : `${m} min`);
const hbar = (K, label, pct, value, lead = '') => `<div style="display:flex;align-items:center;gap:12px;min-height:44px">${lead}<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:6px"><div style="display:flex;justify-content:space-between;gap:8px"><span style="${T.body};color:${K.c.t1};${ELL}">${label}</span><span style="${T.body};color:${K.c.t2};${NUM};flex:none">${value}</span></div><div style="height:6px;width:${pct}%;background:${K.data};border-radius:0 3px 3px 0"></div></div></div>`;

// ---------- S-15 You ----------
function you() {
  const K = mk(), { c, N } = K;
  const bars = WEEK.map(([d, m]) => `<span style="flex:1;display:flex;flex-direction:column;align-items:center;gap:6px"><span style="height:56px;display:flex;align-items:flex-end"><span style="width:14px;height:${Math.round((m / 96) * 56)}px;background:${K.data};border-radius:3px 3px 0 0;display:block"></span></span><span style="${T.micro};color:${c.t2}">${d[0]}</span></span>`).join('');
  const body = `<div style="display:flex;align-items:center;gap:14px;padding:4px 20px 14px"><span aria-hidden="true" style="width:56px;height:56px;border-radius:50%;background:${c.s2};${CENTER};color:${c.t2};flex:none">${ic('user', { s: 26 })}</span><div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><h1 style="${T.dm};margin:0;color:${c.t1}">You</h1><span style="${T.label};font-weight:400;color:${c.t2}">Listening on this phone</span></div>${K.pill('Sign in', { href: N.signin, h: 44 })}</div>
<a href="${N.stats}" style="display:flex;flex-direction:column;gap:14px;margin:0 20px;padding:16px;border-radius:14px;background:${c.s1}"><span style="display:flex;align-items:flex-start;justify-content:space-between"><span style="display:flex;flex-direction:column;gap:2px"><span style="${T.label};color:${c.t2}">This week</span><span style="${T.dl};color:${c.t1};${NUM}">6 hr 12 min</span></span><span style="color:${c.t3}">${ic('chevron-right', { s: 20 })}</span></span><span role="img" aria-label="Listening per day this week. Saturday was the longest at 1 hour 36 minutes." style="display:flex;gap:4px;border-bottom:0">${bars}</span></a>
${K.caption('More')}
${K.group([K.navRow('Listening stats', { icon: 'chart-no-axes-column', href: N.stats }), K.navRow('History', { icon: 'clock', href: N.history }), K.navRow('Appearance', { icon: 'palette', href: N.appearance, value: 'Dark' }), K.navRow('Settings', { icon: 'settings', href: N.settings })])}`;
  artboard({ file: N.you, title: `S-15 You ${tg}`, body: K.phone(body, { dock: K.dock('you') }), group: 'main', variant: v, interactive: true });
}

// ---------- S-62 Listening stats ----------
function stats() {
  const K = mk(), { c, N } = K;
  const H = 120, MAX = 120; // 2 hours on the axis
  const grid = [120, 60, 0].map((m) => `<div style="position:absolute;left:0;right:0;top:${H - (m / MAX) * H}px;display:flex;align-items:center;gap:8px;transform:translateY(-50%)"><span style="${T.micro};color:${c.t3};width:22px;text-align:right;${NUM}">${m ? m / 60 + ' h' : '0'}</span><span style="flex:1;height:1px;background:${m ? c.line : c.s3}"></span></div>`).join('');
  const cols = `<sc-for list="{{days}}" as="d" hint-placeholder-count="7"><button type="button" aria-label="{{d.aria}}" aria-pressed="{{d.on}}" onClick="{{d.pick}}" style="flex:1;height:${H + 48}px;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;gap:0;position:relative;min-width:0"><span style="${T.micro};color:${c.t1};${NUM};white-space:nowrap;opacity:{{d.labelOpacity}};margin-bottom:4px;width:0;display:flex;justify-content:center">{{d.value}}</span><span style="width:20px;height:{{d.h}};background:${K.data};border-radius:4px 4px 0 0;display:block"></span><span style="height:28px;display:flex;align-items:center;${T.micro};color:{{d.dayColor}};font-weight:{{d.dayWeight}}">{{d.day}}</span></button></sc-for>`;
  const top = [['art-mira', 'Mira Solanke', 100, '2 hr 5 min'], ['art-juno', 'Juno Varela', 62, '1 hr 18 min'], ['art-riya', 'Riya Fontaine', 41, '51 min']];
  const when = [['Morning', 24, '12%'], ['Afternoon', 46, '23%'], ['Evening', 100, '51%'], ['Night', 28, '14%']];
  const body = `${K.topBar({ back: N.you })}${title(K, 'Listening stats')}
<div style="margin:0 20px">${K.segment(['Week', 'Month', 'Year'], 0)}</div>
<div style="padding:20px 20px 0;display:flex;flex-direction:column;gap:2px"><span style="${T.label};color:${c.t2}">{{heroLabel}}</span><span style="${T.dxl};color:${c.t1};${NUM}">{{heroValue}}</span><span style="${T.body};color:${c.t2}">48 min more than last week</span></div>
<div style="margin:10px 20px 0;position:relative;height:${H + 48}px"><div aria-hidden="true" style="position:absolute;left:0;right:0;top:20px;height:${H}px">${grid}</div><div style="position:absolute;left:28px;right:0;top:0;bottom:0;display:flex">${cols}</div></div>
${K.head('Top artists', { mt: 14, mb: 8 })}<div style="padding:0 20px;display:flex;flex-direction:column;gap:6px">${top.map(([id, n, p, val]) => hbar(K, n, p, val, face(id, 36))).join('')}</div>
${K.head('When you listen', { mt: 22, mb: 8 })}<div style="padding:0 20px;display:flex;flex-direction:column;gap:2px">${when.map(([n, p, val]) => hbar(K, n, p, val)).join('')}</div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { sel: -1 };
}
renderVals() {
const week = ${JSON.stringify(WEEK)};
const sel = this.state.sel;
const fmt = (m) => (m >= 60 ? Math.floor(m / 60) + ' hr ' + (m % 60) + ' min' : m + ' min');
const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const max = 5; // Saturday, the longest day: labelled when nothing is selected
const days = week.map((d, i) => { const on = sel === i; const show = on || (sel < 0 && i === max); return { day: d[0], value: fmt(d[1]), h: Math.round((d[1] / ${MAX}) * ${H}) + 'px', on: on, labelOpacity: show ? '1' : '0', dayColor: on ? '${c.t1}' : '${c.t2}', dayWeight: on ? '700' : '500', aria: names[i] + ', ' + fmt(d[1]), pick: () => this.setState({ sel: on ? -1 : i }) }; });
return { days: days, heroLabel: sel < 0 ? 'This week' : names[sel], heroValue: sel < 0 ? '6 hr 12 min' : fmt(week[sel][1]) };
}
}`;
  artboard({ file: N.stats, title: `S-62 Listening stats ${tg}`, body: K.phone(body, { dock: K.dock('you') }), script, group: 'personal', variant: v, interactive: true });
}

// ---------- S-23 Genre / mood ----------
function genre() {
  const K = mk(), { c, N } = K;
  const body = `${K.topBar({ back: N.search })}${title(K, 'Unwind', 'Slow songs for the end of the day.')}
${K.chips([K.chip('Playlists', { on: true }), K.chip('New'), K.chip('Popular'), K.chip('Artists')])}
${K.head('Playlists', { mt: 18 })}${K.shelf([K.card('mix-rain', 'Rain on the window', '30 songs', N.playlist, 132), K.card('mix-monday', 'Monday, gently', '24 songs', N.playlist, 132), K.card('mix-late', 'Late shift', '40 songs', N.playlist, 132)])}
${K.head('New albums', { mt: 20 })}${K.shelf([K.card('tinroof', 'Tin Roof Rain', 'Little Ember Choir', N.album, 132), K.card('smallhours', 'Small Hours', 'Okonkwo Bell', N.album, 132), K.card('sunlight', 'Borrowed Sunlight', 'Halden Reyes', N.album, 132)])}
${K.head('Popular songs', { mt: 20, mb: 4 })}${K.trackRow('Tin Roof Rain', { trail: 'both' })}${K.trackRow('Small Hours', { trail: 'both' })}${K.trackRow('Borrowed Sunlight', { trail: 'both' })}`;
  artboard({ file: N.genre, title: `S-23 Genre and mood ${tg}`, body: K.phone(body, { dock: K.dock('search'), glow: true, glowColor: D.album('tinroof').glow }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-24 Folders ----------
function folders() {
  const K = mk(), { c, N } = K;
  const crumb = ['Phone', 'Music', 'Albums'].map((x, i, a) => `<span style="${T.label};color:${i === a.length - 1 ? c.t1 : c.t2}">${x}</span>`).join(`<span style="color:${c.t3}">${ic('chevron-right', { s: 14 })}</span>`);
  const lead = (icon) => `<span style="width:40px;height:40px;border-radius:6px;background:${c.s1};${CENTER};color:${c.t2};flex:none">${ic(icon, { s: 20 })}</span>`;
  const chev = `<span style="width:44px;height:44px;${CENTER};color:${c.t3};flex:none">${ic('chevron-right', { s: 20 })}</span>`;
  const dirs = [['Low Tide Radio', 'Mira Solanke, 8 songs'], ['Night Bus to Nowhere', 'Juno Varela, 11 songs'], ['Second Summer', 'Brass Monsoon, 9 songs'], ['Paper Lanterns', 'The Slow Tuesdays, 10 songs'], ['Demos', '3 songs']];
  const body = `${K.topBar({ back: N.library, right: K.iconBtn('refresh-cw', 'Scan this folder again', { color: c.t2, is: 20 }) })}
<div style="display:flex;align-items:center;gap:6px;padding:0 20px 8px">${crumb}</div>
<div style="display:flex;align-items:center;justify-content:space-between;gap:12px;padding:0 20px 10px"><div style="display:flex;flex-direction:column;gap:2px;min-width:0"><h1 style="${T.dm};margin:0;color:${c.t1}">Albums</h1><span style="${T.label};font-weight:400;color:${c.t2};${NUM}">5 folders, 2 songs</span></div>${K.pill('Play folder', { icon: 'play', primary: true, f: 'currentColor', href: N.now, h: 48 })}</div>
${dirs.map(([n, s]) => K.row({ lead: lead('folder'), title: n, sub: s, href: N.folders, trail: chev })).join('')}
${K.row({ lead: lead('file-music'), title: 'chai-at-midnight-demo.flac', sub: 'FLAC, 28.4 MB', href: N.now, trail: K.iconBtn('ellipsis', 'More options for chai-at-midnight-demo.flac', { href: N.options, color: c.t2, is: 20 }) })}
${K.row({ lead: lead('file-music'), title: 'voice-memo-idea.m4a', sub: 'AAC, 1.1 MB', href: N.now, trail: K.iconBtn('ellipsis', 'More options for voice-memo-idea.m4a', { href: N.options, color: c.t2, is: 20 }) })}`;
  artboard({ file: N.folders, title: `S-24 Folders ${tg}`, body: K.phone(body, { dock: K.dock('library') }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-25 Downloads ----------
function downloads() {
  const K = mk(), { c, N } = K;
  const ring = (pct) => `<span role="img" aria-label="${pct} percent downloaded" style="width:28px;height:28px;border-radius:50%;background:conic-gradient(${K.acc} ${pct}%, ${c.s3} 0);${CENTER};flex:none;margin:0 8px"><span style="width:20px;height:20px;border-radius:50%;background:${c.bg}"></span></span>`;
  const size = (t) => `<span style="${T.label};font-weight:400;color:${c.t3};${NUM};flex:none;padding:0 4px">${t}</span>`;
  const more = (t) => K.iconBtn('ellipsis', `More options for ${t}`, { href: N.options, color: c.t2, is: 20 });
  const body = `${K.topBar({ back: N.library })}${title(K, 'Downloads')}
<div style="margin:0 20px;padding:16px;border-radius:14px;background:${c.s1};display:flex;flex-direction:column;gap:10px"><div style="display:flex;align-items:baseline;justify-content:space-between"><span style="${T.dm};color:${c.t1};${NUM}">4.2 GB</span><span style="${T.label};font-weight:400;color:${c.t2};${NUM}">58.6 GB free on this phone</span></div><div role="img" aria-label="Offbeat uses 4.2 of 64 gigabytes" style="height:8px;border-radius:4px;background:${c.s3};overflow:hidden"><div style="width:7%;height:8px;background:${K.data}"></div></div><span style="${T.label};font-weight:400;color:${c.t2}">Music saved for offline listening</span></div>
${K.head('Downloading now', { mt: 22, mb: 4 })}
${K.row({ lead: sleeve('nightbus', 40), title: 'Night Bus to Nowhere', sub: '7 of 11 songs', trail: ring(64) + K.iconBtn('pause', 'Pause download', { color: c.t1, is: 18, f: 'currentColor' }) })}
${K.row({ lead: sleeve('velvet', 40), title: 'Velvet Static', sub: 'Waiting', trail: ring(0) + K.iconBtn('x', 'Cancel download', { color: c.t2, is: 18 }) })}
${K.head('On this phone', { mt: 16, mb: 4 })}
${[['lowtide', 'Low Tide Radio', 'Album, lossless', '312 MB'], ['mix-monday', 'Monday, gently', 'Playlist, 24 songs', '188 MB'], ['liked', 'Liked songs', 'Playlist, 212 songs', '1.6 GB']].map(([id, t, s, sz]) => K.row({ lead: sleeve(id, 40), title: t, sub: s, href: N.playlist, trail: size(sz) + more(t) })).join('')}
<div style="height:10px"></div>${K.group([K.navRow('Download quality', { value: 'Lossless', href: N.playback }), K.switchRow('Use mobile data', false)])}`;
  artboard({ file: N.downloads, title: `S-25 Downloads ${tg}`, body: K.phone(body, { dock: K.dock('library') }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-26 History ----------
function history() {
  const K = mk(), { c, N } = K;
  const at = (t) => `<span style="${T.label};font-weight:400;color:${c.t3};${NUM};flex:none;padding:0 12px 0 4px">${t}</span>`;
  const day = (label) => `<h2 style="${T.label};color:${c.t2};margin:0;padding:14px 20px 6px">${label}</h2>`;
  const body = `${K.topBar({ back: N.home, right: `<button type="button" style="height:44px;padding:0 12px;${T.label};color:${c.t2}">Clear</button>` })}${title(K, 'History')}
${day('Today')}${K.trackRow('Salt in the Wiring', { current: true, trail: at('9:42 pm') })}${K.trackRow('Tin Roof Rain', { trail: at('9:38 pm') })}${K.trackRow('Small Hours', { trail: at('8:15 pm') })}${K.trackRow('Chai at Midnight', { trail: at('8:11 pm') })}
${day('Yesterday')}${K.trackRow('Night Bus to Nowhere', { trail: at('11:05 pm') })}${K.trackRow('Paper Lanterns', { trail: at('7:20 pm') })}${K.trackRow('Half Past Blue', { trail: at('7:14 pm') })}${K.trackRow('Loose Change', { trail: at('8:02 am') })}`;
  artboard({ file: N.history, title: `S-26 History ${tg}`, body: K.phone(body, { dock: K.dock('home') }), group: 'collections', variant: v, interactive: true });
}

// ---------- S-37 Output device ----------
function output() {
  const K = mk(), { c, N } = K;
  const dev = (icon, name, sub, on) => `<button type="button" aria-pressed="${on}" style="display:flex;align-items:center;gap:14px;width:100%;min-height:60px;padding:0 20px;box-sizing:border-box"><span style="width:44px;height:44px;border-radius:50%;background:${on ? K.soft : c.s3};color:${on ? K.acc : c.t2};${CENTER};flex:none">${ic(icon, { s: 22 })}</span><span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${on ? K.acc : c.t1}">${name}</span><span style="${T.label};font-weight:400;color:${c.t2}">${sub}</span></span>${on ? `<span style="color:${K.acc};flex:none">${ic('check', { s: 22 })}</span>` : ''}</button>`;
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:4px 12px 8px 20px"><h2 style="${T.title};margin:0;color:${c.t1}">Play on</h2>${K.iconBtn('x', 'Close', { href: N.now, color: c.t2, is: 20 })}</div>
${dev('smartphone', 'This phone', 'Speaker', false)}${dev('headphones', 'Studio Buds', 'Connected, battery 82%', true)}${dev('speaker', 'Living room', 'Wi-Fi speaker', false)}${dev('tv', 'Kitchen display', 'Cast', false)}
<div style="display:flex;align-items:center;gap:12px;padding:14px 20px 0"><span style="color:${c.t2};flex:none">${ic('volume-1', { s: 22 })}</span><div role="slider" aria-label="Volume" aria-valuemin="0" aria-valuemax="100" aria-valuenow="62" tabindex="0" style="flex:1;height:44px;display:flex;align-items:center;position:relative"><div style="width:100%;height:6px;border-radius:3px;background:${c.s3};overflow:hidden"><div style="width:62%;height:6px;background:${K.acc}"></div></div><div style="position:absolute;left:62%;width:16px;height:16px;margin-left:-8px;border-radius:50%;background:${c.t1}"></div></div><span style="color:${c.t2};flex:none">${ic('volume-2', { s: 22 })}</span></div>`;
  artboard({ file: N.output, title: `S-37 Output device ${tg}`, body: K.phone(backdrop(K), { glow: true, scroll: false, over: K.sheet(body, { label: 'Output device', pb: 30 }) }), group: 'playback', variant: v, interactive: true });
}

// ---------- S-38 Lyric share card ----------
function share() {
  const K = mk(), { c, N } = K;
  const styles = [{ bg: lt.a, fg: lt.b, n: 'Sleeve' }, { bg: lt.b, fg: lt.a, n: 'Reversed' }, { bg: '#131110', fg: '#F4EEE6', n: 'Night' }, { bg: '#EDEAE4', fg: '#171411', n: 'Paper' }];
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 12px 0 8px">${K.iconBtn('x', 'Close', { href: N.lyrics })}<div style="${T.label};color:${c.t1}">Share lines</div>${K.pill('Share', { primary: true, h: 44, icon: 'share-2' })}</div>
<div style="margin:16px 40px 0;border-radius:20px;background:{{bg}};color:{{fg}};padding:28px 24px 20px;display:flex;flex-direction:column;gap:28px;min-height:400px;box-sizing:border-box;transition:background-color .3s, color .3s"><div style="${T.dl};display:flex;flex-direction:column;gap:6px;flex:1"><span>Salt in the wiring, rust in the tune</span><span>We keep on dialling for the moon</span><span>Low tide radio, play it slow</span></div><div style="display:flex;align-items:center;gap:10px">${sleeve('lowtide', 40)}<span style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="${T.label}">Salt in the Wiring</span><span style="${T.micro};opacity:.8">Mira Solanke</span></span><span style="${T.title}">Offbeat</span></div></div>
<div role="radiogroup" aria-label="Card style" style="display:flex;justify-content:center;gap:10px;padding-top:22px"><sc-for list="{{styles}}" as="s" hint-placeholder-count="4"><button type="button" role="radio" aria-checked="{{s.on}}" aria-label="{{s.name}}" onClick="{{s.pick}}" style="width:48px;height:48px;border-radius:50%;border:2px solid {{s.ring}};${CENTER};box-sizing:border-box"><span style="width:34px;height:34px;border-radius:50%;background:linear-gradient(135deg, {{s.bg}} 50%, {{s.fg}} 50%);border:1px solid ${c.line};box-sizing:border-box;display:block"></span></button></sc-for></div>
<div style="display:flex;justify-content:center;gap:8px;padding-top:10px">${K.chip('Portrait', { on: true })}${K.chip('Square')}${K.chip('Wide')}</div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { i: 0 };
}
renderVals() {
const all = ${JSON.stringify(styles)};
const cur = all[this.state.i];
return { bg: cur.bg, fg: cur.fg, styles: all.map((s, i) => ({ name: s.n, bg: s.bg, fg: s.fg, on: i === this.state.i, ring: i === this.state.i ? '${c.t1}' : 'transparent', pick: () => this.setState({ i: i }) })) };
}
}`;
  artboard({ file: N.share, title: `S-38 Lyric share card ${tg}`, body: K.phone(body), script, group: 'playback', variant: v, interactive: true });
}

// ---------- S-39 Visualizer ----------
function visualizer() {
  const K = mk(), { c, N } = K;
  let s = 11; const rnd = () => { s = (s * 16807) % 2147483647; return (s % 1000) / 1000; };
  const bars = Array.from({ length: 24 }, (_, i) => { const h = 90 + Math.round(210 * Math.sin(((i + 0.5) / 24) * Math.PI) * (0.55 + 0.45 * rnd())); return `<span style="width:8px;height:${h}px;border-radius:4px;background:${K.acc};opacity:${(0.45 + 0.55 * rnd()).toFixed(2)};transform-origin:center;animation:eq ${(0.7 + rnd() * 0.9).toFixed(2)}s ease-in-out ${(rnd() * 0.6).toFixed(2)}s infinite;display:block"></span>`; }).join('');
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column"><div style="display:flex;justify-content:flex-end;padding:0 8px">${K.iconBtn('x', 'Close visualizer', { href: N.now })}</div><div aria-hidden="true" style="flex:1;display:flex;align-items:center;justify-content:center;gap:6px">${bars}</div><div style="display:flex;align-items:center;gap:14px;padding:0 20px 12px"><div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:2px"><span style="${T.dm};color:${c.t1};${ELL}">Salt in the Wiring</span><span style="${T.body};color:${c.t2}">Mira Solanke</span></div>${K.iconBtn('pause', 'Pause', { size: 60, bg: K.fill, color: K.onFill, is: 26, f: 'currentColor' })}</div></div>`;
  artboard({ file: N.viz, title: `S-39 Visualizer ${tg}`, body: K.phone(body, { glow: true, scroll: false }), group: 'playback', variant: v, interactive: true });
}

// ---------- S-40 Car mode ----------
function car() {
  const K = mk(), { c, N } = K;
  const big = (icon, label, size, o = {}) => `<button type="button" aria-label="${label}" style="width:${size}px;height:${size}px;border-radius:${o.fill ? size / 2 : 28}px;background:${o.fill ? K.fill : c.s1};color:${o.fill ? K.onFill : c.t1};${CENTER};flex:none">${ic(icon, { s: o.is || 40, f: 'currentColor' })}</button>`;
  const wide = (icon, label, sub, href, flex = '1') => `<a href="${href}" style="flex:${flex};min-width:0;height:92px;border-radius:20px;background:${c.s1};display:flex;flex-direction:column;justify-content:center;gap:4px;padding:0 18px;box-sizing:border-box"><span style="display:flex;align-items:center;gap:10px;${T.title};color:${c.t1}">${ic(icon, { s: 24 })}${label}</span>${sub ? `<span style="${T.body};color:${c.t2};${ELL}">${sub}</span>` : ''}</a>`;
  const body = `<div style="height:${INNER}px;display:flex;flex-direction:column;padding:0 20px;box-sizing:border-box"><div style="display:flex;align-items:center;justify-content:space-between;margin:0 -12px"><span style="${T.label};color:${c.t2};padding-left:12px">Car mode</span>${K.iconBtn('x', 'Leave car mode', { href: N.studio, size: 56, is: 28 })}</div>
<div style="display:flex;flex-direction:column;gap:8px;padding-top:20px"><div style="${T.dxl};color:${c.t1}">Salt in the Wiring</div><div style="${T.title};font-weight:500;color:${c.t2}">Mira Solanke</div></div>
<div role="img" aria-label="1 minute 24 seconds of 3 minutes 42 seconds" style="height:10px;border-radius:5px;background:${c.s3};overflow:hidden;margin-top:28px;flex:none"><div style="width:38%;height:10px;background:${K.acc}"></div></div>
<div style="flex:1"></div>
<div style="display:flex;align-items:center;justify-content:space-between">${big('skip-back', 'Previous track', 96)}${big('pause', 'Pause', 136, { fill: true, is: 56 })}${big('skip-forward', 'Next track', 96)}</div>
<div style="display:flex;gap:10px;padding-top:28px">${wide('heart', 'Like', '', '#', '0 0 112px')}${wide('list-music', 'Up next', 'Night Bus to Nowhere', N.upnext)}</div>
<button type="button" style="height:76px;border-radius:20px;background:${c.s1};${CENTER};gap:12px;${T.title};color:${c.t1};margin-top:10px;width:100%">${ic('mic', { s: 26 })}Say a song or artist</button></div>`;
  artboard({ file: N.car, title: `S-40 Car mode ${tg}`, body: K.phone(body, { glow: true, scroll: false }), group: 'playback', variant: v, interactive: true });
}

// ---------- S-50 Equalizer ----------
function equalizer() {
  const K = mk(), { c, N } = K;
  const TH = 176; // track height for +12 .. -12 dB
  const scale = ['+12', '0', '-12'].map((t, i) => `<span style="position:absolute;right:0;top:${i * (TH / 2)}px;transform:translateY(-50%);${T.micro};color:${c.t3};${NUM}">${t}</span>`).join('');
  const band = `<sc-for list="{{bands}}" as="b" hint-placeholder-count="7"><div role="slider" aria-label="{{b.aria}}" aria-valuemin="-12" aria-valuemax="12" aria-valuenow="{{b.db}}" tabindex="0" style="flex:1;min-width:0;display:flex;flex-direction:column;align-items:center;gap:8px"><div style="position:relative;width:100%;height:${TH}px"><span style="position:absolute;left:50%;top:0;bottom:0;width:4px;margin-left:-2px;border-radius:2px;background:${c.s3}"></span><span style="position:absolute;left:50%;top:{{b.fillTop}};height:{{b.fillH}};width:4px;margin-left:-2px;border-radius:2px;background:{{b.color}};transition:top .25s, height .25s"></span><span style="position:absolute;left:50%;top:{{b.knobTop}};width:18px;height:18px;margin-left:-9px;border-radius:50%;background:${c.t1};transition:top .25s"></span></div><span style="${T.micro};color:${c.t2};${NUM}">{{b.f}}</span></div></sc-for>`;
  const body = `${K.topBar({ back: N.studio, right: `<button type="button" role="switch" aria-checked="{{on}}" aria-label="Equalizer on" onClick="{{toggle}}" style="width:60px;height:44px;${CENTER};margin-right:8px"><span style="width:52px;height:32px;border-radius:16px;background:{{swBg}};display:flex;align-items:center;justify-content:{{swAlign}};padding:4px;box-sizing:border-box"><span style="width:24px;height:24px;border-radius:50%;background:{{swKnob}}"></span></span></button>` })}
<div style="padding:0 20px 6px;display:flex;flex-direction:column;gap:6px"><h1 style="${T.dm};margin:0;color:${c.t1}">Equalizer</h1><a href="${N.output}" style="display:flex;align-items:center;gap:6px;min-height:44px;margin:-8px 0;${T.label};font-weight:400;color:${c.t2}">${ic('headphones', { s: 16 })}Saved for Studio Buds</a></div>
<div class="sc" style="display:flex;gap:8px;padding:0 20px;overflow-x:auto"><sc-for list="{{presets}}" as="p" hint-placeholder-count="5"><button type="button" aria-pressed="{{p.on}}" onClick="{{p.pick}}" style="height:44px;display:flex;align-items:center;flex:none"><span style="height:36px;padding:0 16px;border-radius:18px;display:flex;align-items:center;${T.label};background:{{p.bg}};color:{{p.color}};border:1px solid {{p.line}};box-sizing:border-box;white-space:nowrap">{{p.label}}</span></button></sc-for></div>
<div style="display:flex;gap:0;padding:26px 12px 0 20px;opacity:{{dim}};transition:opacity .2s"><div style="position:relative;width:28px;height:${TH}px;flex:none">${scale}</div><div style="flex:1;display:flex">${band}</div></div>
<div style="padding:18px 20px 0;display:flex;flex-direction:column;gap:4px"><div style="${T.body};color:${c.t2};${NUM}">{{summary}}</div></div>
<div style="height:10px"></div>
${K.group([K.switchRow('Bass boost', false), K.switchRow('Wider stereo', true, 'For headphones')])}
<div style="display:flex;justify-content:center;padding-top:6px"><button type="button" onClick="{{reset}}" style="height:48px;padding:0 16px;${T.label};color:${c.t1}">Reset to flat</button></div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { preset: 'Warm', on: true };
}
renderVals() {
const presets = ${JSON.stringify(PRESETS)};
const freqs = ${JSON.stringify(BANDS)};
const s = this.state; const vals = presets[s.preset]; const H = ${TH}; const mid = H / 2;
const bands = vals.map((db, i) => { const y = ((12 - db) / 24) * H; return { f: freqs[i], db: db, aria: freqs[i] + ' hertz, ' + (db > 0 ? '+' : '') + db + ' decibels', knobTop: (y - 9) + 'px', fillTop: Math.min(mid, y) + 'px', fillH: Math.abs(mid - y) + 'px', color: s.on ? '${K.acc}' : '${c.t3}' }; });
const list = Object.keys(presets).map((label) => { const on = label === s.preset; return { label: label, on: on, bg: on ? '${K.fill}' : '${c.s1}', color: on ? '${K.onFill}' : '${c.t1}', line: on ? 'transparent' : '${c.line}', pick: () => this.setState({ preset: label, on: true }) }; });
const peak = Math.max.apply(null, vals);
return { bands: bands, presets: list, on: s.on, dim: s.on ? '1' : '0.45', swBg: s.on ? '${K.fill}' : '${c.s3}', swAlign: s.on ? 'flex-end' : 'flex-start', swKnob: s.on ? '${K.onFill}' : '${c.t2}',
summary: s.on ? (s.preset + (peak ? ': up to +' + peak + ' dB' : ': no change to the sound')) : 'Equalizer is off',
toggle: () => this.setState({ on: !s.on }), reset: () => this.setState({ preset: 'Flat' }) };
}
}`;
  artboard({ file: N.eq, title: `S-50 Equalizer ${tg}`, body: K.phone(body, { dock: K.dock('studio') }), script, group: 'tools', variant: v, interactive: true });
}

// ---------- S-51 Playback settings ----------
function playback() {
  const K = mk(), { c, N } = K;
  const slider = (label, value, pct, lo, hi) => `<div style="padding:12px 16px 14px;display:flex;flex-direction:column;gap:4px"><div style="display:flex;justify-content:space-between"><span style="${T.bodyL};color:${c.t1}">${label}</span><span style="${T.bodyL};font-weight:400;color:${c.t2};${NUM}">${value}</span></div><div role="slider" aria-label="${label}" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}" tabindex="0" style="height:44px;display:flex;align-items:center;position:relative;margin-bottom:-8px"><div style="width:100%;height:6px;border-radius:3px;background:${c.s3};overflow:hidden"><div style="width:${pct}%;height:6px;background:${K.acc}"></div></div><div style="position:absolute;left:${pct}%;width:16px;height:16px;margin-left:-8px;border-radius:50%;background:${c.t1}"></div></div><div style="display:flex;justify-content:space-between;${T.micro};color:${c.t3};${NUM}"><span>${lo}</span><span>${hi}</span></div></div>`;
  const body = `${K.topBar({ back: N.studio })}${title(K, 'Playback')}
${K.group([slider('Crossfade', '6 s', 50, 'Off', '12 s'), K.switchRow('Gapless playback', true), K.switchRow('Normalise volume', true, 'Keeps every song at a similar loudness'), K.switchRow('Mono audio', false)])}
${K.caption('Speed')}<div style="margin:0 20px">${K.segment(['0.75×', 'Normal', '1.25×', '1.5×'], 1)}</div>
${K.caption('When something interrupts')}
${K.group([K.switchRow('Resume after a call', true), K.switchRow('Pause when headphones disconnect', true)])}
${K.caption('Quality')}
${K.group([K.navRow('Streaming', { value: 'High' }), K.navRow('Downloads', { value: 'Lossless', href: N.downloads })])}`;
  artboard({ file: N.playback, title: `S-51 Playback settings ${tg}`, body: K.phone(body, { dock: K.dock('studio') }), group: 'tools', variant: v, interactive: true });
}

// ---------- S-52 Smart playlist ----------
function smart() {
  const K = mk(), { c, N } = K;
  const part = (t, w) => `<button type="button" style="height:44px;padding:0 12px;border-radius:12px;background:${c.s3};${T.label};color:${c.t1};display:flex;align-items:center;gap:4px;flex:${w ? 1 : 'none'};min-width:0;justify-content:space-between"><span style="${ELL}">${t}</span>${ic('chevron-down', { s: 14, c: '#B8AFA4' })}</button>`;
  const rule = (a, b, cc) => `<div style="display:flex;align-items:center;gap:6px;padding:8px 4px 8px 12px;border-radius:14px;background:${c.s1}">${part(a)}${part(b)}${part(cc, true)}${K.iconBtn('x', `Remove rule: ${a} ${b} ${cc}`, { color: c.t3, is: 18 })}</div>`;
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 12px 0 8px">${K.iconBtn('x', 'Close', { href: N.library })}<div style="${T.label};color:${c.t1}">Smart playlist</div>${K.pill('Save', { href: N.playlist, primary: true, h: 44 })}</div>
<div style="padding:12px 20px 0">${input(K, 'Name', 'Rainy evenings')}</div>
<div style="display:flex;align-items:center;justify-content:space-between;padding:20px 20px 8px"><span style="${T.label};color:${c.t2}">Include songs that match</span><div style="width:150px">${K.segment(['All', 'Any'], 0)}</div></div>
<div style="display:flex;flex-direction:column;gap:8px;padding:0 20px">${rule('Genre', 'is', 'Indie')}${rule('Added', 'within', '6 months')}${rule('Plays', 'fewer than', '5')}<button type="button" style="height:48px;border-radius:14px;border:1px dashed ${c.s3};${CENTER};gap:8px;${T.label};color:${c.t1};box-sizing:border-box">${ic('plus', { s: 18 })}Add a rule</button></div>
<div style="display:flex;gap:8px;padding:16px 20px 0">${part('Up to 50 songs', true)}${part('Newest first', true)}</div>
<div style="display:flex;align-items:center;justify-content:space-between;padding:22px 20px 4px"><h2 style="${T.title};margin:0;color:${c.t1}">38 songs match</h2><span style="${T.label};font-weight:400;color:${c.t2}">Updates as you listen</span></div>
${K.trackRow('Tin Roof Rain', { trail: 'dur' })}${K.trackRow('Windowseat', { trail: 'dur' })}${K.trackRow('Loose Change', { trail: 'dur' })}`;
  artboard({ file: N.smart, title: `S-52 Smart playlist ${tg}`, body: K.phone(body), group: 'tools', variant: v, interactive: true });
}

// ---------- S-53 Tag editor ----------
function tags() {
  const K = mk(), { c, N } = K;
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 12px 0 8px">${K.iconBtn('x', 'Close without saving', { href: N.folders })}<div style="${T.label};color:${c.t1}">Edit tags</div>${K.pill('Save', { href: N.info, primary: true, h: 44 })}</div>
<div style="display:flex;align-items:center;gap:16px;padding:14px 20px 0">${sleeve('marine', 96, 'Current artwork')}<div style="display:flex;flex-direction:column;gap:8px;align-items:flex-start">${K.pill('Change artwork', { icon: 'image', h: 44 })}<span style="${T.label};font-weight:400;color:${c.t2}">Taken from the album</span></div></div>
<div style="display:flex;flex-direction:column;gap:14px;padding:20px 20px 0">${input(K, 'Title', 'Chai at Midnight (demo)')}${input(K, 'Artist', 'Kavya Meridian')}${input(K, 'Album', 'Marine Drive, 2 a.m.')}<div style="display:flex;gap:12px">${input(K, 'Year', '2026', { flex: 1 })}${input(K, 'Track', '7', { flex: 1 })}${input(K, 'Disc', '1', { flex: 1 })}</div>${input(K, 'Genre', 'Indie')}</div>
<div style="display:flex;align-items:center;gap:10px;padding:18px 20px 0;color:${c.t3}">${ic('file-music', { s: 18 })}<span style="${T.label};font-weight:400;color:${c.t2};${ELL}">chai-at-midnight-demo.flac, 28.4 MB</span></div>`;
  artboard({ file: N.tags, title: `S-53 Tag editor ${tg}`, body: K.phone(body), group: 'tools', variant: v, interactive: true });
}

// ---------- S-54 Track info ----------
function info() {
  const K = mk(), { c, N } = K;
  const kv = (k, val) => `<div style="display:flex;justify-content:space-between;gap:16px;min-height:44px;align-items:center;padding:4px 16px"><span style="${T.body};color:${c.t2};flex:none">${k}</span><span style="${T.body};color:${c.t1};text-align:right;${NUM};min-width:0;overflow-wrap:anywhere">${val}</span></div>`;
  const body = `${K.topBar({ back: N.now, right: K.iconBtn('tag', 'Edit tags', { href: N.tags, color: c.t1, is: 22 }) })}
<div style="display:flex;align-items:center;gap:14px;padding:4px 20px 16px">${sleeve('lowtide', 64, 'Album cover: Low Tide Radio')}<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:2px"><h1 style="${T.dm};margin:0;color:${c.t1}">Salt in the Wiring</h1><span style="${T.body};color:${c.t2}">Mira Solanke, Low Tide Radio</span></div></div>
${K.group([kv('Format', 'FLAC, 24-bit / 96 kHz'), kv('Bitrate', '2,812 kbps'), kv('Length', '3:42'), kv('Size', '78.2 MB'), kv('Location', 'Music / Mira Solanke / Low Tide Radio')])}
${K.caption('Credits')}
${K.group([kv('Written by', 'Mira Solanke'), kv('Produced by', 'Okonkwo Bell'), kv('Label', 'Harbour &amp; Tide'), kv('Released', '14 March 2025')])}
${K.caption('Your listening')}
${K.group([kv('Plays', '42'), kv('Last played', 'Today, 9:42 pm'), kv('Added', '2 March 2025')])}`;
  artboard({ file: N.info, title: `S-54 Track info ${tg}`, body: K.phone(body), group: 'tools', variant: v, interactive: true });
}

// ---------- S-61 Appearance ----------
function appearance() {
  const K = mk(), { c, N } = K;
  const radio = (label, sub, on, extra = '') => `<button type="button" role="radio" aria-checked="${on}" style="display:flex;align-items:center;gap:12px;width:100%;min-height:60px;padding:8px 16px;box-sizing:border-box"><span style="width:22px;height:22px;border-radius:50%;border:2px solid ${on ? K.acc : c.t3};${CENTER};flex:none;box-sizing:border-box">${on ? `<span style="width:10px;height:10px;border-radius:50%;background:${K.acc}"></span>` : ''}</span><span style="flex:1;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1}">${label}</span>${sub ? `<span style="${T.label};font-weight:400;color:${c.t2}">${sub}</span>` : ''}</span>${extra}</button>`;
  const dots = `<span aria-hidden="true" style="display:flex;gap:6px;flex:none">${['#F2C14E', '#AEB8FF', '#FF9F85', '#A8DDB5'].map((x) => `<span style="width:20px;height:20px;border-radius:50%;background:${x}"></span>`).join('')}</span>`;
  const body = `${K.topBar({ back: N.you })}${title(K, 'Appearance')}
<div style="${T.label};color:${c.t2};padding:0 36px;margin:0 0 8px">Theme</div><div style="margin:0 20px">${K.segment(['System', 'Dark', 'Light'], 1)}</div>
${K.caption('Accent colour')}
<div role="radiogroup" aria-label="Accent colour">${K.group([radio('From the artwork', 'The colour follows whatever is playing', true), radio('One fixed colour', '', false, dots)])}</div>
${K.caption('Display')}
${K.group([K.switchRow('True black background', false, 'Saves power on OLED screens'), K.switchRow('Reduce motion', false, 'Stops the turning sleeve and shape changes')])}
${K.caption('Sleeve corners')}<div style="margin:0 20px">${K.segment(['Square', 'Soft', 'Round'], 1)}</div>`;
  artboard({ file: N.appearance, title: `S-61 Appearance ${tg}`, body: K.phone(body), group: 'personal', variant: v, interactive: true });
}

// ---------- S-63 New / edit playlist (full editor) ----------
function editPlaylist() {
  const K = mk(), { c, N } = K;
  const add = (t) => { const x = D.track(t); return K.row({ lead: sleeve(x.album, 40), title: x.title, sub: x.artist, trail: K.iconBtn('circle-plus', `Add ${x.title}`, { color: c.t1, is: 22 }) }); };
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 12px 0 8px">${K.iconBtn('x', 'Close without saving', { href: N.library })}<div style="${T.label};color:${c.t1}">New playlist</div>${K.pill('Create', { href: N.playlist, primary: true, h: 44 })}</div>
<div style="display:flex;align-items:center;gap:16px;padding:14px 20px 0">${sleeve('mix-radio', 96, 'Playlist cover')}<div style="display:flex;flex-direction:column;gap:8px;align-items:flex-start">${K.pill('Change cover', { icon: 'image', h: 44 })}<span style="${T.label};font-weight:400;color:${c.t2}">Made from your songs</span></div></div>
<div style="display:flex;flex-direction:column;gap:14px;padding:20px 20px 0">${input(K, 'Name', 'Sunday cooking')}${input(K, 'Description', 'Loud enough to hear over the pan')}</div>
<div style="height:14px"></div>${K.group([K.switchRow('Let friends add songs', false), K.switchRow('Download to this phone', true)])}
${K.head('Add a few songs', { mt: 22, mb: 4 })}${add('Kitchen Dancing')}${add('Second Summer')}${add('Paper Lanterns')}`;
  artboard({ file: N.newpl, title: `S-63 New playlist ${tg}`, body: K.phone(body), group: 'personal', variant: v, interactive: true });
}

// ---------- S-75 Select mode ----------
function selectMode() {
  const K = mk(), { c, N } = K;
  const list = [['Salt in the Wiring', 1], ['Tin Roof Rain', 0], ['Borrowed Sunlight', 1], ['Chai at Midnight', 1], ['Velvet Static', 0], ['Windowseat', 0], ['Small Hours', 0], ['Loose Change', 0]];
  const row = ([t, on]) => { const x = D.track(t); return `<button type="button" role="checkbox" aria-checked="${!!on}" style="display:flex;align-items:center;gap:12px;width:100%;min-height:52px;padding:0 20px 0 12px;box-sizing:border-box;background:${on ? K.soft : 'transparent'}"><span style="width:36px;height:44px;${CENTER};color:${on ? K.acc : c.t3};flex:none">${ic(on ? 'circle-check' : 'circle', { s: 22 })}</span>${sleeve(x.album, 40)}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1};${ELL}">${x.title}</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">${x.artist}</span></span><span style="${T.label};font-weight:400;color:${c.t2};${NUM};flex:none">${x.dur}</span></button>`; };
  const act = (icon, label, o = {}) => `<${o.href ? `a href="${o.href}"` : 'button type="button"'} style="flex:1;height:60px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;color:${o.danger ? c.danger : c.t1};${T.micro};font-weight:600">${ic(icon, { s: 22 })}${label}</${o.href ? 'a' : 'button'}>`;
  const bar = `<div role="toolbar" aria-label="Actions for 3 selected songs" style="position:absolute;left:12px;right:12px;bottom:22px;border-radius:28px;background:${c.dock};backdrop-filter:blur(24px) saturate(1.4);border:1px solid ${c.line};display:flex;padding:4px 6px;box-sizing:border-box">${act('circle-plus', 'Add to playlist', { href: N.addto })}${act('list-start', 'Play next')}${act('circle-arrow-down', 'Download')}${act('trash', 'Remove', { danger: true })}</div>`;
  const body = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 12px 0 8px">${K.iconBtn('x', 'Leave select mode', { href: N.playlist })}<div style="${T.label};color:${c.t1};${NUM}">3 selected</div><button type="button" style="height:44px;padding:0 8px;${T.label};color:${c.t2}">Select all</button></div>
<div style="padding:6px 20px 12px;display:flex;flex-direction:column;gap:2px"><h1 style="${T.dm};margin:0;color:${c.t1}">Monday, gently</h1><span style="${T.label};font-weight:400;color:${c.t2};${NUM}">11 min 38 s selected</span></div>
${list.map(row).join('')}`;
  artboard({ file: N.select, title: `S-75 Select mode ${tg}`, body: K.phone(body, { dock: bar, pad: 110, fade: true }), group: 'states', variant: v, interactive: true });
}

module.exports = { taste, signin, studio, you, stats, genre, folders, downloads, history, output, share, visualizer, car, equalizer, playback, smart, tags, info, appearance, editPlaylist, selectMode };
