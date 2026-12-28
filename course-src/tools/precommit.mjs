#!/usr/bin/env node
// Pre-commit checks, run by the git hook through `mise run pre-commit` (staged files in $STAGED).
//   1. No staged file is git-ignored: an ignored file (a secret such as a token file) can only be
//      staged with `git add -f`.
//   2. A staged starter in exercises/ equals the starter built from its model in course-src/models:
//      anything else is a learner's own work, or a starter edited by hand instead of in the model.
//   3. Every staged .qnt file and lesson .md has the course layout (course-src/tools/qfmt.mjs).
import fs from 'node:fs'
import { execFileSync, spawnSync } from 'node:child_process'
import { formatText, formatMarkdown } from './qfmt.mjs'

const staged = (process.env.STAGED ?? '').split(/\s+/).filter(f => f && fs.existsSync(f))
const errors = [], learner = new Set()

// git check-ignore exits with 1 when no file is ignored, so its status is not an error here
const ignored = staged.length ? spawnSync('git', ['check-ignore', '--no-index', ...staged], { encoding: 'utf8' }).stdout.trim() : ''
for (const f of ignored.split('\n').filter(Boolean))
  errors.push(`${f} is git-ignored (a local or secret file); unstage it: git reset -q ${f}`)

// the same rule as .claude/skills/quint-course-authoring/scripts/starter.mjs
const starter = model => {
  let m = 'B'; const b = []
  for (const l of fs.readFileSync(model, 'utf8').trimEnd().split('\n')) {
    if (l === '//S') m = 'S'; else if (l === '//T') m = 'T'; else if (l === '//E') m = 'B'; else if (m !== 'S') b.push(l)
  }
  return b.join('\n') + '\n'
}
for (const f of staged.filter(f => /^exercises\/.+\.qnt$/.test(f))) {
  const model = f.replace(/^exercises\//, 'course-src/models/')
  if (fs.existsSync(model) && fs.readFileSync(f, 'utf8') !== starter(model))
  { learner.add(f); errors.push(`${f} differs from the starter built from ${model}: a learner's own work is not committed, ` +
      `and a starter changes only through its model (then run the starter script)`) }
}

for (const f of staged.filter(f => /\.(qnt|md)$/.test(f) && !learner.has(f))) {
  const t = fs.readFileSync(f, 'utf8'), n = f.endsWith('.md') ? formatMarkdown(t) : formatText(t)
  if (n !== t) errors.push(`${f} needs formatting: mise run fmt (or node course-src/tools/qfmt.mjs ${f})`)
}

// the generated files must still follow their sources; checked on the whole tree, not only staged files
try { execFileSync('node', ['course-src/tools/qfmt.mjs', '--check', 'course-src', 'solutions'], { stdio: 'inherit' }) }
catch { errors.push('course-src or solutions need formatting: mise run fmt, then rebuild the solutions') }

if (errors.length) { console.error('pre-commit:\n  ' + errors.join('\n  ')); process.exit(1) }
