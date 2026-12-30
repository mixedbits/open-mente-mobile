import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import assert from "node:assert/strict";
const { chromium, webkit } = createRequire(
  new URL("../../open-mente/apps/web/package.json", import.meta.url),
)("playwright-core");
const template = readFileSync(new URL("build/Reader.html", import.meta.url), "utf8");
const lesson = {
  title: "A matrix $x^2$",
  intro: "A **worked** example.\n\n$$\\frac{1}{2}$$",
  sections: [
    {
      heading: "Try this",
      body: "<script>window.injected=true</script>\n\n| A | B |\n| --- | --- |\n| 1 | 2 |\n\n```figure\nillustration\nellipse metal [50,50,20]\n```",
    },
  ],
  workedExamples: [],
  keyIdeas: ["One"],
  commonMistakes: [],
  cards: [{ front: "Front", back: "Back" }],
  questions: [],
};
const data = Buffer.from(
  JSON.stringify({ version: 1, lessons: [{ course: "Algebra", group: 0, status: "active", lesson }] }),
).toString("base64");
for (const engine of [chromium, webkit]) {
  const browser = await engine.launch();
  try {
    const page = await browser.newPage({ viewport: { width: 390, height: 720 }, offline: true });
    page.setDefaultTimeout(7000);
    page.on("pageerror", (e) => console.error(e.message.slice(0, 140)));
    page.on("console", (m) => {
      if (m.type() === "error") console.error(m.text().slice(0, 140));
    });
    await page.setContent(template.replace("__LOCAL_SOURCE__", data));
    await page.locator(".card").click();
    await page.locator(".katex-display").waitFor();
    await page.locator("table").waitFor();
    assert.ok(
      await page.evaluate(async () => {
        await document.fonts.ready;
        return Array.from(document.fonts).some((f) => f.family.includes("KaTeX") && f.status === "loaded");
      }),
    );
    await page.locator("figure svg").first().waitFor();
    await page.getByRole("button", { name: "Expand" }).click();
    await page.getByRole("dialog").waitFor();
    await page.getByRole("button", { name: "Close" }).click();
    await page.getByRole("dialog").waitFor({ state: "hidden" });
    assert.equal((await page.locator(".katex math").count()) > 0, true);
    assert.equal(await page.evaluate(() => window.injected), undefined);
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    await page.locator("summary").click();
    await page.getByText("Back", { exact: true }).waitFor();
    await page.getByRole("button", { name: "Contents" }).click();
    await page.locator(".toc button:focus").waitFor();
    await page.keyboard.press("Escape");
    await page.locator("nav button[aria-expanded=false]:focus").waitFor();
    await page.keyboard.press("Enter");
    await page.locator(".toc button").last().click();
    await page.waitForFunction(() => window.scrollY > 0);
    await page.locator("nav button").first().click();
    await page.locator(".card:focus").waitFor();
    await page.keyboard.press("Enter");
    await page.waitForFunction(() => window.scrollY > 0);
    await page.locator("nav button").first().click();
    await page.locator(".card").waitFor();
    const multi = {
      version: 1,
      lessons: [
        { course: "Algebra", group: 0, status: "active", lesson },
        {
          course: "Functions",
          group: 1,
          status: "active",
          step: "check",
          lesson: {
            ...lesson,
            title: "Domain and range",
            questions: ["Which expression is defined?"],
            sections: Array.from({ length: 5 }, (_, i) => ({
              heading: "Part " + i,
              body: "Some examples. ".repeat(32),
            })),
          },
        },
      ],
    };
    const next = await browser.newPage({
      viewport: { width: 375, height: 710 },
      offline: true,
      colorScheme: "dark",
    });
    next.setDefaultTimeout(6000);
    await next.setContent(
      template.replace("__LOCAL_SOURCE__", Buffer.from(JSON.stringify(multi)).toString("base64")),
    );
    await next.getByRole("searchbox").fill("no match");
    await next.getByText("No lessons match your search.").waitFor();
    await next.getByRole("searchbox").fill("domain");
    await next.getByRole("combobox").selectOption("1");
    assert.equal(await next.locator(".card").count(), 1);
    await next.getByText("Review questions", { exact: false }).click();
    await next.waitForFunction(() => {
      const target = document.getElementById("questions")?.getBoundingClientRect();
      return target && target.top > 0 && target.top < innerHeight && scrollY > 0;
    });
    await next.getByText("Contents", { exact: true }).click();
    await next.getByText("Overview", { exact: true }).click();
    await next.waitForFunction(() => window.scrollY < 100);
    await next.getByRole("button", { name: /My classes/ }).click();
    assert.equal(await next.getByRole("searchbox").inputValue(), "domain");
    assert.equal(await next.getByRole("combobox").inputValue(), "1");
    console.log(engine.name(), "passed");
  } finally {
    await browser.close();
  }
}
