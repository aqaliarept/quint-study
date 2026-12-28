// ```map block -> inline SVG map of the parts of the system and what each part holds.
// Spec: {w, h, label, caption?, parts:[{id, x, y, name, role?, holds?:[item], cls?}],
//        links:[{from, to, text?, cls?, off?, lx?, ly?, both?}]}
// x, y: centre of the part's box. item: a string such as "phase"; a leading "+" marks it
// as new in this lesson (accent colour), a leading "-" as gone (struck through).
// cls: part "new" | "skip" (dashed, grey); link "new" | "bad" | "skip".
// off: shifts a link sideways, so that two links between the same parts do not overlap.
let n = 0
const glyph = c => /\bbad\b/.test(c || '') ? '✗ ' : /\brisk\b/.test(c || '') ? '⚠ ' : ''
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
export function map(spec) {
  const id = 'map' + n++, P = {}
  for (const p of spec.parts) {
    p.items = (p.holds || []).map(h => h[0] === '+' ? { t: h.slice(1), cls: 'new' } : h[0] === '-' ? { t: h.slice(1), cls: 'gone' } : { t: h, cls: '' })
    const longest = Math.max(p.name.length * 8.6, (p.role || '').length * 7.2, ...p.items.map(i => i.t.length * 8.4))
    p.w = Math.max(130, longest + 28)
    p.h = 32 + (p.role ? 18 : 0) + (p.items.length ? p.items.length * 19 + 10 : 0)
    P[p.id] = p
  }
  const clip = (p, dx, dy) => { const t = Math.min(p.w / 2 / Math.abs(dx || 1e-9), p.h / 2 / Math.abs(dy || 1e-9)); return [p.x + dx * t, p.y + dy * t] }
  let links = '', labels = '', parts = ''
  for (const l of spec.links || []) {
    const a = P[l.from], b = P[l.to], dx = b.x - a.x, dy = b.y - a.y, L = Math.hypot(dx, dy)
    const ox = -dy / L * (l.off || 0), oy = dx / L * (l.off || 0)
    const A = { ...a, x: a.x + ox, y: a.y + oy }, B = { ...b, x: b.x + ox, y: b.y + oy }
    const [sx, sy] = clip(A, dx, dy), [tx, ty] = clip(B, -dx, -dy)
    const k = l.cls === 'bad' ? 'b' : l.cls === 'new' ? 'n' : 'a'
    links += `<path class="e ${l.cls || ''}" d="M${sx.toFixed(1)},${sy.toFixed(1)} L${tx.toFixed(1)},${ty.toFixed(1)}" marker-end="url(#${id}-${k})"${l.both ? ` marker-start="url(#${id}-${k})"` : ''}/>`
    if (l.text) {
      // a mostly vertical link gets its label beside the line, on the side of its offset
      const side = Math.abs(dx) < Math.abs(dy), right = -dy * (l.off || 0) >= 0
      const lines = l.text.split('\n'), X = ((sx + tx) / 2 + (side ? (right ? 7 : -7) : 0) + (l.lx || 0)).toFixed(1)
      const Y = (sy + ty) / 2 + (side ? 4 : -7) + (l.ly || 0) - (lines.length - 1) * (side ? 7.5 : 15)
      labels += `<text class="lbl ${l.cls || ''}" x="${X}" y="${Y.toFixed(1)}" text-anchor="${side ? (right ? 'start' : 'end') : 'middle'}">` + lines.map((s, i) => `<tspan x="${X}" dy="${i ? 15 : 0}">${i ? '' : glyph(l.cls)}${esc(s)}</tspan>`).join('') + '</text>'
    }
  }
  for (const p of spec.parts) {
    const x0 = p.x - p.w / 2, y0 = p.y - p.h / 2
    let y = y0 + 21, body = `<text class="name" x="${p.x}" y="${y}" text-anchor="middle">${esc(p.name)}</text>`
    if (p.role) { y += 17; body += `<text class="sub" x="${p.x}" y="${y}" text-anchor="middle">${esc(p.role)}</text>` }
    if (p.items.length) {
      y += 8; body += `<path class="sep" d="M${x0 + 8},${y} L${x0 + p.w - 8},${y}"/>`
      for (const i of p.items) { y += 19; body += `<text class="item ${i.cls}" x="${x0 + 14}" y="${y - 4}">${i.cls === 'new' ? '+ ' : ''}${esc(i.t)}</text>` }
    }
    parts += `<g class="n part ${p.cls || ''}"><rect x="${x0}" y="${y0}" width="${p.w}" height="${p.h}" rx="8"/>${/\bnew\b/.test(p.cls || "") ? `<rect class="inner" x="${x0 + 3.5}" y="${y0 + 3.5}" width="${p.w - 7}" height="${p.h - 7}" rx="5"/>` : ""}${body}</g>`
  }
  const mark = k => `<marker id="${id}-${k}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path class="m${k}" d="M0,0 L10,5 L0,10 z"/></marker>`
  return `<figure class="fsm map"><svg viewBox="0 0 ${spec.w} ${spec.h}" role="img" aria-label="${esc(spec.label)}"><defs>${mark('a')}${mark('b')}${mark('n')}</defs>${links}${parts}${labels}</svg>` +
    (spec.caption ? `<figcaption>${spec.caption}</figcaption>` : '') + '</figure>'
}
