// Build an offline reader from the same trusted desktop checkout as the local gateway.
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import { mkdir, writeFile } from "node:fs/promises";
import { createHash } from "node:crypto";
const here = fileURLToPath(new URL(".", import.meta.url));
const root = fileURLToPath(new URL("../../open-mente/apps/web/", import.meta.url));
const desktop = createRequire(root + "package.json");
const { build } = await import(desktop.resolve("vite"));
const { output } = (
  await build({
    root,
    configFile: false,
    envDir: false,
    publicDir: false,
    resolve: {
      alias: [
        { find: "@desktop", replacement: root + "src" },
        { find: /^react(-dom)?(\/.*)?$/, replacement: root + "node_modules/react$1$2" },
        { find: "./PluginWidget.tsx", replacement: here + "OfflineWidget.tsx" },
      ],
    },
    define: { "process.env.NODE_ENV": '"production"' },
    build: {
      write: false,
      target: "es2022",
      cssCodeSplit: false,
      lib: { entry: here + "Library.tsx", formats: ["iife"], name: "MobileReader" },
    },
  })
)[0];
const js = output.find((x) => x.type === "chunk").code.replace(/<\/script/gi, "<\\/script");
// Both simulator engines support WOFF2. Omit duplicate legacy KaTeX font encodings.
const css = output
  .find((x) => x.fileName.endsWith(".css"))
  .source.replace(/format\("woff2"\),[^}]+?format\("truetype"\)/g, 'format("woff2")');
const hash = createHash("sha256").update(js).digest("base64");
const policy = `default-src 'none'; script-src 'sha256-${hash}'; style-src 'unsafe-inline'; font-src data:; img-src data:; base-uri 'none'; form-action 'none'`;
const html = `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="Content-Security-Policy" content="${policy}"><style>${css}</style><body><main id="app" data-source="__LOCAL_SOURCE__">Opening lessons…</main><script>${js}</script></body></html>`;
await mkdir(here + "build", { recursive: true });
await writeFile(here + "build/Reader.html", html);
