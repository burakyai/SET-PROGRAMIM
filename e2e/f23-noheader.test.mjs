// F23 Oyuncu sütununun başlığı boş, ikinci sayfasında tablo başlığı olmayan program
import { test, before, after, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { startServer, openApp, upload, stored } from "./harness.mjs";

let srv, app;
before(async () => { srv = await startServer(); });
after(async () => { await srv.close(); });
beforeEach(async () => { app = await openApp({ base: srv.base }); });
afterEach(async () => { await app.browser.close(); });

test("F23-H1 oyuncu sütununun başlığı olmasa da sahnelerim bulunur; üst bilgi satırları sahne sayılmaz", async () => {
  const p = app.page;
  await upload(p, ["basliksiz.pdf"]);
  const day = (await stored(p)).days["2026-11-16"];
  assert.ok(day, "gün 16 Kasım olarak okundu");
  assert.equal(day.callTime, "08:30");
  assert.deepEqual(day.all.map((x) => x.sceneNo), ["110", "20", "22", "21", "46-48-50-52-53-55-59", "5", "68", "63-64-65", "X"], "yalnızca gerçek sahneler, sırasıyla");
  assert.deepEqual(day.all.map((x) => x.team), ["1. EKİP", "1. EKİP", "1. EKİP", "1. EKİP", "1. EKİP", "2. EKİP", "2. EKİP", "2. EKİP", "2. EKİP"]);
  assert.deepEqual(day.scenes.map((x) => x.sceneNo), ["20", "22", "68", "X"], "Kaptan'ın dört sahnesi");
  assert.deepEqual(day.all[1].characters, ["RIZA", "KAPTAN", "MELTEM"]);
  assert.equal(day.all[6].set, "KONAK ÇARDAK");
  assert.match(await p.locator("#main").innerText(), /4 sahnen\s*\/\s*9/);
});

test("F23-H2 yıl sonuna denk gelen haftada iki yıl birlikte yazar", async () => {
  const a = await openApp({ base: srv.base, now: "2026-12-27T20:00:00+03:00" });
  try {
    await a.page.locator("#wkToggle").click(); await a.page.waitForTimeout(300);
    await a.page.getByRole("button", { name: "Sonraki hafta" }).click(); await a.page.waitForTimeout(300);
    assert.match(await a.page.locator("#weekLbl").innerText(), /Gelecek hafta · 2026–27/);
  } finally { await a.browser.close(); }
});
