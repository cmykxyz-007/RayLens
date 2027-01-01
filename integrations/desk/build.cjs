const fs=require('node:fs'),path=require('node:path');
const base=fs.readFileSync(process.argv[2],'utf8');
const panel=fs.readFileSync(path.join(__dirname,'desk.html'),'utf8');
if(!base.includes('</html>')||base.includes('id="recipe"'))throw Error('Unexpected viewer');
fs.writeFileSync(process.argv[3],base.replace('</html>',()=>panel+'\n</html>'),{flag:'wx'});
