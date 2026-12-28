// ```seq block -> inline SVG sequence diagram.
// Spec: {w, label, caption?, actors:[name], side?:"column heading", steps:[{from, to, text, side?, cls?}]}
// Each step is one horizontal arrow between two actors, top to bottom. `side` is a short
// note in a column on the left, for example the model's state after the step.
// cls: "bad" (red), "new" (accent). Styles come from the .fsm classes in course.css.
let n = 0
const glyph = c => /\bbad\b/.test(c || '') ? '✗ ' : /\brisk\b/.test(c || '') ? '⚠ ' : ''
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
export function seq(spec) {
  const id = 'seq' + n++, w = spec.w ?? 640, hasSide = spec.steps.some(s => s.side)
  const left = hasSide ? 170 : 20, gap = 50, top = 92
  const h = top + spec.steps.length * gap
  const span = (w - left - 20) / spec.actors.length
  const X = Object.fromEntries(spec.actors.map((a, i) => [a, left + span * (i + 0.5)]))
  let out = ''
  for (const a of spec.actors) {
    const x = X[a], bw = Math.max(96, 8.4 * a.length + 26)
    out += `<path class="life" d="M${x},44 L${x},${h - 10}"/>`
    out += `<g class="n"><rect x="${x - bw / 2}" y="10" width="${bw}" height="34" rx="8"/><text x="${x}" y="32" text-anchor="middle">${esc(a)}</text></g>`
  }
  if (hasSide && spec.side) out += `<text class="lbl head" x="10" y="${top - 26}">${esc(spec.side)}</text>`
  spec.steps.forEach((s, i) => {
    const y = top + i * gap, x1 = X[s.from], x2 = X[s.to], dir = Math.sign(x2 - x1)
    const mk = `url(#${id}-${s.cls === 'bad' ? 'b' : s.cls === 'new' ? 'n' : 'a'})`
    out += `<path class="e ${s.cls || ''}" d="M${x1 + dir * 3},${y} L${x2 - dir * 4},${y}" marker-end="${mk}"/>`
    out += `<text class="lbl ${s.cls || ''}" x="${(x1 + x2) / 2}" y="${y - 8}" text-anchor="middle">${glyph(s.cls)}${esc(s.text)}</text>`
    if (s.side) out += `<text class="lbl side" x="10" y="${y + 5}">${esc(s.side)}</text>`
  })
  const mark = k => `<marker id="${id}-${k}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path class="m${k}" d="M0,0 L10,5 L0,10 z"/></marker>`
  return `<figure class="fsm seq"><svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${esc(spec.label)}"><defs>${mark('a')}${mark('b')}${mark('n')}</defs>${out}</svg>` +
    (spec.caption ? `<figcaption>${spec.caption}</figcaption>` : '') + '</figure>'
}
