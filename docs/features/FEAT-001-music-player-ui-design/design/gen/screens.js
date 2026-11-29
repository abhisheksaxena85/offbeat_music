const core = require('./s_core');
const sh = require('./s_shared');
const st = require('./s_studio');
const { DARK, LIGHT } = require('./kit');
// only: 'main' = foundations only, 'A' = foundations + Acoustic, 'all' = everything
function build(only) {
  core.foundations();
  const vs = only === 'main' ? [] : only === 'A' ? ['A'] : ['A', 'B'];
  // the mode question belongs to both modes, so it is built once, and only when both are
  if (vs.length === 2) sh.chooseMode();
  for (const v of vs) {
    const B = v === 'B';
    // first run
    sh.launch(v); sh.welcome(v); sh.access(v); if (B) { st.taste(); st.signin(); }
    // main destinations
    core.home(v); sh.search(v); sh.results(v); sh.library(v); if (B) { st.studio(); st.you(); }
    // collections
    sh.album(v); sh.playlist(v); sh.artist(v); if (B) { st.genre(); st.folders(); st.downloads(); st.history(); }
    // playback
    core.nowPlaying(v, 'none'); sh.dockStates(v); core.nowPlaying(v, 'queue', DARK, 'upnext'); core.nowPlaying(v, 'lyrics', DARK, 'lyrics');
    sh.trackOptions(v); sh.addToPlaylist(v); sh.sleepTimer(v); if (B) { st.output(); st.share(); st.visualizer(); st.car(); }
    // sound tools
    if (B) { st.equalizer(); st.playback(); st.smart(); st.tags(); st.info(); }
    // personal
    sh.settings(v); if (B) { st.appearance(); st.stats(); st.editPlaylist(); } else sh.newPlaylistSheet(v);
    // system surfaces and states
    sh.lockScreen(v); sh.widget(v); sh.emptyLibrary(v); sh.noResults(v); sh.offline(v); if (B) st.selectMode();
    core.home(v, LIGHT, 'lightHome'); core.nowPlaying(v, 'none', LIGHT, 'lightNow');
  }
}
module.exports = { build };
