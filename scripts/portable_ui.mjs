// Use the running portable app the way a person would, through its window:
//   node portable_ui.mjs <debugging port> <state file> <screenshot folder>
//
// The first run looks at a photo, makes changes and downloads a feature. The
// next runs, on "another computer", expect all of it to still be there.
// Started by smoke_portable.ps1, which opens the app on photos from Tiberias.
import assert from "node:assert/strict";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { chromium } from "playwright-core";

const [port, stateFile, shots] = process.argv.slice(2);
const ALBUM = "On the SSD";
const PHOTOS = 5;

const browser = await chromium.connectOverCDP(`http://127.0.0.1:${port}`);
const page = browser.contexts()[0].pages()[0];
page.setDefaultTimeout(30_000);

const go = (path) => page.locator(`nav a[href="#${path}"]`).click();
const step = (text) => console.log(`  ${text}`);
const loaded = (selector, width) =>
  page.waitForFunction(
    ([selector, width]) =>
      [...document.querySelectorAll(selector)].filter((img) => img.complete && img.naturalWidth >= width).length,
    [selector, width],
  );
const theme = () => page.evaluate(() => document.documentElement.getAttribute("data-theme"));
const favourite = page.getByRole("button", { name: "Favourite", exact: true });
const intro = page.getByRole("button", { name: "Later", exact: true });

async function timeline() {
  await go("/timeline");
  await page.waitForFunction(
    (count) => document.querySelectorAll('a.cell[href^="#/photo?id="]').length === count,
    PHOTOS,
  );
  await page.waitForFunction(
    (count) => [...document.querySelectorAll("a.cell img")].filter((img) => img.complete && img.naturalWidth > 0).length === count,
    PHOTOS,
  );
  step(`${PHOTOS} photos with thumbnails in the timeline`);
}

async function openPhoto(href) {
  await page.locator(`a.cell[href="${href}"]`).click();
  await loaded("img", 1200);
  step("a photo opens at full size");
}

async function firstRun() {
  await intro.click();
  await timeline();

  const photo = await page.locator("a.cell").first().getAttribute("href");
  await openPhoto(photo);
  await favourite.click();
  await page.locator('button[aria-label="Favourite"][aria-pressed="true"]').waitFor();
  await page.getByRole("button", { name: "Back", exact: true }).click();
  step("marked a favourite");

  await go("/albums");
  await page.getByRole("button", { name: "New album" }).first().click();
  await page.getByPlaceholder("Album name").fill(ALBUM);
  await page.getByRole("button", { name: "Create", exact: true }).click();
  await go("/albums");
  await page.locator("a.card", { hasText: ALBUM }).waitFor();
  step("made an album");

  await go("/settings");
  await page.locator('select:has(option[value="light"])').first().selectOption("light");
  await page.waitForFunction(() => document.documentElement.getAttribute("data-theme") === "light");
  step("changed the theme");

  await go("/map");
  const places = page.getByRole("button", { name: "Enable offline place names" });
  await places.click();
  await places.waitFor({ state: "hidden", timeout: 120_000 });
  await page.locator('section[aria-label="Enable offline place names"]').waitFor({ state: "hidden", timeout: 120_000 });
  step("downloaded offline place names");

  writeFileSync(stateFile, JSON.stringify({ photo }));
}

async function laterRun() {
  const { photo } = JSON.parse(readFileSync(stateFile, "utf8"));
  await timeline();
  assert.equal(await intro.count(), 0, "the first-run question is asked again");
  assert.equal(await theme(), "light", "the theme is forgotten");
  step("the theme is remembered, the first-run question isn't asked again");

  await openPhoto(photo);
  await page.locator('button[aria-label="Favourite"][aria-pressed="true"]').waitFor();
  await page.getByRole("button", { name: "Back", exact: true }).click();
  step("the favourite is still there");

  // The names of Israel's towns are downloaded after a scan, and the photos
  // are named again when they arrive.
  const place = page.locator("aside.meta .where");
  let named = "";
  for (const until = Date.now() + 120_000; named !== "Tiberias, Israel"; ) {
    assert.ok(Date.now() < until, `the photo from Tiberias is named: ${named}`);
    await page.locator(`a.cell[href="${photo}"]`).click();
    const info = page.getByRole("button", { name: "Info", exact: true });
    if ((await info.getAttribute("aria-pressed")) !== "true") await info.click();
    named = (await place.innerText({ timeout: 5000 }).catch(() => "")).trim();
    await page.getByRole("button", { name: "Back", exact: true }).click();
    if (named !== "Tiberias, Israel") await page.waitForTimeout(2000);
  }
  step("a photo from Tiberias says so");

  await go("/albums");
  await page.locator("a.card", { hasText: ALBUM }).waitFor();
  step("the album is still there");

  await go("/settings");
  await page.locator('select:has(option[value="light"])').first().waitFor();
  assert.equal(await page.getByRole("button", { name: "Keep on this computer" }).count(), 0, "it offers to put thumbnails on the computer");
  step("thumbnails stay on the drive");
}

try {
  await (existsSync(stateFile) ? laterRun() : firstRun());
} catch (error) {
  await page.screenshot({ path: join(shots, `failed-${port}.png`) }).catch(() => {});
  console.error(`At ${page.url()}\n${await page.locator("body").innerText().catch(() => "")}`);
  throw error;
} finally {
  await browser.close(); // Disconnects; the app stays open.
}
