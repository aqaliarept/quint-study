// The solution and starter markers of the model sources in course-src/models.
//
//   //S
//   <solution lines>          only in solutions/
//   //T
//   //~<starter line>         only in exercises/, without the //~ prefix
//   //E
//
// The starter lines are commented out with //~ at the start of the line, so that a source is the
// valid solution model: it typechecks, and the editor shows no conflicting definitions.
// Lines outside the markers go into both files.
export const STARTER = '//~'

export function split(text) {
  let m = 'B'; const solution = [], starter = []
  for (const l of text.trimEnd().split('\n')) {
    if (l === '//S') m = 'S'
    else if (l === '//T') m = 'T'
    else if (l === '//E') m = 'B'
    else if (m === 'S') solution.push(l)
    else if (m === 'T') starter.push(l.startsWith(STARTER) ? l.slice(STARTER.length) : l)
    else { solution.push(l); starter.push(l) }
  }
  return { solution: solution.join('\n') + '\n', starter: starter.join('\n') + '\n' }
}
