# RayLens

Find a printed label in a screenshot or PDF without uploading the document. RayLens highlights matches on a local copy. It does not click, submit forms or control another application.

| Choose a viewer | What you get | Validation |
| --- | --- | --- |
| [macOS](#macos) | Native Swift app and local image lookup CLI | Apple Silicon, macOS 15+; window picker still needs manual validation |
| [Browser](#browser) | One offline HTML file with English and Spanish OCR | Tested in Chrome on macOS. Windows 11 with Edge is a pilot, not yet verified on Windows. |

![Browser practice quote with Cost highlighted](docs/web.png)

## Beta 4

The [offline browser prerelease](https://github.com/cmykxyz-007/RayLens/releases/tag/v0.1.0-beta.4) includes bilingual controls, optional all-page PDF search, result navigation, rotate, zoom, OCR copy and a comparison view. Extract all and open START.html. [Guide](integrations/desk) can review labels one at a time in a floating panel where supported. It controls only the viewer. Copy sends text to the system clipboard.

Separate source experiments: the Mac companion annotates repeated snapshots of one user-selected window in its own preview. Test only with fictional content. Stop ends updates. Try `next page: Find Margen` in a practice PDF; review the page change before approving. Live window capture needs manual validation. The [optional image assistant](integrations/assistant) is a separate CLI requiring a trusted local vision model; real inference is unverified. It is not included in the offline viewer.

## Try it

This is a source distribution. Build one viewer below. Open **Practice**, leave **Margen** in the search box, then choose **Review** on Mac or **Highlight** in the browser. Check the orange outline against the original. Try `Selling price` in the browser or `Find Cost` on Mac. Search uses the printed words on the current page, not translation.

### macOS

Use an Apple Silicon Mac with the macOS 15 SDK or newer, Swift command line tools and Python 3. From the repository root:

```sh
cd platforms/macos
bash build.sh
open RayLens.app
```

The build ad-hoc signs a local app and runs the smoke tests. It is not a notarized download. Run `bash smoke.sh` to retest. For PDFs, review `next page` or `página anterior`, then choose **Apply once** within 30 seconds. Only the viewer changes.

![Native viewer locating Margen on a fictional quote](docs/mac.png)

### Browser

Use current Node.js 22+ and npm. The install downloads dependencies; opening the built viewer requires no server, account or internet connection.

```sh
cd platforms/web
npm ci --ignore-scripts --no-audit --no-fund
npm run build
npm test
```

Open `dist/RayLens.html` locally, not `template.html`. Tests launch installed Chrome (Edge on Windows) with networking disabled. Set `RAYLENS_BROWSER` to `chrome` or `msedge` to select the installed channel. A PDF.js fake-worker warning is expected when PDFs render in the page rather than a separate worker. Keep the license and notices with any build.

## Safety and scope

Use trusted files. Never capture credentials, payment screens or restricted records. Clipboard history and screenshot tools may retain copies. OCR can miss a match or highlight the wrong row. Verify before relying on results. Stop discards pending highlights; it may not end computation immediately. Close the viewer when done.

- [Walkthrough and platform checks](docs/guide.md) · [Optional assistant guide](integrations/hermes-agent/raylens/SKILL.md)
- [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changes](CHANGELOG.md)

Only source, build inputs, documentation and synthetic examples belong here. Generated apps, private configuration, document collections and account data are excluded.

## License

Original RayLens code, documentation, practice material and screenshots are licensed under [Apache License 2.0](LICENSE). Credit: RayLens contributors. External packages and language data retain their own licenses. See [third-party notices](THIRD-PARTY.md).
