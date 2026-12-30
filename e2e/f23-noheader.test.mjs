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

test("F23-H3 ikinci sayfa başlıksız ve farklı ölçekte çizilmişse sütunlar o sayfaya göre oturtulur", async () => {
  const p = app.page;
  await upload(p, ["olcekli.pdf"]);
  const day = (await stored(p)).days["2026-11-17"];
  assert.ok(day, "gün 17 Kasım olarak okundu");
  assert.deepEqual(day.all.map((x) => x.team + ":" + x.sceneNo), ["1. EKİP:99", "1. EKİP:96", "2. EKİP:46", "2. EKİP:22", "2. EKİP:24", "2. EKİP:100", "2. EKİP:?"]);
  assert.deepEqual(day.all[3].characters, ["RIZA", "KAPTAN", "MELTEM"], "oyuncular kendi sütunundan okunur");
  assert.equal(day.all[3].set, "PANSİYON ÖNÜ", "mekân oyuncu sütununa kaymaz");
  assert.deepEqual(day.scenes.map((x) => x.sceneNo), ["22", "24", "100"], "Kaptan'ın üç sahnesi");
  assert.equal(day.all[6].set, "MEZARLIK");
});

test("F23-H4 sütunlar oturtulamasa da satırdaki oyuncu listesinde adım tam geçiyorsa sahne benimdir; özetteki ad sayılmaz", async () => {
  const p = app.page;
  await upload(p, ["olcekli-tek.pdf"]);
  const day = (await stored(p)).days["2026-11-17"];
  assert.deepEqual(day.all.map((x) => x.sceneNo), ["99", "96", "22"]);
  assert.deepEqual(day.scenes.map((x) => x.sceneNo), ["22"], "tek satırlık sayfadaki sahne bulunur");
  assert.deepEqual(day.scenes[0].characters, ["RIZA", "KAPTAN", "MELTEM"]);
  // 1. ekipteki sahnelerde Kaptan yok; ikinci sayfanın özetinde adı geçmesi tek başına yetmez
  assert.equal(day.all.filter((x) => x.mine).length, 1);
});
