// Builds solutions/ and (with --exercises) exercises/ from NN/*.qnt.
// The markers (//S, //T, //E, and //~ before each starter line) are described in course-src/tools/markers.mjs.
// --exercises OVERWRITES exercises/, including a learner's work there.
import fs from 'fs'; import { fileURLToPath } from 'url'; import { split } from '../tools/markers.mjs'
process.chdir(fileURLToPath(new URL('.', import.meta.url)))
const out = fileURLToPath(new URL('../..', import.meta.url)).replace(/\/$/, ''), kinds = process.argv.includes('--exercises') ? ['solutions', 'exercises'] : ['solutions']
for (const d of fs.readdirSync('.').filter(x => /^\d\d$/.test(x))) for (const f of fs.readdirSync(d)) {
  const { solution, starter } = split(fs.readFileSync(d + '/' + f, 'utf8'))
  for (const [k, x] of [['solutions', solution], ['exercises', starter]]) {
    if (!kinds.includes(k)) continue
    fs.mkdirSync(`${out}/${k}/${d}`, { recursive: true }); fs.writeFileSync(`${out}/${k}/${d}/${f}`, x)
  }
}
