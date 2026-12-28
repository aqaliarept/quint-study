#!/usr/bin/env node
// Course formatter for Quint files (the layout of course-src/models/07/faults.qnt).
//   node course-src/tools/qfmt.mjs [--check] PATH...   (.qnt files; in .md files only ```quint blocks)
// Rules:
//   1. `all { ... }` and `any { ... }` with two or more items: every item on its own line, guards
//      and assignments alike, each with a trailing comma. Nested blocks follow the same rule.
//   2. A record literal with two or more fields that is assigned (`x' = { a: 1, b: 2 }`), or is a
//      field value inside one, gets one field per line. One-field records stay on one line.
//   4. A record type with two or more fields (`type T = {..}`, `var x: {..}`): one field per line.
//   3. Inside a multi-line block or record, a line holding several items is split the same way.
// Everything else is left as written. With --check it changes nothing and lists the files
// that need formatting (exit code 1).
import fs from 'node:fs'
import path from 'node:path'

const OPEN = '({[', CLOSE = ')}]'

// Split `s` at top-level commas, respecting brackets and strings (an open bracket stays in the last part).
function splitTop(s) {
  const out = []; let depth = 0, cur = '', str = false
  for (let i = 0; i < s.length; i++) {
    const ch = s[i]
    if (str) { cur += ch; if (ch === '"' && s[i - 1] !== '\\') str = false; continue }
    if (ch === '"') { str = true; cur += ch; continue }
    if (OPEN.includes(ch)) depth++
    if (CLOSE.includes(ch)) depth--
    if (ch === ',' && depth === 0) { out.push(cur.trim()); cur = ''; continue }
    cur += ch
  }
  if (cur.trim()) out.push(cur.trim())
  return out
}
function matching(s, i) {
  let depth = 0, str = false
  for (let j = i; j < s.length; j++) {
    const ch = s[j]
    if (str) { if (ch === '"' && s[j - 1] !== '\\') str = false; continue }
    if (ch === '"') { str = true; continue }
    if (OPEN.includes(ch)) depth++
    if (CLOSE.includes(ch) && --depth === 0) return j
  }
  return -1
}
function splitComment(line) {
  let str = false
  for (let i = 0; i < line.length - 1; i++) {
    if (line[i] === '"' && line[i - 1] !== '\\') str = !str
    if (!str && line[i] === '/' && line[i + 1] === '/') return [line.slice(0, i).trimEnd(), line.slice(i)]
  }
  return [line, '']
}
const isField = x => /^([A-Za-z_]\w*\s*:(?!:)|\.\.\.)/.test(x)
const isRecord = inner => { const it = splitTop(inner); return it.length >= 2 && it.every(isField) }

// Expand every one-line `all {..}` / `any {..}` with 2+ items, and an assigned multi-field record.
function expand(item, ind) {
  item = item.trim()
  const m = item.match(/^([A-Za-z_]\w*'\s*=\s*)(\{[\s\S]*\})$/)
  if (m && matching(m[2], 0) === m[2].length - 1 && isRecord(m[2].slice(1, -1))) return m[1] + record(m[2], ind)
  const re = /\b(all|any)\s*\{/g; let r
  while ((r = re.exec(item))) {
    const b = item.indexOf('{', r.index), e = matching(item, b)
    if (e < 0) return item
    const parts = splitTop(item.slice(b + 1, e))
    if (parts.length < 2) continue
    const body = parts.map(p => ind + '  ' + expand(p, ind + '  ') + ',').join('\n')
    return item.slice(0, b) + '{\n' + body + '\n' + ind + '}' + expandRest(item.slice(e + 1), ind)
  }
  return item
}
const expandRest = (rest, ind) => /\b(all|any)\s*\{/.test(rest) ? expand(rest, ind) : rest
function record(v, ind) {
  const fields = splitTop(v.slice(1, -1)).map(f => {
    const m = f.match(/^([A-Za-z_]\w*\s*:\s*)([\s\S]*)$/), val = m && m[2].trim()
    const inner = m && val.startsWith('{') && matching(val, 0) === val.length - 1 && isRecord(val.slice(1, -1))
    return ind + '  ' + (m ? m[1] + (inner ? record(val, ind + '  ') : expand(val, ind + '  ')) : f) + ','
  })
  return '{\n' + fields.join('\n') + '\n' + ind + '}'
}

// Context of each line: the kind of the innermost open bracket at its start.
function scan(code, stack) {
  let str = false
  for (let i = 0; i < code.length; i++) {
    const ch = code[i]
    if (str) { if (ch === '"' && code[i - 1] !== '\\') str = false; continue }
    if (ch === '"') { str = true; continue }
    if (ch === '{') stack.push(/\b(all|any)\s*$/.test(code.slice(0, i)) ? 'block' : /(=|:|\(|,)\s*$/.test(code.slice(0, i)) || i === code.trimStart().length - code.length ? 'rec' : 'other')
    else if (ch === '(' || ch === '[') stack.push('other')
    else if (CLOSE.includes(ch)) stack.pop()
  }
}

// A model source holds the solution between //S and //T, and the starter between //T and //E with
// each line commented out by //~ (course-src/tools/markers.mjs). The starter lines are formatted as
// code too, in the bracket context that the solution lines start in.
export function formatText(text) {
  const main = [], mode = { m: 'B', atS: [], starter: [] }
  return text.split('\n').map(line => {
    if (line === '//S') { mode.m = 'S'; mode.atS = [...main]; return line }
    if (line === '//T') { mode.m = 'T'; mode.starter = [...mode.atS]; return line }
    if (line === '//E') { mode.m = 'B'; return line }
    if (mode.m === 'T' && line.startsWith('//~'))
      return formatLine(line.slice(3), mode.starter).split('\n').map(l => '//~' + l).join('\n')
    return formatLine(line, main)
  }).join('\n')
}

function formatLine(line, stack) {
  {
    const [code, comment] = splitComment(line)
    const ctx = stack[stack.length - 1]
    scan(code, stack)
    const ind = code.match(/^\s*/)[0], body = code.trim()
    if (!body || body.startsWith('//')) return line
    // rule 4: a record type with two or more fields (`type T = { a: A, b: B }`, `var x: { ... }`)
    const t = body.match(/^((?:type\s+\w+(?:\[[^\]]*\])?\s*=|var\s+\w+\s*:)[^{]*)(\{.*\})$/)
    if (t && matching(t[2], 0) === t[2].length - 1 && isRecord(t[2].slice(1, -1)))
      return (comment ? ind + comment + "\n" : "") + ind + t[1] + record(t[2], ind)
    let parts = [body]
    if (ctx === 'block' || ctx === 'rec') {
      const p = splitTop(body.replace(/,$/, ''))
      if (p.length >= 2 && (ctx === 'block' || p.every(isField))) parts = p
    }
    const comma = /,$/.test(body)
    const out = parts.map((p, i) => {
      const last = i === parts.length - 1
      const raw = last ? (comma ? p.replace(/,$/, '') : p) : p
      return ind + expand(raw, ind) + (last ? (comma ? ',' : '') : ',')
    })
    if (out.length === 1 && out[0] === code) return line
    if (comment) { if (out.length > 1 || out[0] !== ind + body.replace(/,$/, '') + (comma ? ',' : '')) out.unshift(ind + comment); else out[0] += ' ' + comment }
    return out.join('\n')
  }
}

// Markdown: only the code of ```quint and ```qnt blocks.
export const formatMarkdown = t => t.replace(/(^```(?:quint|qnt)[^\n]*\n)([\s\S]*?)(^```)/gm, (_, a, b, c) => a + formatText(b) + c)

const files = []
const walk = p => fs.statSync(p).isDirectory() ? fs.readdirSync(p).forEach(f => walk(path.join(p, f))) : /\.(qnt|md)$/.test(p) && !p.includes('node_modules') && files.push(p)
const args = process.argv.slice(2), check = args.includes('--check')
if (import.meta.url === `file://${process.argv[1]}`) {
  args.filter(a => !a.startsWith('--')).forEach(walk)
  let bad = 0
  for (const f of files) {
    const t = fs.readFileSync(f, 'utf8'), n = f.endsWith('.md') ? formatMarkdown(t) : formatText(t)
    if (n === t) continue
    bad++
    if (check) console.log('needs formatting: ' + f)
    else { fs.writeFileSync(f, n); console.log('formatted: ' + f) }
  }
  if (check && bad) process.exit(1)
}
