// Derives the "data tone" of an accent: same hue, OKLCH lightness 0.69, chroma at least 0.11.
// Chart marks use this tone so filled areas sit inside the dataviz lightness band and never read as grey.
const lin = (c) => { c /= 255; return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4; };
const gam = (c) => { const v = c <= 0.0031308 ? 12.92 * c : 1.055 * c ** (1 / 2.4) - 0.055; return Math.round(Math.min(1, Math.max(0, v)) * 255); };
function toOklch(hex) { const h = hex.replace('#', ''); const [r, g, b] = [0, 2, 4].map((i) => lin(parseInt(h.slice(i, i + 2), 16)));
  const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
  return { L, C: Math.hypot(A, B), H: Math.atan2(B, A) }; }
function fromOklch({ L, C, H }) { const A = C * Math.cos(H), B = C * Math.sin(H);
  const l = (L + 0.3963377774 * A + 0.2158037573 * B) ** 3, m = (L - 0.1055613458 * A - 0.0638541728 * B) ** 3, s = (L - 0.0894841775 * A - 1.291485548 * B) ** 3;
  const r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, b = -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s;
  return '#' + [r, g, b].map((x) => gam(x).toString(16).padStart(2, '0')).join('').toUpperCase(); }
const dataTone = (hex, L = 0.69) => { const o = toOklch(hex); return fromOklch({ L, C: Math.max(o.C, 0.11), H: o.H }); };
module.exports = { dataTone, toOklch };
if (require.main === module) { const { ALBUMS } = require('./data'); console.log(ALBUMS.map((a) => `${a.id} ${a.accent} -> ${dataTone(a.accent)}`).join('\n')); }
