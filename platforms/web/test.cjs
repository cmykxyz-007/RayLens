const fs = require("node:fs");
// Minimal two-page fixture, generated entirely from ASCII in the test directory.
function sample() {
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R 5 0 R] /Count 2 >>",
  ];
  for (const label of ["Invoice", "Customer"]) {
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
    "dist/sample.pdf",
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
    p.on("pageerror", (e) => console.log(e.stack?.slice(0, 330)));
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
    assert.deepEqual(external, []);
    console.log("offline PASS");
  } finally {
    await b.close();
  }
})();
