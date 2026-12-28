// ```fsm block -> inline SVG state diagram.
// Spec: {w, h, label, nodes:[{id, x, y, text, sub?, init?, cls?}], edges:[{from, to, text?, cls?, bend?, loop?, lx?, ly?}]}
// text: \n splits a label into lines. cls: node "new" | "bad"; edge "bad" (red), "new" (accent), "risk" (red, dashed).
let n = 0
const glyph = c => /\bbad\b/.test(c || '') ? '✗ ' : /\brisk\b/.test(c || '') ? '⚠ ' : ''
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
export function fsm(spec) {
  const id = 'fsm' + n++, N = {}
  for (const v of spec.nodes) { v.w = Math.max(84, 8.4 * Math.max(v.text.length, (v.sub || '').length) + 26); v.h = v.sub ? 46 : 34; N[v.id] = v }
  const clip = (v, dx, dy) => { const t = Math.min(v.w / 2 / Math.abs(dx || 1e-9), v.h / 2 / Math.abs(dy || 1e-9)); return [v.x + dx * t, v.y + dy * t] }
  let edges = '', labels = '', nodes = ''
  for (const e of spec.edges) {
    const a = N[e.from], b = N[e.to], cls = 'e ' + (e.cls || ''), mk = `url(#${id}-${e.cls === 'bad' || e.cls === 'risk' ? 'b' : e.cls === 'new' ? 'n' : 'a'})`
    let d, lx, ly
    if (e.loop) {
      const x0 = a.x - 18, x1 = a.x + 18, y = a.y - a.h / 2
      d = `M${x0},${y} C${x0 - 26},${y - 52} ${x1 + 26},${y - 52} ${x1},${y}`; lx = a.x; ly = y - 46
    } else {
      const mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2, dx = b.x - a.x, dy = b.y - a.y, L = Math.hypot(dx, dy), bend = e.bend || 0
      const cx = mx - dy / L * bend, cy = my + dx / L * bend
      const [sx, sy] = clip(a, cx - a.x, cy - a.y), [tx, ty] = clip(b, cx - b.x, cy - b.y)
      d = `M${sx.toFixed(1)},${sy.toFixed(1)} Q${cx.toFixed(1)},${cy.toFixed(1)} ${tx.toFixed(1)},${ty.toFixed(1)}`
      lx = (sx + 2 * cx + tx) / 4; ly = (sy + 2 * cy + ty) / 4 - 6
    }
    edges += `<path class="${cls}" d="${d}" marker-end="${mk}"/>`
    if (e.text) { const L = e.text.split('\n'), X = (lx + (e.lx || 0)).toFixed(1), Y = ly + (e.ly || 0) - (L.length - 1) * 15; labels += `<text class="lbl ${e.cls || ''}" x="${X}" y="${Y.toFixed(1)}" text-anchor="middle">` + L.map((s, k) => `<tspan x="${X}" dy="${k ? 15 : 0}">${k ? '' : glyph(e.cls)}${esc(s)}</tspan>`).join('') + '</text>' }
  }
  for (const v of spec.nodes) {
    if (v.init) edges += `<path class="e" d="M${v.x - v.w / 2 - 30},${v.y} L${v.x - v.w / 2 - 2},${v.y}" marker-end="url(#${id}-a)"/>`
    nodes += `<g class="n ${v.cls || ''}"><rect x="${v.x - v.w / 2}" y="${v.y - v.h / 2}" width="${v.w}" height="${v.h}" rx="8"/>` +
      (/\b(new|bad)\b/.test(v.cls || '') ? `<rect class="inner" x="${v.x - v.w / 2 + 3.5}" y="${v.y - v.h / 2 + 3.5}" width="${v.w - 7}" height="${v.h - 7}" rx="5"/>` : '') +
      (/\bbad\b/.test(v.cls || '') ? `<text class="badge" x="${v.x + v.w / 2 - 2}" y="${v.y - v.h / 2 + 4}" text-anchor="middle">✗</text>` : '') +
      `<text x="${v.x}" y="${v.y + (v.sub ? -4 : 5)}" text-anchor="middle">${esc(v.text)}</text>` +
      (v.sub ? `<text class="sub" x="${v.x}" y="${v.y + 14}" text-anchor="middle">${esc(v.sub)}</text>` : '') + '</g>'
  }
  const mark = k => `<marker id="${id}-${k}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path class="m${k}" d="M0,0 L10,5 L0,10 z"/></marker>`
  return `<figure class="fsm"><svg viewBox="0 0 ${spec.w} ${spec.h}" role="img" aria-label="${esc(spec.label)}"><defs>${mark('a')}${mark('b')}${mark('n')}</defs>${edges}${nodes}${labels}</svg>` +
    (spec.caption ? `<figcaption>${spec.caption}</figcaption>` : '') + '</figure>'
}
