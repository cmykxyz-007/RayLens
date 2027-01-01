# Third-party components

The source tree uses the package lock to fetch dependencies at build time. Original licenses still apply. The offline HTML embeds the following:

- [PDF.js](https://github.com/mozilla/pdf.js), Mozilla Foundation and contributors (Apache-2.0).
- [Tesseract.js](https://github.com/naptha/tesseract.js) and [Tesseract.js Core](https://github.com/naptha/tesseract.js-core) (Apache-2.0). The build modifies the pinned worker to pass language codes, not inline model bytes, to the initializer. Its minified license notices are appended to the generated THIRD-PARTY.txt. The WebAssembly build includes [Tesseract](https://github.com/tesseract-ocr/tesseract) and [Leptonica](https://github.com/DanBloomberg/leptonica/blob/master/leptonica-license.txt).
- English and Spanish [Tesseract language data](https://github.com/tesseract-ocr/tessdata_best) (Apache-2.0), via the `@tesseract.js-data` npm packages (MIT metadata, Balearica and jeromewu). The JS package wrappers are not bundled.

Playwright Core (Apache-2.0) is for tests only. macOS uses system frameworks and does not bundle them. This repository distributes source, not the generated binaries or models. Before redistributing a generated build, include LICENSE, THIRD-PARTY.txt, and any additional notices required by embedded libraries and models. Do not relicense dependencies as RayLens code.

Design reference: [Freefall v0.3.2](https://github.com/walidboulanouar/freefall/tree/v0.3.2) informed the distinction between pointing and acting. No Freefall code is bundled.
