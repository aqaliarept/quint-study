// Components: .quiz (one answer, instant feedback), .trace (step through states), light Quint highlighting.
for (const q of document.querySelectorAll('.quiz')) {
  const buttons = [...q.querySelectorAll('button')]
  for (const b of buttons) b.onclick = () => {
    for (const x of buttons) { x.disabled = true; if ('ok' in x.dataset) { x.classList.add('right'); x.append('  ✓') } }
    if (!('ok' in b.dataset)) { b.classList.add('wrong'); b.append('  ✗') }
    q.classList.add('done')
  }
}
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
    body.replaceChildren(...vars.map(v => { const c = now[v] !== old[v], r = el('tr'); r.append(el('td', '', v), el('td', [c ? 'chg' : '', isBad(v) ? 'err' : ''].join(' ').trim(), c ? `${old[v]} → ${now[v]}` : now[v])); return r }))
  }
  back.onclick = () => { i--; draw() }; next.onclick = () => { i++; draw() }; draw()
}
for (const c of document.querySelectorAll('code.language-quint')) {
  c.innerHTML = c.innerHTML.replace(/(\/\/[^\n]*)|\b(module|var|action|pure|val|def|type|run|invariant|observation|temporal|import|from|nondet|all|any|and|or|not|implies|iff|if|else|match|const)\b/g,
    (m, com, kw) => com ? `<span class="c">${com}</span>` : `<span class="k">${kw}</span>`)
}
