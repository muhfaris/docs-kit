// docs-kit: a visual report from a findings file. Run it with ./scripts/docs-kit/ui.sh report.
//
// For each finding: a screenshot of the page with the element marked by a red box, and,
// when the finding has "css", a preview of the page with that CSS added (the app code
// does not change). Writes report.html next to the findings file.
//
// Findings file (JSON), written by the AI (skill design-audit or build-ui):
// {
//   "title": "UI audit 2026-12-23",
//   "summary": "One or two sentences.",
//   "findings": [
//     { "id": "F1", "severity": "high|medium|low", "page": "/orders", "viewport": "375x812",
//       "selector": ".order-row .amount", "what": "The amount breaks over two lines.",
//       "rule": "Rubric 4, mobile", "fix": "Keep amounts on one line.",
//       "css": ".order-row .amount { white-space: nowrap }", "screens": ["/orders", "/cart"] }
//   ],
//   "good": [ { "page": "/orders", "viewport": "1440x900", "selector": "table", "what": "..." } ],
//   "questions": [ { "question": "Table or cards on mobile?", "page": "/orders",
//                    "viewport": "375x812", "a": { "label": "Table", "css": "" },
//                    "b": { "label": "Cards", "css": "..." } } ]
// }
// "page": an app path (on UI_DEV_URL), a full URL, or an HTML file in the project.
//
// Native apps (Android): instead of "page" and "selector", a finding can have
//   "image": ".ui-shots/android/login-fs2.0.png"   (from ui.sh android-shot)
//   "find":  "Masuk dengan Google"   (text, accessibility label, or testID / resource-id)
//   "after_image": "..."             (optional: a screenshot after a fix, from a branch build)
//   "full": true                     (optional: the whole screen, not a crop; for layout findings)
// The red box comes from the element list next to the image (<name>.xml).
"use strict";
const fs = require("fs");
const path = require("path");

let playwright;
try {
  playwright = require(require.resolve("playwright", { paths: [process.cwd(), __dirname] }));
} catch (e) {
  try { playwright = require("playwright"); } catch (e2) {
    console.error("ui-report: Playwright is not installed. Run: npm install -D playwright && npx playwright install chromium");
    process.exit(1);
  }
}

const file = process.argv[2];
if (!file || !fs.existsSync(file)) { console.error("usage: ui-report.cjs <findings.json>"); process.exit(2); }
let data;
try { data = JSON.parse(fs.readFileSync(file, "utf8")); } catch (e) {
  console.error(`ui-report: ${file} is not valid JSON: ${e.message}`); process.exit(2);
}
const outDir = path.dirname(path.resolve(file));
const imgDir = path.join(outDir, "img");
fs.mkdirSync(imgDir, { recursive: true });
const devUrl = (process.env.DEV_URL || "http://localhost:3000").replace(/\/$/, "");
const root = process.env.ROOT || process.cwd();
const channel = process.env.PW_CHANNEL || undefined;

function urlOf(page) {
  if (/^https?:\/\//.test(page)) return page;
  if (page.startsWith("/")) return devUrl + page;
  return "file://" + path.resolve(root, page);
}
function vp(v) {
  const m = /^(\d+)x(\d+)$/.exec(v || "");
  return m ? { width: +m[1], height: +m[2] } : { width: 1440, height: 900 };
}
const esc = (s) => String(s == null ? "" : s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const MARK = "outline: 3px solid #e11d48 !important; outline-offset: 2px !important; box-shadow: 0 0 0 6px rgba(225,29,72,.25) !important;";

// One screenshot: the page at a viewport, optional CSS, the element marked, cropped around it.
async function shot(browser, page, viewport, selector, css, name, mark) {
  const ctx = await browser.newContext({ viewport: vp(viewport) });
  const p = await ctx.newPage();
  const note = [];
  try {
    await p.goto(urlOf(page), { waitUntil: "networkidle", timeout: 30000 });
  } catch (e) {
    note.push(`could not open ${page}: ${e.message.split("\n")[0]}`);
  }
  if (css) await p.addStyleTag({ content: css }).catch(() => note.push("the CSS could not be added"));
  let clip;
  if (selector) {
    const el = await p.$(selector).catch(() => null);
    if (!el) note.push(`selector not found: ${selector}`);
    else {
      if (mark) await p.addStyleTag({ content: `${selector} { ${MARK} }` });
      await el.scrollIntoViewIfNeeded().catch(() => {});
      const box = await el.boundingBox();
      if (box) {
        const size = vp(viewport);
        const top = Math.max(0, box.y - 160);
        clip = { x: 0, y: top, width: size.width, height: Math.max(320, Math.min(box.height + 320, 900)) };
        const scroll = await p.evaluate(() => [window.scrollX, window.scrollY]);
        clip.y = Math.max(0, clip.y + scroll[1]);
      }
    }
  }
  await p.waitForTimeout(300);
  const out = path.join(imgDir, name);
  try {
    await p.screenshot({ path: out, fullPage: !!clip, clip });
  } catch (e) {
    await p.screenshot({ path: out });
  }
  await ctx.close();
  return { img: "img/" + name, note };
}

function pngSize(file) {
  const b = fs.readFileSync(file);
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
}
const unxml = (v) => v.replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&");
// The bounds of the element whose text, content-desc, or resource-id matches "find".
function findBounds(xmlFile, find) {
  if (!fs.existsSync(xmlFile)) return { note: `no element list ${path.basename(xmlFile)}: cannot mark "${find}"` };
  const nodes = fs.readFileSync(xmlFile, "utf8").match(/<node\b[^>]*>/g) || [];
  const attr = (n, k) => { const m = new RegExp(`\\b${k}="([^"]*)"`).exec(n); return m ? unxml(m[1]) : ""; };
  const want = find.toLowerCase();
  const keys = (n) => [attr(n, "text"), attr(n, "content-desc"), attr(n, "resource-id"), attr(n, "resource-id").replace(/^.*:id\//, "")].map((v) => v.toLowerCase());
  const hit = nodes.find((n) => keys(n).includes(want)) || nodes.find((n) => keys(n).some((v) => v && v.includes(want)));
  if (!hit) return { note: `element not found in the element list: "${find}"` };
  const m = /bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/.exec(hit);
  if (!m) return { note: `no bounds for "${find}"` };
  return { box: { x1: +m[1], y1: +m[2], x2: +m[3], y2: +m[4] } };
}
// A device screenshot, with the element marked, cropped around it.
async function imageShot(browser, image, find, name, mark, full) {
  const abs = path.resolve(root, image);
  if (!fs.existsSync(abs)) return { img: "", note: [`no image ${image}`] };
  const { w, h } = pngSize(abs);
  const note = [];
  let box = null;
  if (find) {
    const r = findBounds(abs.replace(/\.png$/, ".xml"), find);
    if (r.note) note.push(r.note); else box = r.box;
  }
  const data = fs.readFileSync(abs).toString("base64");
  const ctx = await browser.newContext({ viewport: { width: w, height: h } });
  const p = await ctx.newPage();
  const pad = Math.round(w / 90);
  await p.setContent(`<body style="margin:0"><img src="data:image/png;base64,${data}" style="display:block;width:${w}px;height:${h}px">${
    box && mark ? `<div style="position:absolute;left:${box.x1 - pad}px;top:${box.y1 - pad}px;width:${box.x2 - box.x1 + 2 * pad}px;height:${box.y2 - box.y1 + 2 * pad}px;border:${pad}px solid #e11d48;border-radius:${pad * 2}px;box-sizing:border-box"></div>` : ""}</body>`);
  let clip;
  if (box && !full) {
    const top = Math.max(0, box.y1 - Math.round(h * 0.2));
    clip = { x: 0, y: top, width: w, height: Math.min(h - top, box.y2 - box.y1 + Math.round(h * 0.45)) };
  }
  const out = path.join(imgDir, name);
  await p.screenshot({ path: out, clip });
  await ctx.close();
  return { img: "img/" + name, note };
}

(async () => {
  const browser = await playwright.chromium.launch(channel ? { channel } : {});
  const findings = data.findings || [];
  const order = { high: 0, medium: 1, low: 2 };
  findings.sort((a, b) => (order[a.severity] ?? 3) - (order[b.severity] ?? 3));
  const cards = [];
  for (const [i, f] of findings.entries()) {
    const id = f.id || `F${i + 1}`;
    let before, after = null;
    if (f.image) {
      before = await imageShot(browser, f.image, f.find, `${id}-before.png`, true, f.full);
      if (f.after_image) after = await imageShot(browser, f.after_image, f.find, `${id}-after.png`, false, f.full);
    } else {
      before = await shot(browser, f.page, f.viewport, f.selector, "", `${id}-before.png`, true);
      if (f.css) after = await shot(browser, f.page, f.viewport, f.selector, f.css, `${id}-after.png`, false);
    }
    cards.push({ f, id, before, after });
    process.stdout.write(".");
  }
  const goods = [];
  for (const [i, g] of (data.good || []).entries()) {
    goods.push({ g, s: g.image ? await imageShot(browser, g.image, g.find, `good-${i + 1}.png`, false)
                               : await shot(browser, g.page, g.viewport, g.selector, "", `good-${i + 1}.png`, false) });
  }
  const qs = [];
  for (const [i, q] of (data.questions || []).entries()) {
    const a = await shot(browser, q.page, q.viewport, q.selector, (q.a || {}).css, `q${i + 1}-a.png`, false);
    const b = await shot(browser, q.page, q.viewport, q.selector, (q.b || {}).css, `q${i + 1}-b.png`, false);
    qs.push({ q, a, b });
  }
  await browser.close();

  const count = (s) => findings.filter((f) => f.severity === s).length;
  const notes = (n) => (n.length ? `<p class="note">${n.map(esc).join("<br>")}</p>` : "");
  const card = ({ f, id, before, after }) => `
<section class="card ${esc(f.severity)}">
  <h3><span class="sev">${esc(f.severity || "?")}</span> ${esc(id)}: ${esc(f.what)}</h3>
  <p class="meta"><code>${esc(f.page || f.image)}</code> · ${esc(f.viewport || "")} · ${esc(f.rule || "")}${f.screens && f.screens.length > 1 ? ` · also on: ${f.screens.map(esc).join(", ")}` : ""}</p>
  <div class="pair${f.image ? " phone" : vp(f.viewport).width > 800 ? " wide" : ""}">
    <figure><figcaption>Now (red box: the problem)</figcaption><img src="${before.img}">${notes(before.note)}</figure>
    ${after ? `<figure><figcaption>${f.image ? "After the fix" : "Preview with the fix (CSS only, code not changed)"}</figcaption><img src="${after.img}">${notes(after.note)}</figure>` : ""}
  </div>
  <p><b>Fix:</b> ${esc(f.fix || "")}${f.css ? `<br><code>${esc(f.css)}</code>` : ""}</p>
</section>`;
  const html = `<!doctype html><html><head><meta charset="utf-8"><title>${esc(data.title || "UI report")}</title>
<style>
body{font-family:system-ui,sans-serif;margin:24px auto;max-width:1200px;padding:0 16px;color:#1f2328}
h1{margin-bottom:4px}.counts span{display:inline-block;margin-right:12px;font-weight:600}
.card{border:1px solid #d0d7de;border-left-width:6px;border-radius:6px;padding:12px 16px;margin:16px 0}
.card.high{border-left-color:#e11d48}.card.medium{border-left-color:#d97706}.card.low{border-left-color:#6b7280}
.sev{font-size:12px;text-transform:uppercase;padding:2px 6px;border-radius:4px;background:#eee;margin-right:6px}
.high .sev{background:#ffe4e6}.medium .sev{background:#fef3c7}
.meta{color:#57606a;margin-top:-6px}.pair{display:flex;gap:16px;flex-wrap:wrap}
figure{margin:0;flex:1;min-width:280px}.pair.wide{flex-direction:column}.pair.phone figure{flex:0 1 380px}figcaption{font-size:13px;color:#57606a;margin-bottom:4px}
img{max-width:100%;border:1px solid #d0d7de;border-radius:4px}.note{color:#b45309;font-size:13px}
code{background:#f6f8fa;padding:1px 4px;border-radius:3px}
</style></head><body>
<h1>${esc(data.title || "UI report")}</h1>
<p>${esc(data.summary || "")}</p>
<p class="counts"><span>High: ${count("high")}</span><span>Medium: ${count("medium")}</span><span>Low: ${count("low")}</span></p>
<h2>Findings</h2>${cards.map(card).join("") || "<p>No findings.</p>"}
${qs.length ? `<h2>Questions for you</h2>${qs.map(({ q, a, b }) => `
<section class="card"><h3>${esc(q.question)}</h3><p class="meta"><code>${esc(q.page)}</code> · ${esc(q.viewport || "")}</p>
<div class="pair${vp(q.viewport).width > 800 ? " wide" : ""}"><figure><figcaption>A: ${esc((q.a || {}).label)}</figcaption><img src="${a.img}"></figure>
<figure><figcaption>B: ${esc((q.b || {}).label)}</figcaption><img src="${b.img}"></figure></div></section>`).join("")}` : ""}
${goods.length ? `<h2>What works well</h2>${goods.map(({ g, s }) => `
<section class="card"><h3>${esc(g.what)}</h3><p class="meta"><code>${esc(g.page || g.image)}</code> · ${esc(g.viewport || "")}</p>
<img src="${s.img}">${notes(s.note)}</section>`).join("")}` : ""}
</body></html>`;
  const out = path.join(outDir, "report.html");
  fs.writeFileSync(out, html);
  console.log("\n" + path.relative(process.cwd(), out));
})().catch((e) => { console.error("ui-report: " + e.message); process.exit(1); });
