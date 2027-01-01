const {chromium}=require('playwright-core'),assert=require('node:assert/strict');
(async()=>{const b=await chromium.launch({channel:'chrome'});try{
 const p=await b.newPage({offline:true});p.setDefaultTimeout(6000);let net=[];
 p.on('request',r=>{if(/^https?:/.test(r.url()))net.push(r.url())});
 await p.goto(require('node:url').pathToFileURL(process.argv[2]).href);
 assert.equal(await p.locator('#desk').count(),1);
 await p.click('#desk');const f=p.locator('#recipe');await f.fill('Cost; Margen');await p.click('#previewSteps');assert.equal(await p.locator('.hit').count(),0);
 await f.fill('Other');assert(await p.isDisabled('#oneStep'));
 await f.fill('Cost; Margen');await p.click('#previewSteps');await p.click('#oneStep');await p.waitForSelector('.hit',{timeout:40000});await p.waitForFunction(()=>!document.querySelector('#oneStep').disabled);assert.equal(await p.inputValue('#q'),'Cost');await p.click('#oneStep');await p.waitForFunction(()=>document.querySelector('#proof').textContent.includes('2/2'));assert.equal(await p.inputValue('#q'),'Margen');assert(await p.isDisabled('#oneStep'));
 await p.click('#previewSteps');await p.click('#stop');assert(await p.isDisabled('#oneStep'));if(await p.isEnabled('#floatGuide')){
 const opened=b.contexts()[0].waitForEvent('page',{timeout:4500});await p.click('#floatGuide');const pop=await opened;await pop.waitForSelector('#previewSteps');await pop.click('#previewSteps');await pop.click('#oneStep');await p.waitForSelector('.hit');assert.equal(await p.inputValue('#q'),'Cost');await pop.click('#haltGuide');assert.equal(await p.locator('.hit').count(),0);console.log('PASS floating window → background viewer → stop');await pop.close();
 }else console.log('Picture-in-picture unavailable');assert.deepEqual(net,[]);console.log('PASS offline guide: no advance without approval, invalidation, two readbacks, no replay, stop');
}finally{await b.close()}})();