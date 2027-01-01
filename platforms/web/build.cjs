// Build a self-contained viewer. No CDN or runtime language downloads.
const fs = require("node:fs"),
  zlib = require("node:zlib"),
  assert = require("node:assert/strict");
const read = (p) => fs.readFileSync("node_modules/" + p);
const files = {
  lib: "tesseract.js/dist/tesseract.min.js",
  wk: "tesseract.js/dist/worker.min.js",
  core: "tesseract.js-core/tesseract-core-lstm.wasm.js",
  pdf: "pdfjs-dist/build/pdf.min.mjs",
  pw: "pdfjs-dist/build/pdf.worker.min.mjs",
  eng: "@tesseract.js-data/eng/4.0.0_best_int/eng.traineddata.gz",
  spa: "@tesseract.js-data/spa/4.0.0_best_int/spa.traineddata.gz",
};
const data = {};
for (const [name, path] of Object.entries(files)) {
  let buf = read(path);
  if (name === "wk") {
    // Tesseract.js 6.0.1 uses the bytes as a language name for inline models.
    const before = 't?t:t.data})).join("+")',
      source = buf.toString();
    assert.equal(
      source.split(before).length,
      2,
      "Check inline language handling before upgrading",
    );
    buf = Buffer.from(
      "/* RayLens modification: pass language codes, not bytes, to initialization */\n" +
        source.replace(before, 't?t:t.code})).join("+")'),
    );
  }
  data[name] = zlib.gzipSync(buf).toString("base64");
}
const template = fs.readFileSync("template.html", "utf8");
assert.equal(template.split("ASSETS").length, 2);
fs.mkdirSync("dist", { recursive: true });
fs.writeFileSync(
  "dist/RayLens.html",
  template.replace("ASSETS", () => JSON.stringify(data)),
);
let notes = fs.readFileSync("../../THIRD-PARTY.md", "utf8");
for (const path of [
  "pdfjs-dist/LICENSE",
  "tesseract.js/LICENSE.md",
  "tesseract.js-core/LICENSE",
  "tesseract.js/dist/tesseract.min.js.LICENSE.txt",
  "tesseract.js/dist/worker.min.js.LICENSE.txt",
])
  notes += "\n\n" + path + "\n" + read(path);
fs.writeFileSync("dist/THIRD-PARTY.txt", notes);
fs.copyFileSync("../../LICENSE", "dist/LICENSE");
