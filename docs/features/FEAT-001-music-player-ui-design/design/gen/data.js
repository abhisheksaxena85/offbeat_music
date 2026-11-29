// Fictional catalogue used across every artboard. No real artists, albums or artwork.
const ALBUMS = [
  { id: 'lowtide',   title: 'Low Tide Radio',            artist: 'Mira Solanke',            year: 2025, a: '#0F4C5C', b: '#F2D0A4', accent: '#F2C9A0', glow: '#0E2A30', deep: '#7A4A12', p: 'sun' },
  { id: 'lanterns',  title: 'Paper Lanterns',            artist: 'The Slow Tuesdays',       year: 2024, a: '#E4572E', b: '#F7EBD5', accent: '#FF9F85', glow: '#3A1A10', deep: '#A8371A', p: 'dots' },
  { id: 'nightbus',  title: 'Night Bus to Nowhere',      artist: 'Juno Varela',             year: 2026, a: '#2B3FD6', b: '#FFB8D1', accent: '#AEB8FF', glow: '#141A45', deep: '#2B3FD6', p: 'diag' },
  { id: 'summer',    title: 'Second Summer',             artist: 'Brass Monsoon',           year: 2023, a: '#E3A72F', b: '#1D2A5B', accent: '#F2C14E', glow: '#3A2B0E', deep: '#7A5A00', p: 'halves' },
  { id: 'kitchen',   title: 'Kitchen Dancing',           artist: 'Asha & The Offbeats',     year: 2025, a: '#1F5B3A', b: '#F6E27F', accent: '#A8DDB5', glow: '#10281B', deep: '#1F5B3A', p: 'checker' },
  { id: 'sunlight',  title: 'Borrowed Sunlight',         artist: 'Halden Reyes',            year: 2022, a: '#5B2A6E', b: '#A7D8F5', accent: '#A7D8F5', glow: '#2A1533', deep: '#5B2A6E', p: 'arcs' },
  { id: 'halfblue',  title: 'Half Past Blue',            artist: 'Tomás Ferreira Quintet',  year: 2021, a: '#14213D', b: '#FCA311', accent: '#FFC56B', glow: '#101A30', deep: '#8A5200', p: 'bars' },
  { id: 'velvet',    title: 'Velvet Static',             artist: 'Riya Fontaine',           year: 2026, a: '#6B1E2E', b: '#F3B6B6', accent: '#F5B5BC', glow: '#33111A', deep: '#8E2A3F', p: 'waves' },
  { id: 'tinroof',   title: 'Tin Roof Rain',             artist: 'Little Ember Choir',      year: 2024, a: '#3A4A54', b: '#BEE9D7', accent: '#BEE9D7', glow: '#1A2227', deep: '#2E5A4B', p: 'rain' },
  { id: 'smallhours',title: 'Small Hours',               artist: 'Okonkwo Bell',            year: 2025, a: '#1A1A1A', b: '#C7B6FF', accent: '#C7B6FF', glow: '#1F1A33', deep: '#5540B8', p: 'crescent' },
  { id: 'marine',    title: 'Marine Drive, 2 a.m.',      artist: 'Kavya Meridian',          year: 2026, a: '#0B3954', b: '#FF8C7A', accent: '#FFA99B', glow: '#0A2233', deep: '#B03A2A', p: 'horizon' },
  { id: 'postcards', title: 'Postcards from the B-Side', artist: 'Cassette Uncle',          year: 2020, a: '#5C6B2E', b: '#F1E3C0', accent: '#DCD78A', glow: '#23280F', deep: '#5C6B2E', p: 'steps' },
];
const MIXES = [
  { id: 'mix-monday', title: 'Monday, gently',     by: 'Made for you',  a: '#F3B6B6', b: '#14213D', p: 'arcs',     count: 24, len: '1 hr 32 min' },
  { id: 'mix-rain',   title: 'Rain on the window', by: 'Made for you',  a: '#BEE9D7', b: '#0F4C5C', p: 'rain',     count: 30, len: '1 hr 58 min' },
  { id: 'mix-late',   title: 'Late shift',         by: 'Made for you',  a: '#C7B6FF', b: '#1A1A1A', p: 'bars',     count: 40, len: '2 hr 41 min' },
  { id: 'mix-drive',  title: 'Long drive',         by: 'You',           a: '#FCA311', b: '#5B2A6E', p: 'diag',     count: 58, len: '3 hr 49 min' },
  { id: 'mix-radio',  title: 'Offbeat Radio',      by: 'Made for you',  a: '#F6E27F', b: '#E4572E', p: 'checker',  count: 50, len: '3 hr 12 min' },
  { id: 'liked',      title: 'Liked songs',        by: 'You',           a: '#F2C14E', b: '#1B1505', p: 'heart',    count: 212, len: '13 hr 20 min' },
];
const ARTISTS = [
  { id: 'art-mira',  name: 'Mira Solanke',       a: '#F2D0A4', b: '#0F4C5C' },
  { id: 'art-juno',  name: 'Juno Varela',        a: '#FFB8D1', b: '#2B3FD6' },
  { id: 'art-brass', name: 'Brass Monsoon',      a: '#1D2A5B', b: '#E3A72F' },
  { id: 'art-asha',  name: 'Asha & The Offbeats',a: '#F6E27F', b: '#1F5B3A' },
  { id: 'art-riya',  name: 'Riya Fontaine',      a: '#F3B6B6', b: '#6B1E2E' },
  { id: 'art-kavya', name: 'Kavya Meridian',     a: '#FF8C7A', b: '#0B3954' },
];
// Tracks: [title, albumId, duration]
const TRACKS = [
  ['Salt in the Wiring', 'lowtide', '3:42'], ['Low Tide Radio', 'lowtide', '4:05'], ['Harbour Lights, Off', 'lowtide', '3:18'],
  ['Gulls Over the Car Park', 'lowtide', '2:57'], ['Shipping Forecast', 'lowtide', '4:31'], ['Borrowed Jacket', 'lowtide', '3:26'],
  ['Pier Song', 'lowtide', '3:49'], ['Slack Water', 'lowtide', '5:02'],
  ['Paper Lanterns', 'lanterns', '3:33'], ['Night Bus to Nowhere', 'nightbus', '4:12'], ['Second Summer', 'summer', '3:01'],
  ['Kitchen Dancing', 'kitchen', '2:48'], ['Borrowed Sunlight', 'sunlight', '4:44'], ['Half Past Blue', 'halfblue', '6:10'],
  ['Velvet Static', 'velvet', '3:55'], ['Tin Roof Rain', 'tinroof', '3:20'], ['Small Hours', 'smallhours', '4:38'],
  ['Marine Drive, 2 a.m.', 'marine', '3:47'], ['Chai at Midnight', 'marine', '3:12'], ['Windowseat', 'nightbus', '2:59'],
  ['Loose Change', 'postcards', '3:24'], ['Goodnight, Rooftop', 'velvet', '4:02'],
].map(([title, album, dur]) => ({ title, album, dur }));
// Original placeholder lyric written for this mock-up.
const LYRICS = [
  'Streetlight hums a single note', 'I count the beats between', 'Your voice is static on the line', 'A station in between',
  'Salt in the wiring, rust in the tune', 'We keep on dialling for the moon', 'Low tide radio, play it slow',
  'Let the quiet say what we both know', 'Harbour lights go one by one', 'The night is long, the song is done',
];
const album = (id) => ALBUMS.find((x) => x.id === id);
const track = (title) => { const t = TRACKS.find((x) => x.title === title); return { ...t, al: album(t.album), artist: album(t.album).artist }; };
module.exports = { ALBUMS, MIXES, ARTISTS, TRACKS, LYRICS, album, track };
