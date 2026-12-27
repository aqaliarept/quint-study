// node .claude/skills/quint-course-authoring/scripts/starter.mjs NN/file.qnt [--force-mine]  (run from the repo root)
// Writes the starter exercises/NN/file.qnt from course-src/models/NN/file.qnt: drops //S..//T solution lines, keeps //T..//E starter lines.
// Refuses to overwrite unless --force-mine. Use --force-mine ONLY after: git diff --quiet HEAD -- exercises/NN/file.qnt
import fs from 'fs'
const f = process.argv[2], out = 'exercises/' + f
if (fs.existsSync(out) && !process.argv.includes('--force-mine')) { console.error('exists ' + out); process.exit(1) }
let m = 'B'; const b = []
for (const l of fs.readFileSync('course-src/models/' + f, 'utf8').trimEnd().split('\n')) { if (l == '//S') m = 'S'; else if (l == '//T') m = 'T'; else if (l == '//E') m = 'B'; else if (m != 'S') b.push(l) }
fs.mkdirSync('exercises/' + f.split('/')[0], { recursive: true }); fs.writeFileSync(out, b.join('\n') + '\n'); console.log('wrote ' + out)
