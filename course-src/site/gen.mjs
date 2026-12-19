// Generates index.html, lessons/ and reference/ from NN.md and refN.md. Run: npm install && node gen.mjs
import fs from 'fs';import {fileURLToPath} from 'url';process.chdir(fileURLToPath(new URL('.', import.meta.url)));import {marked} from 'marked';import {fsm} from './fsm.mjs';import {seq} from './seq.mjs';
const R=fileURLToPath(new URL('../../', import.meta.url)),esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
const inl=s=>marked.parseInline(s);
const parse=f=>{const t=fs.readFileSync(f,'utf8'),i=t.indexOf('\n---\n');const m={};for(const l of t.slice(0,i).split('\n')){const k=l.indexOf(': ');m[l.slice(0,k)]=l.slice(k+2)}return{...m,body:t.slice(i+5)}};
const blocks=[];
const hold=h=>{blocks.push(h);return `\n\n<div data-b="${blocks.length-1}"></div>\n\n`};
function body(md){
 md=md.replace(/```quiz\n([\s\S]*?)```/g,(_,q)=>{const L=q.trim().split('\n');let o='<div class="quiz">';for(const l of L){const c=l[0],x=inl(l.slice(l[1]===':'?3:2));o+=c==='Q'?`<p><strong>${x}</strong></p>`:c==='W'?`<p class="why" role="status">${x}</p>`:`<button type="button"${c==='*'?' data-ok':''}>${x}</button>`}return hold(o+'</div>')});
 md=md.replace(/```seq\n([\s\S]*?)```/g,(_,j)=>{const s=JSON.parse(j);if(s.caption)s.caption=inl(s.caption);return hold(seq(s))});
 md=md.replace(/```fsm\n([\s\S]*?)```/g,(_,j)=>{const s=JSON.parse(j);if(s.caption)s.caption=inl(s.caption);return hold(fsm(s))});
 md=md.replace(/```trace\n([\s\S]*?)```/g,(_,j)=>{JSON.parse(j);return hold(`<div class="trace"><script type="application/json">${j.trim()}</script></div>`)});
 md=md.replace(/:::note (.*)\n([\s\S]*?)\n:::/g,(_,t,b)=>hold(`<aside class="callout"><p class="callout-title">${inl(t)}</p>${marked.parse(b)}</aside>`));
 md=md.replace(/:::exercise (\S+) (.*)\n([\s\S]*?)\n:::/g,(_,n,t,b)=>hold(`<section class="exercise"><h3>Exercise ${n}: ${t}</h3>${marked.parse(b)}</section>`));
 let h=marked.parse(md);while(/<div data-b="\d+"><\/div>/.test(h))h=h.replace(/<div data-b="(\d+)"><\/div>/g,(_,i)=>blocks[i]);return h.replace(/<table>/g,'<div class="scroll"><table>').replace(/<\/table>/g,'</table></div>')}
const page=(title,inner)=>`<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
<link rel="stylesheet" href="../assets/course.css">
</head>
<body>
<main>
${inner}
</main>
<script src="../assets/course.js"></script>
</body>
</html>
`;
const TOTAL=25;const N=fs.readdirSync(new URL('.',import.meta.url)).filter(f=>/^\d\d\.md$/.test(f)).map(f=>f.slice(0,2)).sort(),P=N.map(n=>({n:+n,...parse(n+'.md')}));const fn=p=>`00${String(p.n).padStart(2,'0')}-${p.slug}.html`;
fs.mkdirSync(R+'lessons',{recursive:true});fs.mkdirSync(R+'reference',{recursive:true});
P.forEach((p,i)=>{const a=P[i-1],b=P[i+1];fs.writeFileSync(R+'lessons/'+fn(p),page(p.title,`<p class="kicker"><a href="../index.html">Learn Quint by example</a> · Lesson ${p.n} of ${TOTAL}</p>
<h1>${p.title}</h1>
<p><em>After this lesson you can ${p.win}</em></p>
${body(p.body)}
<h2>Read next</h2>
<p>${inl(p.source)}</p>
<p>Stuck, or curious why something works the way it does? Ask your teacher: describe the problem in Claude Code, and paste the counterexample if you have one.</p>
<nav>${a?`<a href="${fn(a)}">← ${a.title}</a>`:'<span></span>'}<a href="../reference/quint-cheatsheet.html">Cheat sheet</a><a href="../reference/protocol-patterns.html">Protocol patterns</a>${b?`<a href="${fn(b)}">${b.title} →</a>`:'<span></span>'}</nav>`))});
for(const [f,o] of [['ref1.md','quint-cheatsheet'],['ref2.md','protocol-patterns'],['ref3.md','design-review']]){const p=parse(f);fs.writeFileSync(R+`reference/${o}.html`,page(p.title,`<p class="kicker"><a href="../index.html">Learn Quint by example</a> · Reference</p><h1>${p.title}</h1>${body(p.body)}`))}
const parts={1:'Quint basics',5:'Network calls and faults',8:'Leadership, locks and model checking',17:'The full protocol and recovery',21:'Idempotency, leaderless designs and the capstone'};let idx='',open=false;
let cur=0;for(const p of P){const k=Math.max(...Object.keys(parts).map(Number).filter(k=>k<=p.n));if(k!==cur){cur=k;idx+=(open?'</ol>':'')+`<h2>${parts[k]}</h2><ol class="course" start="${p.n}">`;open=true}idx+=`<li value="${p.n}"><a href="lessons/${fn(p)}">${p.title}</a><br><span>${p.win[0].toUpperCase()+p.win.slice(1)}</span></li>`}
fs.writeFileSync(R+'index.html',page('Learn Quint by example',`<p class="kicker">A course in ${TOTAL} short lessons</p><h1>Learn Quint by example</h1>
<p>Quint is a language for describing how a system changes, plus tools that search every way it can go wrong. This course teaches it on real-world problems: messages that get lost, machines that freeze and come back, locks that vanish, databases that forget a commit. Some lessons teach Quint itself on small models. The others each add one real failure and model it with what you already know. Every lesson has exercises you check yourself.</p>
<p>The examples build on each other. By the last lesson you will have designed and checked a complex system on your own: a cloud provisioning protocol that creates every resource exactly once, with leader election, fencing, durable locks, uncertain outcomes and recovery.</p>
<h2>How to work</h2><p>Read a lesson, predict, then do its exercises in <code>exercises/</code>. Check yourself from the course folder:</p>
<pre><code>./check 1.1      one exercise
./check 1        a whole lesson</code></pre>
<p>Leave a day between lessons when you can; each one quizzes you on earlier material. Worked answers are in <code>solutions/</code>, best opened after your own attempt.</p>
${idx}</ol><h2>Reference</h2><p><a href="reference/quint-cheatsheet.html">Quint cheat sheet</a> · <a href="reference/protocol-patterns.html">Provisioning protocol patterns</a> · <a href="reference/design-review.html">Design review checklist</a></p>`).replaceAll('../assets','assets'));
