// Components: .quiz (one answer, instant feedback), .trace (step through states), light Quint highlighting.
for (const q of document.querySelectorAll('.quiz')) {
  const buttons = [...q.querySelectorAll('button')]
  for (const b of buttons) b.onclick = () => {
    for (const x of buttons) { x.disabled = true; if ('ok' in x.dataset) { x.classList.add('right'); x.append('  ✓') } }
    if (!('ok' in b.dataset)) { b.classList.add('wrong'); b.append('  ✗') }
    q.classList.add('done')
  }
}
const codes = JSON.parse(document.getElementById('quiz-code')?.textContent ?? '{}')
let panel = null, opener = null
const hl = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/(\/\/[^\n]*)|\b(module|var|action|pure|val|def|type|run|invariant|observation|temporal|import|from|nondet|all|any|and|or|not|implies|iff|if|else|match|const|export)\b/g,
  (m, com, kw) => com ? `<span class="c">${com}</span>` : `<span class="k">${kw}</span>`)
const closePanel = () => { if (!panel) return; panel.remove(); panel = null; if (opener) { opener.textContent = 'Show code'; opener.setAttribute('aria-expanded', 'false'); opener = null } }
for (const b of document.querySelectorAll('.quiz .qcode')) b.onclick = () => {
  const same = opener === b; closePanel(); if (same) return
  panel = document.createElement('aside'); panel.className = 'codepanel'; panel.setAttribute('aria-label', 'Code for the question')
  panel.innerHTML = `<div class="head"><span>Code for the question: ${b.dataset.title}</span><button type="button">Close</button></div><pre><code>${hl(codes[b.dataset.code])}</code></pre>`
  panel.querySelector('button').onclick = closePanel; document.body.append(panel)
  opener = b; b.textContent = 'Hide code'; b.setAttribute('aria-expanded', 'true')
}
document.addEventListener('keydown', e => { if (e.key === 'Escape') closePanel() })
for (const t of document.querySelectorAll('.trace')) {
  const steps = JSON.parse(t.querySelector('script').textContent), vars = Object.keys(steps[0].s)
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text !== undefined) e.textContent = text; return e }
  let i = 0
  const bar = el('div', 'bar'), where = el('span'), back = el('button', '', 'Back'), next = el('button', '', 'Next')
  const act = el('p', 'act'), table = el('table'), body = el('tbody'), note = el('p', 'note')
  where.setAttribute('aria-live', 'polite'); bar.append(where, back, next); table.append(body); t.append(bar, act, table, note)
  const full = k => Object.assign({}, ...steps.slice(0, k + 1).map(x => x.s))
  const draw = () => {
    const now = full(i), old = i ? full(i - 1) : now
    where.textContent = `State ${i} of ${steps.length - 1}`; act.textContent = steps[i].a; note.textContent = steps[i].n ?? ''
    t.classList.toggle('bad', !!steps[i].bad); back.disabled = i === 0; next.disabled = i === steps.length - 1
    const bad = steps[i].bad, isBad = v => Array.isArray(bad) ? bad.includes(v) : !!bad && now[v] !== old[v] // bad: true marks every change, a list marks only those fields
    body.replaceChildren(...vars.map(v => { const c = now[v] !== old[v], r = el('tr', c ? 'changed' : ''); r.append(el('td', '', v), el('td', [c ? 'chg' : '', isBad(v) ? 'err' : ''].join(' ').trim(), c ? `${old[v]} → ${now[v]}` : now[v])); return r }))
  }
  back.onclick = () => { i--; draw() }; next.onclick = () => { i++; draw() }; draw()
}
for (const c of document.querySelectorAll('code.language-quint')) {
  c.innerHTML = c.innerHTML.replace(/(\/\/[^\n]*)|\b(module|var|action|pure|val|def|type|run|invariant|observation|temporal|import|from|nondet|all|any|and|or|not|implies|iff|if|else|match|const)\b/g,
    (m, com, kw) => com ? `<span class="c">${com}</span>` : `<span class="k">${kw}</span>`)
}
// A Copy button on every code block.
const copyText = async s => {
  try { await navigator.clipboard.writeText(s) } catch {
    const a = document.createElement('textarea'); a.value = s; a.style.position = 'fixed'; a.style.opacity = '0'
    document.body.append(a); a.select(); document.execCommand('copy'); a.remove()
  }
}
const addCopy = pre => {
  const box = document.createElement('div'); box.className = 'codebox'; pre.replaceWith(box); box.append(pre)
  const b = document.createElement('button'); b.type = 'button'; b.className = 'copy'; b.textContent = 'Copy'; b.setAttribute('aria-label', 'Copy code')
  b.onclick = async () => { await copyText(pre.textContent.replace(/\n$/, '')); b.textContent = 'Copied'; setTimeout(() => { b.textContent = 'Copy' }, 1500) }
  box.append(b)
}
for (const pre of document.querySelectorAll('pre')) addCopy(pre)
new MutationObserver(ms => { for (const m of ms) for (const n of m.addedNodes) if (n.nodeType === 1) for (const pre of n.querySelectorAll('pre')) if (!pre.parentElement.classList.contains('codebox')) addCopy(pre) }).observe(document.body, { childList: true })
