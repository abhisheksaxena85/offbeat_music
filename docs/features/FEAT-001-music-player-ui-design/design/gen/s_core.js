// Core screens shared by both variants: foundations, main destinations, Now Playing.
const { DARK, LIGHT, FONT, T, NUM, ELL, CENTER, hexA, esc, ic, sleeve, face, kit, artboard, D, URLS } = require('./kit');
const lt = D.album('lowtide');
const vName = (v) => (v === 'A' ? 'Acoustic' : 'Studio');

// ---------- Foundations (Main.dc.html) ----------
function foundations() {
  const K = kit(DARK, lt, 'A'), { c } = K;
  const sw = (hex, name, o = {}) => `<div style="display:flex;flex-direction:column;gap:6px;width:76px"><div style="width:76px;height:56px;border-radius:14px;background:${hex};border:1px solid ${o.line || c.line};box-sizing:border-box"></div><div style="${T.micro};color:${c.t1}">${name}</div><div style="${T.micro};color:${c.t2};${NUM}">${hex}</div></div>`;
  const spec = (style, tag, sample) => `<div style="display:flex;align-items:baseline;gap:16px"><div style="${T.micro};color:${c.t3};width:92px;flex:none;${NUM}">${tag}</div><div style="${T[style]};color:${c.t1};min-width:0">${sample}</div></div>`;
  const colTitle = (t) => `<h2 style="${T.title};color:${c.t1};margin:0 0 20px">${t}</h2>`;
  const sub = (t, mt = 28) => `<div style="${T.label};color:${c.t2};margin:${mt}px 0 12px">${t}</div>`;
  const pairs = ['lowtide', 'nightbus', 'lanterns', 'kitchen', 'smallhours'].map((id) => { const a = D.album(id); return `<div style="display:flex;flex-direction:column;gap:8px;align-items:flex-start">${sleeve(id, 64, a.title)}<div style="display:flex;gap:6px;align-items:center"><span style="width:28px;height:28px;border-radius:50%;background:${a.accent}"></span><span style="width:28px;height:28px;border-radius:50%;background:${a.glow};border:1px solid ${c.line};box-sizing:border-box"></span></div><div style="${T.micro};color:${c.t2};${NUM}">${a.accent}</div></div>`; }).join('');
  const KB = kit(DARK, lt, 'B');
  const shell = (inner, w, r) => `<div style="width:${w}px;border-radius:${r}px;background:${c.s2};border:1px solid ${c.line};box-sizing:border-box">${inner}</div>`;
  const body = `<div style="width:1440px;height:980px;box-sizing:border-box;padding:56px;background:${c.bg};color:${c.t1};font-family:${FONT};font-stretch:100%;display:flex;flex-direction:column;gap:40px">
<div style="display:flex;align-items:flex-end;justify-content:space-between;gap:32px">
<div style="display:flex;flex-direction:column;gap:8px"><h1 style="${T.dxl};margin:0">Lamplight</h1><div style="${T.bodyL};color:${c.t2};max-width:620px">The design language for Offbeat. A warm, quiet room, lit by whatever record is playing.</div></div>
<div style="display:flex;align-items:center;gap:14px"><div style="position:relative;width:100px;height:64px;flex:none"><span style="position:absolute;left:36px;top:0;width:64px;height:64px;border-radius:50%;background:${c.brass}"></span><span style="position:absolute;left:0;top:0;width:64px;height:64px;border-radius:8px;background:${c.t1}"></span></div><div style="${T.dl}">Offbeat</div></div>
</div>
<div style="display:grid;grid-template-columns:repeat(3, minmax(0, 1fr));gap:48px;flex:1;min-height:0">
<div style="display:flex;flex-direction:column">
${colTitle('Colour')}
<div style="${T.label};color:${c.t2};margin:0 0 12px">Dark, the default</div>
<div style="display:flex;flex-wrap:wrap;gap:12px">${sw(c.bg, 'bg')}${sw(c.s1, 'surface-1')}${sw(c.s2, 'surface-2')}${sw(c.s3, 'surface-3')}${sw(c.t1, 'text-1')}${sw(c.t2, 'text-2')}${sw(c.t3, 'text-3')}${sw(c.brass, 'brass')}</div>
${sub('Light')}
<div style="display:flex;flex-wrap:wrap;gap:12px">${sw(LIGHT.bg, 'bg')}${sw(LIGHT.s1, 'surface-1')}${sw(LIGHT.s2, 'surface-2')}${sw(LIGHT.s3, 'surface-3')}${sw(LIGHT.t1, 'text-1')}${sw(LIGHT.t2, 'text-2')}${sw(LIGHT.t3, 'text-3')}${sw(LIGHT.brass, 'brass deep')}</div>
${sub('Colour from the music: sleeve, accent, glow')}
<div style="display:flex;gap:20px">${pairs}</div>
</div>
<div style="display:flex;flex-direction:column">
${colTitle('Type: Bricolage Grotesque')}
<div style="display:flex;flex-direction:column;gap:18px">
${spec('dxl', 'display-xl 44', 'Just press play')}
${spec('dl', 'display-l 34', 'Salt in the Wiring')}
${spec('dm', 'display-m 26', 'Low Tide Radio')}
${spec('title', 'title 20', 'Jump back in')}
${spec('bodyL', 'body-l 16', 'Harbour Lights, Off')}
${spec('body', 'body 14', 'Songs you save show up here.')}
${spec('label', 'label 13', 'Add to playlist')}
${spec('micro', 'micro 11', '1:24 of 3:42')}
</div>
${sub('Square is music, round is control', 36)}
<div style="display:flex;align-items:center;gap:20px">${sleeve('lowtide', 96, 'Sleeve with a 10 pixel corner')}${sleeve('nightbus', 56, 'Sleeve with a 6 pixel corner')}${K.iconBtn('pause', 'Pause', { size: 72, bg: K.fill, color: K.onFill, is: 28, f: 'currentColor' })}${K.iconBtn('play', 'Play', { size: 72, bg: K.fill, color: K.onFill, is: 28, f: 'currentColor', st: 'border-radius:24px' })}</div>
</div>
<div style="display:flex;flex-direction:column">
${colTitle('Components')}
<div style="${T.label};color:${c.t2};margin:0 0 12px">Dock, Acoustic</div>
${shell(K.dockA('home', { wrap: false }), 358, 32)}
${sub('Dock, Studio', 20)}
${shell(KB.dockB('home', { wrap: false }), 366, 28)}
${sub('Buttons', 20)}
<div style="display:flex;gap:12px;align-items:center">${K.pill('Play', { icon: 'play', primary: true, f: 'currentColor' })}${K.pill('Shuffle', { icon: 'shuffle' })}${K.iconBtn('heart', 'Like', { color: K.acc, f: 'currentColor' })}${K.iconBtn('ellipsis', 'More', { color: c.t2 })}</div>
<div style="display:flex;gap:8px;margin-top:8px">${K.chip('Playlists', { on: true })}${K.chip('Albums')}${K.chip('Artists')}${K.chip('Songs')}</div>
${sub('Row and seek bar', 12)}
<div style="margin:0 -20px">${K.trackRow('Salt in the Wiring', { current: true, trail: 'both' })}${K.trackRow('Harbour Lights, Off', { trail: 'both' })}</div>
<div style="margin-top:12px">${K.seek(38)}</div>
</div>
</div>
</div>`;
  artboard({ file: 'Main.dc.html', title: 'Foundations: Lamplight', w: 1440, h: 980, body, group: 'foundations', variant: '-' });
}

// ---------- S-10 Home ----------
// homePhone() returns the finished screen, so the mode question (S-06) can show the same Home in miniature.
// o.playing: title of the track in the dock; the screen takes its accent from that track's album (default: Low Tide Radio).
function homePhone(v, theme = DARK, o = {}) {
  const playing = o.playing ? D.track(o.playing) : null;
  const K = kit(theme, playing ? playing.al : lt, v), { c, N } = K, A = v === 'A';
  const tiles = [['lowtide', 'Low Tide Radio', N.album], ['liked', 'Liked songs', N.playlist], ['mix-monday', 'Monday, gently', N.playlist], ['nightbus', 'Night Bus to Nowhere', N.album], ['kitchen', 'Kitchen Dancing', N.album], ['mix-drive', 'Long drive', N.playlist]];
  const grid = (n) => `<div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:8px;padding:0 20px">${tiles.slice(0, n).map((x) => K.tile(...x)).join('')}</div>`;
  const mixes = K.shelf([K.card('mix-monday', 'Monday, gently', 'Soft, slow starts', N.playlist, A ? 148 : 132), K.card('mix-rain', 'Rain on the window', 'For grey skies', N.playlist, A ? 148 : 132), K.card('mix-late', 'Late shift', 'After midnight', N.playlist, A ? 148 : 132)]);
  let body;
  if (A) {
    body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:8px 12px 20px 20px"><h1 style="${T.dl};margin:0">Good evening</h1>${K.iconBtn('settings', 'Settings', { href: N.settings, color: c.t2 })}</div>
${grid(6)}
${K.head('Made for you')}
${mixes}
${K.head('Recently added')}
${K.trackRow('Marine Drive, 2 a.m.')}${K.trackRow('Velvet Static')}${K.trackRow('Tin Roof Rain')}`;
  } else {
    body = `<div style="display:flex;align-items:center;justify-content:space-between;padding:4px 12px 8px 20px"><h1 style="${T.dm};margin:0">Good evening</h1><div style="display:flex">${K.iconBtn('clock', 'History', { href: N.history, color: c.t2 })}${K.iconBtn('settings', 'Settings', { href: N.settings, color: c.t2 })}</div></div>
${K.chips([K.chip('For you', { on: true }), K.chip('Focus', { href: N.genre }), K.chip('Energy', { href: N.genre }), K.chip('Unwind', { href: N.genre }), K.chip('Commute', { href: N.genre })], 'margin-bottom:8px')}
${grid(4)}
${K.head('Daily mixes', { link: 'See all', href: N.library, mt: 20 })}
${mixes}
${K.head('New for you', { link: 'See all', href: N.genre, mt: 20 })}
${K.shelf([K.card('velvet', 'Velvet Static', 'Riya Fontaine', N.album, 132), K.card('smallhours', 'Small Hours', 'Okonkwo Bell', N.album, 132), K.card('tinroof', 'Tin Roof Rain', 'Little Ember Choir', N.album, 132)])}
<a href="${N.stats}" style="display:flex;align-items:center;gap:14px;margin:24px 20px 0;padding:14px 16px;border-radius:14px;background:${c.s1}"><span style="color:${K.acc};flex:none">${ic('chart-no-axes-column', { s: 24 })}</span><span style="flex:1;display:flex;flex-direction:column"><span style="${T.bodyL};color:${c.t1}">6 hr 12 min this week</span><span style="${T.label};font-weight:400;color:${c.t2}">Mostly Mira Solanke. See your listening stats</span></span><span style="color:${c.t3}">${ic('chevron-right', { s: 20 })}</span></a>
${K.head('Recently played', { link: 'History', href: N.history, mt: 20 })}
${K.trackRow('Marine Drive, 2 a.m.', { trail: 'both' })}${K.trackRow('Velvet Static', { trail: 'both' })}`;
  }
  return K.phone(body, { dock: K.dock('home', playing ? { t: playing } : undefined) });
}
function home(v, theme = DARK, key = 'home') {
  const N = kit(theme, lt, v).N;
  artboard({ file: N[key], title: `${key === 'lightHome' ? 'S-76 Home, light' : 'S-10 Home'} (${vName(v)})`, body: homePhone(v, theme), group: key === 'home' ? 'main' : 'states', variant: v, interactive: true });
}

// ---------- S-30 Now Playing (+ S-32 Up Next, S-33 Lyrics as the same screen with the sheet open) ----------
const QUEUE = ['Salt in the Wiring', 'Night Bus to Nowhere', 'Paper Lanterns', 'Kitchen Dancing', 'Small Hours'];
function waveform(n = 70) { let s = 7; const out = []; for (let i = 0; i < n; i++) { s = (s * 16807) % 2147483647; const env = 0.35 + 0.65 * Math.sin((i / n) * Math.PI) ** 0.6; out.push(Math.max(4, Math.round((0.25 + 0.75 * ((s % 1000) / 1000)) * 40 * env))); } return out; }
function nowPlaying(v, sheet0 = 'none', theme = DARK, key = 'now') {
  const K = kit(theme, lt, v), { c, N, dark } = K, A = v === 'A';
  const light = !dark;
  const tracks = QUEUE.map((title) => { const t = D.track(title); const [m, s] = t.dur.split(':').map(Number); return { title: t.title, artist: t.artist, album: t.al.title, img: URLS[t.album], accent: light ? t.al.deep : t.al.accent, glow: light ? hexA(t.al.accent, 0.55) : t.al.glow, dur: m * 60 + s }; });
  const art = A ? 310 : 280;
  const bars = waveform(70);
  const wave = (color) => `<svg aria-hidden="true" width="350" height="44" viewBox="0 0 350 44" style="display:block;flex:none">${bars.map((h, i) => `<rect x="${i * 5}" y="${(44 - h) / 2}" width="3" height="${h}" rx="1.5" fill="${color}"></rect>`).join('')}</svg>`;
  const seek = A
    ? `<div style="display:flex;flex-direction:column;gap:8px"><div role="slider" aria-label="Position in track" aria-valuemin="0" aria-valuemax="100" tabindex="0" style="height:44px;margin:-12px 0;display:flex;align-items:center;position:relative"><div style="width:100%;height:6px;border-radius:3px;background:${c.s3};overflow:hidden"><div style="width:{{pct}};height:6px;background:{{accent}};transition:background-color .6s"></div></div><div style="position:absolute;left:{{pct}};width:16px;height:16px;margin-left:-8px;border-radius:50%;background:${c.t1}"></div></div><div style="display:flex;justify-content:space-between;${T.micro};color:${c.t2};${NUM}"><span>{{elapsed}}</span><span>{{total}}</span></div></div>`
    : `<div style="display:flex;flex-direction:column;gap:6px"><div role="slider" aria-label="Position in track" aria-valuemin="0" aria-valuemax="100" tabindex="0" style="height:44px;position:relative;width:350px;color:${c.s3}">${wave('currentColor')}<div style="position:absolute;left:0;top:0;height:44px;width:{{pct}};overflow:hidden;color:{{accent}};transition:color .6s">${wave('currentColor')}</div></div><div style="display:flex;justify-content:space-between;${T.micro};color:${c.t2};${NUM}"><span>{{elapsed}}</span><span>{{total}}</span></div></div>`;
  const big = (icon, label, on, size = 56, is = 28) => `<button type="button" aria-label="${label}" onClick="{{${on}}}" style="width:${size}px;height:${size}px;border-radius:50%;${CENTER};color:${c.t1};flex:none">${ic(icon, { s: is, f: 'currentColor' })}</button>`;
  const small = (icon, label, on, colorHole) => `<button type="button" aria-label="${label}" onClick="{{${on}}}" style="width:44px;height:44px;border-radius:50%;${CENTER};color:{{${colorHole}}};flex:none">${ic(icon, { s: 20 })}</button>`;
  const transport = `<div style="display:flex;align-items:center;justify-content:space-between;height:76px">${small('shuffle', 'Shuffle', 'toggleShuffle', 'shuffleColor')}${big('skip-back', 'Previous track', 'prev')}<button type="button" aria-label="Play or pause" onClick="{{toggle}}" style="width:76px;height:76px;border-radius:{{playRadius}};background:{{fill}};color:${K.onFill};${CENTER};flex:none;transition:border-radius .22s cubic-bezier(.2,0,0,1), background-color .6s"><sc-if value="{{playing}}" hint-placeholder-val="{{true}}">${ic('pause', { s: 30, f: 'currentColor' })}</sc-if><sc-if value="{{paused}}" hint-placeholder-val="{{false}}">${ic('play', { s: 30, f: 'currentColor', st: 'margin-left:3px' })}</sc-if></button>${big('skip-forward', 'Next track', 'next')}${small('repeat', 'Repeat', 'toggleRepeat', 'repeatColor')}</div>`;
  const like = `<button type="button" aria-label="Like" aria-pressed="{{liked}}" onClick="{{like}}" style="width:44px;height:44px;border-radius:50%;${CENTER};color:{{likeColor}};flex:none"><sc-if value="{{liked}}" hint-placeholder-val="{{false}}">${ic('heart', { s: 26, f: 'currentColor' })}</sc-if><sc-if value="{{notLiked}}" hint-placeholder-val="{{true}}">${ic('heart', { s: 26 })}</sc-if></button>`;
  const titleBlock = `<div style="display:flex;align-items:center;gap:8px;padding:0 12px 0 20px;height:62px"><div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:4px"><div style="${T.dl};color:${c.t1};${ELL}">{{title}}</div><a href="${N.artist}" style="${T.bodyL};color:${c.t2};${ELL};padding:11px 0;margin:-11px 0">{{artist}}</a></div>${like}</div>`;
  const artRow = `<div style="display:flex;gap:16px;padding-left:20px;height:${art}px;overflow:hidden;flex:none"><img src="{{img}}" alt="{{coverAlt}}" style="width:${art}px;height:${art}px;border-radius:10px;display:block;flex:none;object-fit:cover"><button type="button" aria-label="Next track" onClick="{{next}}" style="width:${art}px;height:${art}px;flex:none;border-radius:10px;overflow:hidden;opacity:.55;transform:scale(.92);transform-origin:left center"><img src="{{nextImg}}" alt="" style="width:${art}px;height:${art}px;display:block;object-fit:cover"></button></div>`;
  const top = `<div style="display:flex;align-items:center;justify-content:space-between;height:48px;padding:0 8px;flex:none">${K.iconBtn('chevron-down', 'Close player', { href: N.home })}<a href="${N.album}" style="flex:1;height:44px;display:flex;flex-direction:column;align-items:center;justify-content:center;min-width:0"><span style="${T.micro};color:${c.t2}">Playing from</span><span style="${T.label};color:${c.t1};${ELL};max-width:240px">{{album}}</span></a>${K.iconBtn('ellipsis', 'More options', { href: N.options })}</div>`;
  let lower;
  if (A) {
    lower = `<button type="button" onClick="{{openQueue}}" aria-label="Show up next and lyrics" style="display:flex;align-items:center;gap:12px;margin:24px 20px 0;padding:8px 14px 8px 8px;height:56px;box-sizing:border-box;border-radius:20px;background:${c.s1};width:350px"><img src="{{nextImg}}" alt="" style="width:40px;height:40px;border-radius:6px;display:block;flex:none;object-fit:cover"><span style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="${T.micro};color:${c.t2}">Up next</span><span style="${T.label};color:${c.t1};${ELL}">{{nextTitle}}</span></span><span style="color:${c.t2};flex:none">${ic('chevron-up', { s: 20 })}</span></button>`;
  } else {
    const tool = (icon, label, o = {}) => (o.href ? `<a href="${o.href}" style="flex:1;height:56px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;color:${c.t2};${T.micro}">${ic(icon, { s: 20 })}${label}</a>` : `<button type="button" onClick="{{${o.on}}}" style="flex:1;height:56px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;color:${c.t2};${T.micro}">${ic(icon, { s: 20 })}${label}</button>`);
    lower = `<button type="button" onClick="{{openLyrics}}" aria-label="Open lyrics" style="display:flex;align-items:center;gap:12px;margin:18px 20px 0;padding:0 14px;height:52px;box-sizing:border-box;border-radius:14px;background:${c.s1};width:350px"><span style="color:{{accent}};flex:none">${ic('mic-vocal', { s: 20 })}</span><span style="flex:1;min-width:0;${T.label};color:${c.t1};${ELL}">{{lyricNow}}</span></button>
<div style="display:flex;margin:12px 12px 0">${tool('list-music', 'Up next', { on: 'openQueue' })}${tool('speaker', 'Output', { href: N.output })}${tool('moon', 'Timer', { href: N.sleep })}${tool('sliders-vertical', 'Equalizer', { href: N.eq })}${tool('audio-lines', 'Visualizer', { href: N.viz })}</div>`;
  }
  const pillB = (inner) => `<span style="height:28px;padding:0 10px;border-radius:14px;border:1px solid ${c.line};display:flex;align-items:center;gap:6px;${T.micro};color:${c.t2};box-sizing:border-box">${inner}</span>`;
  const chipsB = A ? '' : `<div style="display:flex;gap:8px;padding:0 20px;height:32px;margin-top:10px;align-items:center"><a href="${N.info}" style="height:44px;display:flex;align-items:center">${pillB('FLAC 24-bit / 96 kHz')}</a><a href="${N.output}" style="height:44px;display:flex;align-items:center">${pillB(ic('headphones', { s: 14 }) + 'Studio Buds')}</a></div>`;
  // Sheet: Up next | Lyrics (one gesture away, same place in both variants).
  const tabBtn = (label, on, flag) => `<button type="button" role="tab" aria-selected="{{${flag}}}" onClick="{{${on}}}" style="height:44px;padding:0 16px;border-radius:22px;${T.label};background:{{${flag}Bg}};color:{{${flag}Color}}">${label}</button>`;
  const queueList = `<sc-if value="{{isQueue}}" hint-placeholder-val="{{false}}"><div class="sc" style="flex:1;overflow-y:auto;padding:4px 0 8px"><div style="${T.label};color:${c.t2};padding:8px 20px">Now playing</div><div style="display:flex;align-items:center;gap:12px;padding:0 20px;min-height:60px"><img src="{{img}}" alt="" style="width:48px;height:48px;border-radius:6px;display:block;flex:none"><span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:{{accent}};${ELL}">{{title}}</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">{{artist}}</span></span>${K.eqBars('{{accent}}')}</div><div style="${T.label};color:${c.t2};padding:16px 20px 8px">Next up</div><sc-for list="{{upcoming}}" as="q" hint-placeholder-count="4"><div style="display:flex;align-items:center;gap:4px;padding:0 12px 0 20px;min-height:60px"><button type="button" onClick="{{q.pick}}" style="display:flex;align-items:center;gap:12px;flex:1;min-width:0;min-height:60px"><img src="{{q.img}}" alt="" style="width:48px;height:48px;border-radius:6px;display:block;flex:none"><span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="${T.bodyL};color:${c.t1};${ELL}">{{q.title}}</span><span style="${T.label};font-weight:400;color:${c.t2};${ELL}">{{q.artist}}</span></span></button><span style="width:44px;height:44px;${CENTER};color:${c.t3};flex:none">${ic('grip-vertical', { s: 20 })}</span></div></sc-for>${A ? '' : `<div style="display:flex;gap:8px;padding:12px 20px 0">${K.pill('Save queue', { h: 44, icon: 'list-plus', bg: c.s3 })}${K.pill('Clear', { h: 44, bg: c.s3 })}</div>`}</div></sc-if>`;
  const lyricList = `<sc-if value="{{isLyrics}}" hint-placeholder-val="{{false}}"><div class="sc" style="flex:1;overflow-y:auto;padding:12px 20px 8px;display:flex;flex-direction:column"><sc-for list="{{lines}}" as="ln" hint-placeholder-count="8"><button type="button" onClick="{{ln.seek}}" style="display:block;width:100%;text-align:left;padding:8px 0;${T.dm};color:{{ln.color}};transition:color .3s">{{ln.text}}</button></sc-for>${A ? '' : `<div style="display:flex;gap:8px;padding-top:14px"><a href="${N.share}" style="height:44px;padding:0 18px 0 14px;border-radius:22px;background:${c.s1};display:flex;align-items:center;gap:8px;${T.label};color:${c.t1}">${ic('share-2', { s: 18 })}Share lines</a><button type="button" style="height:44px;padding:0 18px 0 14px;border-radius:22px;background:${c.s1};display:flex;align-items:center;gap:8px;${T.label};color:${c.t1}">${ic('languages', { s: 18 })}Translate</button></div>`}</div></sc-if>`;
  const sheet = `<sc-if value="{{sheetOpen}}" hint-placeholder-val="{{false}}"><button type="button" aria-label="Close" onClick="{{closeSheet}}" style="position:absolute;inset:0;background:${c.scrim};width:100%;height:100%;border-radius:0"></button><div role="dialog" aria-label="Up next and lyrics" style="position:absolute;left:0;right:0;bottom:0;top:${A ? 118 : 118}px;border-radius:28px 28px 0 0;background:${c.s2};display:flex;flex-direction:column;box-sizing:border-box;padding-bottom:28px;overflow:hidden"><div aria-hidden="true" style="width:36px;height:4px;border-radius:2px;background:${c.s3};align-self:center;margin:10px 0 6px;flex:none"></div><div style="display:flex;align-items:center;gap:4px;padding:4px 12px 4px 16px;flex:none"><div role="tablist" style="display:flex;gap:4px;flex:1">${tabBtn('Up next', 'openQueue', 'isQueue')}${tabBtn('Lyrics', 'openLyrics', 'isLyrics')}</div>${small('shuffle', 'Shuffle', 'toggleShuffle', 'shuffleColor')}${small('repeat', 'Repeat', 'toggleRepeat', 'repeatColor')}${K.iconBtn('moon', 'Sleep timer', { href: N.sleep, color: c.t2, is: 20 })}</div>${queueList}${lyricList}</div></sc-if>`;
  const body = `<div style="width:390px;height:844px;box-sizing:border-box;position:relative;overflow:hidden;background:radial-gradient(130% 62% at 15% 0%, {{glow}} 0%, ${hexA(dark ? '#131110' : '#EDEAE4', 0)} 100%), ${c.bg};color:${c.t1};font-family:${FONT};font-stretch:100%;display:flex;flex-direction:column;padding-top:54px">
${top}
<div style="height:${A ? 8 : 0}px;flex:none"></div>
${artRow}
<div style="height:${A ? 24 : 16}px;flex:none"></div>
${titleBlock}
${chipsB}
<div style="padding:0 20px;margin-top:${A ? 26 : 14}px">${seek}</div>
<div style="padding:0 20px;margin-top:${A ? 26 : 20}px">${transport}</div>
${lower}
${sheet}
</div>`;
  const script = `class Component extends DCLogic {
constructor(props) {
super(props);
this.state = { idx: 0, playing: true, liked: false, shuffle: false, repeat: false, pos: 84, sheet: '${sheet0}' };
}
componentDidMount() {
this.timer = setInterval(() => {
if (!this.state.playing) return;
const t = this.tracks()[this.state.idx];
if (this.state.pos + 1 >= t.dur) this.go(1); else this.setState({ pos: this.state.pos + 1 });
}, 1000);
}
componentWillUnmount() { clearInterval(this.timer); }
tracks() { return ${JSON.stringify(tracks)}; }
go(step) { const n = this.tracks().length; this.setState({ idx: (this.state.idx + step + n) % n, pos: 0, liked: false }); }
fmt(s) { const m = Math.floor(s / 60); const r = s % 60; return m + ':' + (r < 10 ? '0' : '') + r; }
renderVals() {
const s = this.state; const all = this.tracks(); const t = all[s.idx]; const nx = all[(s.idx + 1) % all.length];
const on = t.accent; const off = '${c.t2}';
const words = ${JSON.stringify(D.LYRICS)};
const step = t.dur / (words.length + 1);
const at = Math.min(words.length - 1, Math.max(0, Math.floor(s.pos / step) - 0));
const upcoming = [];
for (let i = 1; i < all.length; i++) { const k = (s.idx + i) % all.length; upcoming.push({ title: all[k].title, artist: all[k].artist, img: all[k].img, pick: () => this.setState({ idx: k, pos: 0, liked: false }) }); }
const isQueue = s.sheet === 'queue'; const isLyrics = s.sheet === 'lyrics';
return {
title: t.title, artist: t.artist, album: t.album, img: t.img, coverAlt: 'Album cover: ' + t.album, nextImg: nx.img, nextTitle: nx.title + ', ' + nx.artist,
accent: on, glow: t.glow, fill: ${dark ? 'on' : `'${c.t1}'`},
pct: Math.round((s.pos / t.dur) * 1000) / 10 + '%', elapsed: this.fmt(s.pos), total: this.fmt(t.dur),
playing: s.playing, paused: !s.playing, playRadius: s.playing ? '38px' : '24px',
liked: s.liked, notLiked: !s.liked, likeColor: s.liked ? on : '${c.t1}',
shuffleColor: s.shuffle ? on : off, repeatColor: s.repeat ? on : off,
lyricNow: words[at],
lines: words.map((text, i) => ({ text, color: i === at ? on : (i < at ? '${c.t3}' : '${c.t2}'), seek: () => this.setState({ pos: Math.round(step * (i + 0.05)) }) })),
upcoming, sheetOpen: s.sheet !== 'none', isQueue, isLyrics,
isQueueBg: isQueue ? '${c.s3}' : 'transparent', isQueueColor: isQueue ? '${c.t1}' : off,
isLyricsBg: isLyrics ? '${c.s3}' : 'transparent', isLyricsColor: isLyrics ? '${c.t1}' : off,
toggle: () => this.setState({ playing: !s.playing }), next: () => this.go(1), prev: () => this.go(-1),
like: () => this.setState({ liked: !s.liked }), toggleShuffle: () => this.setState({ shuffle: !s.shuffle }), toggleRepeat: () => this.setState({ repeat: !s.repeat }),
openQueue: () => this.setState({ sheet: 'queue' }), openLyrics: () => this.setState({ sheet: 'lyrics' }), closeSheet: () => this.setState({ sheet: 'none' }),
};
}
}`;
  const label = { none: 'S-30 Now Playing', queue: 'S-32 Up Next', lyrics: 'S-33 Lyrics' }[sheet0];
  artboard({ file: N[key], title: `${key === 'lightNow' ? 'S-76 Now Playing, light' : label} (${vName(v)})`, body, script, group: key === 'lightNow' ? 'states' : 'playback', variant: v, interactive: true });
}
module.exports = { foundations, home, nowPlaying, QUEUE, vName, lt, homePhone };
