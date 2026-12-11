// F22 Canlı etkinlik: "Şimdi bunu çekiyoruz" kilit ekranı kartını başlatır, ilerledikçe günceller, bitince kapatır
import { test, before, after, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { startServer, openApp, upload } from "./harness.mjs";

let srv, app;
before(async () => { srv = await startServer(); });
after(async () => { await srv.close(); });
beforeEach(async () => { app = await openApp({ base: srv.base }); });
afterEach(async () => { await app.browser.close(); });

async function native(p) {
  await p.addInitScript(() => {
    window.__live = [];
    window.Capacitor = { isNativePlatform: () => true, nativePromise: async (plugin, method, o) => {
      if (plugin === "SetLive") {
        if (method === "drain") { const n = window.__pending || 0; window.__pending = 0; return { n }; }
        window.__live.push({ method, ...o }); return { ok: true, started: method === "sync" && !window.__live.some((x, i) => x.method === "sync" && i < window.__live.length - 1) };
      }
      if (plugin === "LocalNotifications") return { notifications: [], display: "granted" };
      if (method === "getAppTransaction") return { appTransaction: { originalAppVersion: "1.0", environment: "Production", originalPurchaseDate: "2026-11-20T00:00:00Z" } };
      if (method === "getPurchases") return { purchases: [] };
      return { products: [] };
    } };
  });
  await p.reload(); await p.waitForTimeout(500);
}
const live = (p) => p.evaluate(() => window.__live);
const scene = (p, no) => p.locator("#main").getByRole("button", { name: new RegExp("^" + no + "\\s") }).first();

test("F22-H1 Şimdi bunu çekiyoruz -> kart başlar; Sıradaki -> güncellenir; kapatınca biter", async () => {
  const p = app.page;
  await native(p);
  await upload(p, ["haftalik.pdf"]);
  assert.deepEqual((await live(p)).filter((x) => x.method === "sync"), [], "şimdi modu yokken kart başlamaz");
  await scene(p, "1…3").locator(".chev").click(); await p.waitForTimeout(350);
  await p.getByRole("button", { name: /Şimdi bunu çekiyoruz/ }).click(); await p.waitForTimeout(500);
  let c = (await live(p)).filter((x) => x.method === "sync");
  assert.equal(c.length, 1);
  assert.equal(c[0].method, "sync");
  assert.match(c[0].title, /^(Pazartesi|Salı|Çarşamba|Perşembe|Cuma|Cumartesi|Pazar) \d+ \S+ · Kaptan$/);
  assert.equal(c[0].nowNo, "1-2A-3");
  assert.equal(c[0].done, 0);
  assert.ok(c[0].total >= 2, "günde birden çok sahnem var: " + c[0].total);
  assert.equal(c[0].first, "1-2A-3");
  assert.ok(c[0].nextNo && c[0].nextNo !== c[0].nowNo, "sıradaki sahne dolu");
  const next = c[0].nextNo;
  await p.keyboard.press("Escape"); await p.waitForTimeout(300);
  // "Sıradaki ›" marks the current one as shot and moves on
  await p.locator("#nbNext").click(); await p.waitForTimeout(600);
  const first = c[0];
  c = await live(p);
  const lastSync = c[c.length - 1];
  assert.equal(lastSync.method, "sync");
  assert.equal(lastSync.done, 1);
  assert.equal(lastSync.total, first.total);
  assert.equal(lastSync.title, first.title, "aynı kart güncellenir");
  await p.locator("#nbX").click(); await p.waitForTimeout(500);
  c = await live(p);
  assert.equal(c[c.length - 1].method, "end");
  void next;
});

test("F22-H2 Ayarlar'dan kapatılınca kart başlamaz", async () => {
  const p = app.page;
  await native(p);
  await upload(p, ["haftalik.pdf"]);
  await p.getByRole("button", { name: "Ayarlar" }).click(); await p.waitForTimeout(300);
  assert.equal(await p.locator("#liveBox").isVisible(), true);
  assert.equal(await p.locator("#liveOn").isChecked(), true);
  await p.locator("#liveOn").uncheck(); await p.keyboard.press("Escape"); await p.waitForTimeout(300);
  await scene(p, "1…3").locator(".chev").click(); await p.waitForTimeout(350);
  await p.getByRole("button", { name: /Şimdi bunu çekiyoruz/ }).click(); await p.waitForTimeout(500);
  assert.equal((await live(p)).filter((x) => x.method === "sync").length, 0);
});

test("F22-H3 web sürümünde canlı etkinlik ayarı görünmez", async () => {
  const p = app.page;
  await upload(p, ["haftalik.pdf"]);
  await p.getByRole("button", { name: "Ayarlar" }).click(); await p.waitForTimeout(300);
  assert.equal(await p.locator("#liveBox").isVisible(), false);
});

test("F22-H4 kart, 'Çekildi' düğmesinin sonraki adımlarını önceden alır; kilit ekranında basılanlar uygulamaya da işlenir", async () => {
  const p = app.page;
  await native(p);
  await upload(p, ["haftalik.pdf"]);
  await scene(p, "1…3").locator(".chev").click(); await p.waitForTimeout(350);
  await p.getByRole("button", { name: /Şimdi bunu çekiyoruz/ }).click(); await p.waitForTimeout(500);
  await p.keyboard.press("Escape"); await p.waitForTimeout(300);
  let c = (await live(p)).filter((x) => x.method === "sync");
  const first = c[c.length - 1];
  assert.ok(Array.isArray(first.steps) && first.steps.length >= 2, "adımlar gönderildi");
  assert.deepEqual(first.steps[first.steps.length - 1], { end: true }, "son adım günü bitirir");
  assert.equal(first.steps[0].done, 1, "ilk basışta bir sahne çekilmiş sayılır");
  assert.equal(first.steps[0].total, first.total);
  assert.equal(first.lastStep, false);
  assert.equal(first.steps[first.steps.length - 2].lastStep, true, "son sahnede düğme 'Bitti' olur");
  // two presses happened on the lock screen while the app was in the background
  await p.evaluate(() => { window.__pending = 2; document.dispatchEvent(new Event("visibilitychange")); });
  await p.waitForTimeout(1200);
  c = (await live(p)).filter((x) => x.method === "sync");
  const now = c[c.length - 1];
  assert.equal(now.done, first.steps[1].done, "çekilen sayısı kartla aynı");
  assert.equal(now.nowNo, first.steps[1].nowNo, "uygulama kartla aynı sahnede");
  assert.equal(await p.locator("#nowbar").isVisible(), true);
});
