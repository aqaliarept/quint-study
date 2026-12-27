// node .claude/skills/quint-course-authoring/scripts/verify-protected.cjs NN ... : compares HEAD and working copy of course-src/site/NN.md
const {execSync}=require('child_process');const fs=require('fs');
const root='/workspaces/quint-stydy';
const parts=t=>{
  const fm=t.split('\n---\n')[0];
  const fences=[];{let cur=null;for(const l of t.split('\n')){const s=l.trim();if(cur===null){if(/^```[\w-]*( [\w-]+)?$/.test(s))cur=[l];}else{cur.push(l);if(s==='```'){fences.push(cur.join('\n'));cur=null;}}}}
  const quizQ=fences.filter(f=>f.startsWith('```quiz')).map(f=>f.split('\n').filter(l=>!l.startsWith('W:')).join('\n'));
  const nonQuiz=fences.filter(f=>!f.startsWith('```quiz'));
  const gloss=[...t.matchAll(/\[\[[^\]]+\]\]/g)].map(m=>m[0]).sort();
  const links=[...t.matchAll(/\]\((http[^)]+)\)/g)].map(m=>m[1]).sort();
  const tables=t.split('\n').filter(l=>l.startsWith('|')).map(l=>l.replace(/\bI\b/g,'we'));
  const expected=t.split('\n').filter(l=>/\*\*Expected/.test(l));
  const ex=[...t.matchAll(/^:::exercise .*$/gm)].map(m=>m[0]);
  const lessonRefs=[...t.matchAll(/lessons? \d+/g)].map(m=>m[0]).sort();
  const firstI=t.split('\n').filter(l=>!l.startsWith('```')&&/(^|[^`\w])(I|my|me)\b(?!\w)/.test(l.replace(/`[^`]*`/g,''))&&!/^\s*\|/.test(l));
  return {fm,nonQuiz,quizQ,gloss,links,tables,expected,ex,lessonRefs,firstI};
};
for(const n of process.argv.slice(2)){
  const p=`course-src/site/${n}.md`;
  const old=execSync(`git -C ${root} show HEAD:${p}`).toString();const neu=fs.readFileSync(`${root}/${p}`,'utf8');
  const a=parts(old),b=parts(neu);const bad=[];
  for(const k of ['fm','nonQuiz','quizQ','gloss','links','tables','expected','ex']){
    if(JSON.stringify(a[k])!==JSON.stringify(b[k])){
      const A=new Set(a[k]),B=new Set(b[k]);
      bad.push(`${k}: removed ${JSON.stringify([...A].filter(x=>!B.has(x))).slice(0,400)} added ${JSON.stringify([...B].filter(x=>!A.has(x))).slice(0,400)}`);
    }
  }
  const lr=JSON.stringify(a.lessonRefs)!==JSON.stringify(b.lessonRefs)?` lessonRefs old=${a.lessonRefs.length} new=${b.lessonRefs.length} (${[...new Set(b.lessonRefs)].filter(x=>!a.lessonRefs.includes(x)).join(',')} new)`:'';
  console.log(`${n}: ${bad.length?'PROBLEMS\n  '+bad.join('\n  '):'protected parts unchanged'}${lr}${b.firstI.length?'\n  first person: '+b.firstI.map(l=>l.slice(0,90)).join(' | '):''}`);
}
