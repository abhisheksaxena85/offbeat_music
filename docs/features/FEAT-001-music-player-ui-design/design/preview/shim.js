// Local stand-in for the canvas runtime (support.js). Used ONLY to preview artboards offline; never published.
(function () {
  class DCLogic {
    constructor(props) { this.props = props || {}; this.state = this.state || {}; }
    setState(p) { Object.assign(this.state, typeof p === 'function' ? p(this.state) : p); this.__render && this.__render(); }
    forceUpdate() { this.__render && this.__render(); }
  }
  window.DCLogic = DCLogic;
  const WHOLE = /^\s*\{\{\s*([^}]+?)\s*\}\}\s*$/;
  const lookup = (p, scope) => {
    if (p === 'true') return true; if (p === 'false') return false; if (/^-?\d+(\.\d+)?$/.test(p)) return +p;
    let v = scope; for (const k of p.split('.')) { if (v == null || !(k in Object(v))) { console.warn('DC-UNRESOLVED ' + p); return undefined; } v = v[k]; } return v;
  };
  const interp = (s, scope) => s.replace(/\{\{\s*([^}]+?)\s*\}\}/g, (_, p) => { const v = lookup(p, scope); return v == null ? '' : v; });
  function build(node, scope, out) {
    if (node.nodeType === 3) { out.appendChild(document.createTextNode(interp(node.nodeValue, scope))); return; }
    if (node.nodeType !== 1) return;
    const tag = node.tagName.toLowerCase();
    if (tag === 'helmet') { if (!window.__helmet) { window.__helmet = 1; for (const k of [...node.children]) document.head.appendChild(k.cloneNode(true)); } return; }
    if (tag === 'sc-if') { const m = WHOLE.exec(node.getAttribute('value') || ''); if (m ? lookup(m[1], scope) : false) for (const k of node.childNodes) build(k, scope, out); return; }
    if (tag === 'sc-for') { const m = WHOLE.exec(node.getAttribute('list') || ''); const as = node.getAttribute('as') || 'item'; const list = (m && lookup(m[1], scope)) || []; list.forEach((it, i) => { const s2 = Object.assign(Object.create(scope), { [as]: it, $index: i }); for (const k of node.childNodes) build(k, s2, out); }); return; }
    const el = document.createElementNS(node.namespaceURI, node.tagName.toLowerCase() === node.tagName ? node.tagName : node.localName);
    for (const a of node.attributes) {
      const m = WHOLE.exec(a.value);
      if (m) { const v = lookup(m[1], scope); if (/^on[A-Z]/.test(a.name) || /^on[a-z]/.test(a.name)) { if (typeof v === 'function') el.addEventListener(a.name.slice(2).toLowerCase(), v); } else if (v !== false && v != null) el.setAttribute(a.name, v === true ? '' : String(v)); }
      else el.setAttribute(a.name, a.value.includes('{{') ? interp(a.value, scope) : a.value);
    }
    for (const k of node.childNodes) build(k, scope, el);
    out.appendChild(el);
  }
  window.addEventListener('DOMContentLoaded', () => {
    const root = document.querySelector('x-dc'); const sc = document.querySelector('script[data-dc-script]');
    const tpl = root.cloneNode(true); const defs = JSON.parse(sc.getAttribute('data-props') || '{}'); const props = {};
    for (const k in defs) if (k[0] !== '$' && defs[k] && 'default' in defs[k]) props[k] = defs[k].default;
    let Component; try { Component = new Function('DCLogic', sc.textContent + '\nreturn Component;')(DCLogic); } catch (e) { console.error('DC-SCRIPT ' + e.message); return; }
    const inst = new Component(props); inst.props = props; inst.state = inst.state || {};
    inst.__render = () => { let vals; try { vals = inst.renderVals(); } catch (e) { console.error('DC-RENDER ' + e.message); return; } const frag = document.createDocumentFragment(); for (const k of tpl.childNodes) build(k, vals, frag); root.replaceChildren(frag); };
    root.style.display = 'block'; inst.__render(); if (inst.componentDidMount) inst.componentDidMount();
  });
})();
