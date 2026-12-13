// Parse .qmltypes (QML-ish) into a compact API summary.
const fs = require('fs');
function parse(src) {
  let i = 0;
  const ws = () => { while (i < src.length) { if (/\s/.test(src[i])) i++; else if (src.startsWith('//', i)) { while (i < src.length && src[i] !== '\n') i++; } else break; } };
  function value() {
    ws();
    if (src[i] === '"') { let j = i + 1; while (src[j] !== '"') { if (src[j] === '\\') j++; j++; } const v = src.slice(i + 1, j); i = j + 1; return v; }
    if (src[i] === '[') { i++; const arr = []; ws(); while (src[i] !== ']') { arr.push(value()); ws(); if (src[i] === ',') i++; ws(); } i++; return arr; }
    if (src[i] === '{') { i++; const o = {}; ws(); while (src[i] !== '}') { const k = /[\w.]+/.exec(src.slice(i))[0]; i += k.length; ws(); i++; o[k] = value(); ws(); if (src[i] === ',') i++; ws(); } i++; return o; }
    const m = /^[^;\n\]},]+/.exec(src.slice(i)); i += m[0].length; return m[0].trim();
  }
  function obj() { // Name { ... }
    ws(); const name = /^\w+/.exec(src.slice(i))[0]; i += name.length; ws(); i++; // {
    const node = { type: name, kids: [], props: {} };
    for (;;) {
      ws(); if (src[i] === '}') { i++; break; }
      if (src[i] === ';') { i++; continue; }
      const key = /^[\w.]+/.exec(src.slice(i))[0];
      let j = i + key.length; while (/[ \t]/.test(src[j])) j++;
      if (src[j] === '{') { node.kids.push(obj()); }
      else { i = j + 1; node.props[key] = value(); }
    }
    return node;
  }
  const m = src.indexOf('Module'); i = m; return obj();
}
const out = [];
for (const f of process.argv.slice(2)) {
  const mod = parse(fs.readFileSync(f, 'utf8'));
  for (const c of mod.kids.filter(k => k.type === 'Component')) {
    const ex = c.props.exports; if (!ex || !ex.length) continue;
    const name = ex.map(e => e.replace(/ [\d.]+$/, '')).join(',');
    const P = c.kids.filter(k => k.type === 'Property').map(p => `${p.props.name}:${(p.props.type||'').replace(/^qs::[\w:]*::/,'')}${p.props.isList==='true'?'[]':''}${p.props.isReadonly==='true'?'(ro)':''}`);
    const M = c.kids.filter(k => k.type === 'Method' && !/^on[A-Z]/.test(k.props.name)).map(m => `${m.props.name}(${m.kids.filter(a=>a.type==='Parameter').map(a=>a.props.name+':'+(a.props.type||'')).join(',')})`);
    const S = c.kids.filter(k => k.type === 'Signal' && !/Changed$/.test(k.props.name)).map(m => `${m.props.name}(${m.kids.filter(a=>a.type==='Parameter').map(a=>a.props.name).join(',')})`);
    const E = c.kids.filter(k => k.type === 'Enum').map(e => `${e.props.name}{${(e.props.values||[]).join(',')}}`);
    out.push(`### ${name}  (base: ${(c.props.prototype||'').replace(/^qs::[\w:]*::/,'')}${c.props.isSingleton==='true'?', singleton':''}${c.props.isCreatable==='false'?', uncreatable':''})`);
    if (P.length) out.push('  props: ' + P.join(', '));
    if (M.length) out.push('  methods: ' + [...new Set(M)].join(', '));
    if (S.length) out.push('  signals: ' + S.join(', '));
    if (E.length) out.push('  enums: ' + E.join(' '));
  }
}
console.log(out.join('\n'));
