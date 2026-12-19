// Builds solutions/ and (with --exercises) exercises/ from NN/*.qnt.
// In the sources, lines between //S and //T are the solution, lines between //T and //E the starter.
// --exercises OVERWRITES exercises/, including a learner's work there.
import fs from 'fs';import {fileURLToPath} from 'url';process.chdir(fileURLToPath(new URL('.', import.meta.url)));
const out=fileURLToPath(new URL('../..', import.meta.url)).replace(/\/$/,'');const kinds=process.argv.includes('--exercises')?['solutions','exercises']:['solutions'];
for(const d of fs.readdirSync('.').filter(x=>/^\d\d$/.test(x)))for(const f of fs.readdirSync(d)){let m='B';const a=[],b=[];
for(const l of fs.readFileSync(d+'/'+f,'utf8').trimEnd().split('\n')){if(l=='//S')m='S';else if(l=='//T')m='T';else if(l=='//E')m='B';else{if(m!='T')a.push(l);if(m!='S')b.push(l)}}
for(const [k,x] of [['solutions',a],['exercises',b]]){if(!kinds.includes(k))continue;fs.mkdirSync(`${out}/${k}/${d}`,{recursive:true});fs.writeFileSync(`${out}/${k}/${d}/${f}`,x.join('\n')+'\n')}}
