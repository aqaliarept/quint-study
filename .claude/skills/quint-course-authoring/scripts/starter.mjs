// node .claude/skills/quint-course-authoring/scripts/starter.mjs NN/file.qnt [--force-mine]  (run from the repo root)
// Writes the starter exercises/NN/file.qnt from course-src/models/NN/file.qnt: drops //S..//T solution lines, keeps the
// //T..//E starter lines without their //~ prefix (see course-src/tools/markers.mjs).
// Refuses to overwrite unless --force-mine. Use --force-mine ONLY after: git diff --quiet HEAD -- exercises/NN/file.qnt
import fs from 'fs'
import { split } from '../../../../course-src/tools/markers.mjs'
const f = process.argv[2], out = 'exercises/' + f
if (fs.existsSync(out) && !process.argv.includes('--force-mine')) { console.error('exists ' + out); process.exit(1) }
fs.mkdirSync('exercises/' + f.split('/')[0], { recursive: true }); fs.writeFileSync(out, split(fs.readFileSync('course-src/models/' + f, 'utf8')).starter); console.log('wrote ' + out)
