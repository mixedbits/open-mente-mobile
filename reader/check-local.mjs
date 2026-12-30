// Optional private-machine test. Only aggregate counts leave the test process.
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
const { chromium, webkit } = createRequire(
  new URL("../../open-mente/apps/web/package.json", import.meta.url),
)("playwright-core");
async function check(engine) {
  const browser = await engine.launch();
  try {
    const template = readFileSync(new URL("build/Reader.html", import.meta.url), "utf8");
    const path = fileURLToPath(
      new URL("../../open-mente/packages/gateway/scripts/local-mobile.ts", import.meta.url),
    );
    const binding = execFileSync(process.execPath, [path, "--bind"], { stdio: ["ignore", "pipe", "ignore"] });
    const source = execFileSync(process.execPath, [path], {
      input: binding,
      stdio: ["pipe", "pipe", "ignore"],
      maxBuffer: 1048576,
    });
    const count = JSON.parse(source.toString()).lessons.length;
    const page = await browser.newPage({ viewport: { width: 375, height: 740 }, offline: true });
    const stats = { opened: 0, math: 0, tables: 0, overflows: 0, errors: 0, requests: 0 };
    page.on("pageerror", () => stats.errors++);
    page.on("request", (req) => {
      if (/^https?:/.test(req.url())) stats.requests++;
    });
    page.setDefaultTimeout(6000);
    await page.setContent(template.replace("__LOCAL_SOURCE__", source.toString("base64")));
    await page.locator(".card").first().waitFor();
    if ((await page.locator(".card").count()) !== count) throw new Error();
    for (let i = 0; i < count; i++) {
      await page
        .locator(".card")
        .nth(i)
        .evaluate((b) => b.click());
      await page.locator("article .lesson").waitFor();
      const [math, tables, wide] = await page.evaluate(() => [
        document.querySelectorAll(".katex").length,
        document.querySelectorAll("table").length,
        Number(document.documentElement.scrollWidth > innerWidth + 1),
      ]);
      stats.math += math;
      stats.tables += tables;
      stats.overflows += wide;
      stats.opened++;
      await page
        .locator("nav button")
        .first()
        .evaluate((b) => b.click());
      await page.locator(".card").first().waitFor();
    }
    console.log(engine.name(), stats);
    if (stats.errors || stats.requests || stats.overflows) process.exitCode = 1;
  } finally {
    await browser.close();
  }
}
if (process.env.OM_LOCAL_CARD !== "lessons") process.exit(1);
for (const engine of [chromium, webkit]) {
  try {
    await check(engine);
  } catch {
    console.error(engine.name(), "Reader validation failed");
    process.exitCode = 1;
  }
}
