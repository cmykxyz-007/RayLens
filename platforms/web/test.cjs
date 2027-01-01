const fs = require("node:fs");
// Minimal two-page fixture, generated entirely from ASCII in the test directory.
function sample(labels = ["Invoice", "Customer"], path = "dist/sample.pdf") {
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R 5 0 R] /Count 2 >>",
  ];
  for (const label of labels) {
    const content = `BT /F1 34 Tf 70 600 Td (${label}) Tj ET\n`;
    objects.push(
      `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 7 0 R >> >> /Contents ${objects.length + 2} 0 R >>`,
      `<< /Length ${content.length} >>\nstream\n${content}endstream`,
    );
  }
  objects.push("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>");
  let out = "%PDF-1.4\n",
    xref = "xref\n0 8\n0000000000 65535 f \n";
  objects.forEach((obj, i) => {
    xref += String(out.length).padStart(10, "0") + " 00000 n \n";
    out += `${i + 1} 0 obj\n${obj}\nendobj\n`;
  });
  fs.writeFileSync(
    path,
    out +
      xref +
      `trailer\n<< /Root 1 0 R /Size 8 >>\nstartxref\n${out.length}\n%%EOF\n`,
  );
}
sample();
const { chromium } = require("playwright-core"),
  assert = require("node:assert/strict");
(async () => {
  const b = await chromium.launch({
    channel:
      process.env.RAYLENS_BROWSER ||
      (process.platform === "win32" ? "msedge" : "chrome"),
  });
  try {
    let p = await b.newPage({
        offline: true,
        viewport: { width: 1280, height: 730 },
      }),
      external = [];
    p.on("request", (r) => {
      if (/^https?:/.test(r.url())) external.push(r.url());
    });
    const errors = [];
    p.on("pageerror", e => errors.push(e.message));
    p.on("console", (m) => {
      console.log(m.text().slice(0, 160));
    });
    await p.goto(require("url").pathToFileURL("dist/RayLens.html").href);
    p.setDefaultTimeout(30000);
    const find = async (q) => {
      await p.fill("#q", q);
      await p.click("#go");
      await p.waitForSelector(".hit");
    };
    await find("Busca Margen");
    assert.equal(await p.locator(".hit").count(), 1);
    assert((await p.locator(".hit").boundingBox()).x > 500);
    console.log("practice OCR PASS");
    await p.locator("#c").screenshot({ path: "dist/test.png" });
    await p.click("#clear");
    assert.equal(await p.locator(".hit").count(), 0);
    await p.setInputFiles("#file", "dist/test.png");
    await p.waitForFunction(() =>
      document.querySelector("#status").textContent.includes("Image ready"),
    );
    await find("Selling price");
    console.log("image PASS");
    await p.setInputFiles("#file", "dist/sample.pdf");
    await p.waitForFunction(
      () => document.querySelector("#page").textContent === "1 / 2",
    );
    await find("Invoice");
    await p.click("#next");
    await p.waitForFunction(
      () => document.querySelector("#page").textContent === "2 / 2",
    );
    await find("Customer");
    console.log("pdf PASS");
    await p.fill("#q", "Invoice");
    await p.click("#go");
    await p.waitForFunction(() =>
      document.querySelector("#status").textContent.startsWith("No match"),
    );
    assert.equal(await p.locator(".hit").count(), 0);
    await p.click("#prev");
    await p.waitForFunction(
      () => document.querySelector("#page").textContent === "1 / 2",
    );
    await p.click("#go");
    await p.click("#stop");
    await p.waitForTimeout(800);
    assert.equal(await p.locator(".hit").count(), 0);
    console.log("no stale highlights PASS");
    await p.click("#clear");
    await p.evaluate(
      async (data) => {
        let dt = new DataTransfer();
        dt.items.add(
          new File(
            [Uint8Array.from(atob(data), (x) => x.charCodeAt(0))],
            "clip.png",
            { type: "image/png" },
          ),
        );
        document.dispatchEvent(
          new ClipboardEvent("paste", { clipboardData: dt }),
        );
      },
      require("fs").readFileSync("dist/test.png", "base64"),
    );
    await p.waitForFunction(() =>
      document.querySelector("#status").textContent.includes("Image ready"),
    );
    await find("Cost");
    console.log("clipboard image event PASS");
    await p.click("#practice");
    await find("Margen");
    await p.fill("#q", "Cost");
    assert.equal(await p.locator(".hit").count(), 0);
    console.log("edit invalidation PASS");
    await find("Cost");
    await p.screenshot({ path: "dist/preview.png" });
    console.log(process.platform, b.version());
    assert.equal(await p.locator('#lang').count(), 1, 'language switch');
    await p.selectOption('#lang', 'es');
    assert.equal(await p.textContent('#go'), 'Resaltar');
    await p.selectOption('#lang', 'en');
    await p.click('#compare');
    await p.setInputFiles('#b-file', 'dist/sample.pdf');
    await p.waitForFunction(() => document.querySelector('#b-page').textContent === '1 / 2');
    await p.check('#b-all');
    await p.fill('#b-q', 'Customer');
    await p.click('#b-go');
    await p.waitForSelector('#b-progress:visible');
    await p.waitForSelector('#b-view .hit');
    assert.equal(await p.textContent('#b-page'), '2 / 2');
    assert.equal(await p.locator('#view .hit').count(), 1);
    await p.click('#b-clear');
    await p.click('#compare');
    console.log('language, comparison, all pages PASS');
    assert.deepEqual(errors, []);
    sample(['Invoice','Invoice'],'dist/repeated.pdf');
    await p.setInputFiles('#file','dist/repeated.pdf');
    await p.waitForFunction(()=>document.querySelector('#page').textContent==='1 / 2');
    await p.check('#all');
    await find('Invoice');
    assert.equal(await p.textContent('#count'),'1 / 2');
    await p.click('#forward');
    await p.waitForFunction(()=>document.querySelector('#page').textContent==='2 / 2');
    await p.click('#back');
    await p.waitForFunction(()=>document.querySelector('#page').textContent==='1 / 2');
    await p.click('#plus');
    assert.equal(await p.textContent('#fit'),'125%');
    const box=await p.locator('#scroll').boundingBox();
    await p.mouse.move(box.x+300,box.y+120);
    await p.mouse.down(); await p.mouse.move(box.x+100,box.y+60); await p.mouse.up();
    assert(await p.locator('#scroll').evaluate(n=>n.scrollLeft>0));
    await p.click('#fit');
    await p.click('#rotate');
    await p.waitForFunction(()=>document.querySelector('#c').width>document.querySelector('#c').height);
    assert.equal(await p.locator('.hit').count(),0);
    await p.check('#small');
    await p.waitForFunction(()=>document.querySelector('#c').width>3000);
    console.log('result navigation, zoom, pan, rotation, high resolution PASS');
    await p.evaluate(async()=>{
      const c=document.createElement('canvas'); c.width=400; c.height=120;
      const g=c.getContext('2d'); g.fillStyle='white'; g.fillRect(0,0,400,120);
      g.fillStyle='black'; g.font='12px Arial'; g.fillText('Invoice number',50,60);
      const dt=new DataTransfer(); dt.items.add(new File([await new Promise(r=>c.toBlob(r))],'tiny.png',{type:'image/png'}));
      document.querySelector('#first').dispatchEvent(new DragEvent('drop',{dataTransfer:dt,bubbles:true,cancelable:true}));
    });
    await p.waitForFunction(()=>document.querySelector('#status').textContent.includes('Image ready'));
    await p.check('#small');
    await find('Invoice');
    // Intercept only the write to avoid touching the system clipboard.
    await p.evaluate(()=>Object.defineProperty(navigator,'clipboard',{value:{writeText:async text=>{window.copied=text;}}}));
    await p.click('#copy');
    await p.waitForFunction(()=>window.copied?.includes('Invoice'));
    await p.setViewportSize({width:360,height:720});
    await p.selectOption('#lang','es');
    assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert.deepEqual(errors, []);
    console.log('drop, tiny OCR, copy payload, narrow layout PASS');
    await p.evaluate(()=>Object.defineProperty(navigator.clipboard,'writeText',{value:async()=>{throw Error('denied');}}));
    await p.click('#copy');
    await p.waitForSelector('#text:visible');
    assert(await p.locator('#text').evaluate(n=>n.value.includes('Invoice') && n.selectionEnd===n.value.length));
    await p.click('#practice');
    await p.click('#go');
    await p.click('#stop');
    assert.equal(await p.isChecked('#small'),false,'practice resets previous fine mode on Stop');
    assert.deepEqual(errors, []);
    console.log('manual copy and practice reset PASS');
    assert.deepEqual(external, []);
    console.log("offline PASS");
  } finally {
    await b.close();
  }
})();
