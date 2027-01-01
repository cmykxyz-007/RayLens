# Optional floating guide

From `platforms/web` after the normal build, run:

    node ../../integrations/desk/build.cjs dist/RayLens.html dist/Guided.html
    NODE_PATH="$PWD/node_modules" node ../../integrations/desk/test.cjs dist/Guided.html

The builder creates a new file and never overwrites one. Open the guided file directly in a modern Chromium browser. On the practice page choose **Guide**, then **Float** if supported. Type `Cost; Selling price; Margen`, review the sequence, then press Find once for each label. Compare the counter with the page. Reuse the sequence by reviewing again. No workflow or page is saved. Each review lasts 30 seconds. Stop discards the sequence and clears the marks. Use the docked panel if the browser does not support a floating document window.

The floating panel controls only the originating viewer, even when that viewer is in the background. It cannot click a match, send a message, run a shell, or interact with another application. OCR matches are evidence to inspect, not permission to act. Use synthetic files only.
