#!/usr/bin/env node
/* Render the README images in assets/ from the theme's own palettes and icons.

       node scripts/render_assets.js

   Needs Node.js with Playwright (npm install playwright) and, for the same look, the Inter
   font. The images are mock-ups of the themed window (src/mockup), not client screenshots;
   they only have to be re-rendered when a palette, an icon or the mock-up changes. */

"use strict";

const fs = require("fs");
const path = require("path");
const { chromium } = require("playwright");

const ROOT = path.resolve(__dirname, "..");
const SRC = path.join(ROOT, "src");
const OUT = path.join(ROOT, "assets");
const THEMES = [
  { key: "dark", name: "Discord Dark" },
  { key: "black", name: "Discord Black" },
];

const read = (...parts) => fs.readFileSync(path.join(SRC, ...parts), "utf8");

/* Palette files declare their tokens on :root; scope each one to a class so that both
   palettes can live on the same page. */
const paletteCss = THEMES.map(({ key }) => read("palettes", `${key}.css`).replace(":root", `.theme-${key}`)).join("\n");

const iconNames = fs
  .readdirSync(path.join(SRC, "icons"))
  .filter((file) => file.endsWith(".svg"))
  .map((file) => file.replace(/^discord-/, "").replace(/\.svg$/, ""))
  .sort();

const iconCss = iconNames
  .map((name) => {
    const svg = read("icons", `discord-${name}.svg`).replace(/<!--[\s\S]*?-->/g, "").replace(/\s+/g, " ").trim();
    return `.i-${name} { --i: url("data:image/svg+xml,${encodeURIComponent(svg)}"); }`;
  })
  .join("\n");

const windowHtml = read("mockup", "window.html");
const baseCss = `${paletteCss}\n${iconCss}\n${read("mockup", "mockup.css")}`;

const FONT = 'Inter, "Segoe UI", Helvetica, Arial, sans-serif';

function page(body, css = "") {
  return `<!doctype html><meta charset="utf-8"><style>
    html, body { margin: 0; background: transparent; }
    ${baseCss}
    ${css}
  </style>${body}`;
}

/* ── scenes ──────────────────────────────────────────────────────────────── */

function windowScene(theme) {
  return {
    file: `preview-${theme.key}.png`,
    selector: ".win",
    width: 1280,
    height: 800,
    html: page(`<div class="theme-${theme.key}">${windowHtml}</div>`),
  };
}

function bannerScene() {
  const css = `
    .banner { position: relative; width: 1280px; height: 640px; overflow: hidden; font-family: ${FONT};
      background: radial-gradient(900px 520px at 12% 8%, rgba(88, 101, 242, 0.30), transparent 62%),
                  radial-gradient(700px 420px at 96% 100%, rgba(88, 101, 242, 0.14), transparent 60%),
                  linear-gradient(135deg, #14161b 0%, #08090b 70%); }
    .copy { position: absolute; left: 64px; top: 0; bottom: 0; width: 380px; display: flex; flex-direction: column; justify-content: center; }
    .kicker { color: #8b95ff; font-size: 14px; font-weight: 700; letter-spacing: 0.16em; text-transform: uppercase; }
    .title { margin: 14px 0 0; color: #fff; font-size: 54px; font-weight: 800; line-height: 1.04; letter-spacing: -0.02em; }
    .lead { margin: 20px 0 0; color: #b5bac1; font-size: 19px; line-height: 1.45; }
    .chips { display: flex; gap: 10px; margin-top: 28px; }
    .chip { display: flex; align-items: center; gap: 8px; height: 34px; padding: 0 14px 0 10px; border-radius: 17px;
      border: 1px solid rgba(255, 255, 255, 0.12); background: rgba(255, 255, 255, 0.05); color: #e3e5e8; font-size: 14px; font-weight: 600; }
    .chip i { width: 14px; height: 14px; border-radius: 50%; border: 1px solid rgba(255, 255, 255, 0.28); }
    .stage { position: absolute; left: 472px; top: 82px; width: 768px; height: 480px; }
    .stage .shot { position: absolute; inset: 0; transform-origin: 0 0; transform: scale(0.6); width: 1280px; height: 800px; }
    .stage .frame { position: absolute; inset: 0; border-radius: 6px; box-shadow: 0 30px 80px rgba(0, 0, 0, 0.65), 0 0 0 1px rgba(255, 255, 255, 0.08); }
    .stage .theme-black { clip-path: polygon(100% 0, 100% 100%, 0 100%); }
    .stage .split { position: absolute; inset: 0; border-radius: 6px; pointer-events: none;
      background: linear-gradient(to bottom right, transparent calc(50% - 1px), rgba(255, 255, 255, 0.55), transparent calc(50% + 1px)); }
    .caption { position: absolute; color: #949ba4; font-size: 13px; font-weight: 600; letter-spacing: 0.08em; text-transform: uppercase; }
    .caption.l { left: 4px; top: -30px; } .caption.r { right: 4px; bottom: -30px; }
  `;
  const body = `
    <div class="banner">
      <div class="copy">
        <div class="kicker">TeamSpeak 6 theme</div>
        <h1 class="title">Discord<br>Classic Dark</h1>
        <p class="lead">The Discord desktop look for TeamSpeak&nbsp;6: server rail, user dock, flat chat and 32 custom icons.</p>
        <div class="chips">
          <span class="chip"><i style="background:#36393f"></i>Discord Dark</span>
          <span class="chip"><i style="background:#000"></i>Discord Black</span>
        </div>
      </div>
      <div class="stage">
        <div class="frame"></div>
        <div class="shot theme-dark">${windowHtml}</div>
        <div class="shot theme-black">${windowHtml}</div>
        <div class="split"></div>
        <span class="caption l">Discord Dark</span>
        <span class="caption r">Discord Black</span>
      </div>
    </div>`;
  return { file: "banner.jpg", selector: ".banner", width: 1280, height: 640, html: page(body, css) };
}

/* The channel column of the "+ Banners" themes, both palettes side by side. */
function bannersScene() {
  const css = `
    .pair { display: flex; gap: 28px; padding: 4px; font-family: ${FONT}; }
    .col { width: 328px; }
    .col h2 { margin: 0 0 12px 2px; color: #949ba4; font-size: 13px; font-weight: 600; letter-spacing: 0.08em; text-transform: uppercase; }
    .crop { width: 328px; height: 800px; overflow: hidden; border-radius: 10px; box-shadow: 0 0 0 1px rgba(128, 128, 128, 0.25); }
  `;
  const column = (theme) => `<div class="col"><h2>${theme.name} + Banners</h2><div class="crop theme-${theme.key} banners">${windowHtml}</div></div>`;
  return { file: "banners.png", selector: ".pair", width: 720, height: 860, html: page(`<div class="pair">${THEMES.map(column).join("")}</div>`, css) };
}

function iconsScene() {
  const css = `
    .sheet { width: 1120px; padding: 28px 28px 20px; border-radius: 12px; background: var(--dc-bg-secondary); font-family: ${FONT};
      display: grid; grid-template-columns: repeat(8, 1fr); gap: 10px 8px; }
    .cell { display: flex; flex-direction: column; align-items: center; gap: 10px; padding: 16px 0 12px; border-radius: 8px; background: var(--dc-bg-primary); }
    .cell .icon { width: 36px; height: 36px; color: var(--dc-interactive-normal); }
    .cell span { color: var(--dc-text-muted); font-size: 12px; font-weight: 500; }
    .cell.green .icon { color: var(--dc-green); } .cell.red .icon { color: var(--dc-red); }
    .cell.blurple .icon { color: var(--dc-blurple); } .cell.yellow .icon { color: var(--dc-yellow); }
  `;
  const tint = { "mic-muted": "red", "deafen-muted": "red", record: "red", compass: "green", plus: "green", screen: "green", signal: "green", logo: "blurple", away: "yellow" };
  const cells = iconNames.map((name) => `<div class="cell ${tint[name] || ""}"><i class="icon i-${name}"></i><span>${name}</span></div>`).join("");
  return { file: "icons.png", selector: ".sheet", width: 1120, height: 700, html: page(`<div class="theme-dark"><div class="sheet">${cells}</div></div>`, css) };
}

function palettesScene() {
  const groups = [
    ["Surfaces", ["bg-tertiary", "bg-secondary-alt", "bg-secondary", "bg-primary", "bg-input", "bg-floating"]],
    ["Text", ["header-primary", "text-normal", "interactive-normal", "channels-default", "text-muted"]],
    ["Accents", ["blurple", "green", "yellow", "red"]],
  ];
  const label = (token) => token.replace(/^bg-/, "").replace(/-(primary|normal|default)$/, "").replace(/^text-muted$/, "muted");
  const css = `
    .pal { display: flex; gap: 24px; width: 1120px; font-family: ${FONT}; }
    .card { flex: 1; padding: 24px 24px 20px; border-radius: 12px; background: var(--dc-bg-secondary); border: 1px solid var(--dc-border-strong); }
    .card h2 { margin: 0 0 16px; color: var(--dc-header-primary); font-size: 20px; font-weight: 700; }
    .card h3 { margin: 16px 0 8px; color: var(--dc-channels-default); font-size: 11px; font-weight: 700; letter-spacing: 0.06em; text-transform: uppercase; }
    .row { display: flex; gap: 8px; }
    .sw { flex: 1; min-width: 0; }
    .sw i { display: block; height: 44px; border-radius: 6px; border: 1px solid var(--dc-border-strong); }
    .sw b { display: block; margin-top: 6px; color: var(--dc-text-normal); font-size: 11px; font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .sw span { display: block; color: var(--dc-text-muted); font: 500 11px "JetBrains Mono", Consolas, monospace; }
  `;
  const card = (theme) => {
    const tokens = Object.fromEntries([...read("palettes", `${theme.key}.css`).matchAll(/--dc-([a-z0-9-]+):\s*([^;]+);/g)].map((m) => [m[1], m[2].trim()]));
    const rows = groups
      .map(([title, names]) => `<h3>${title}</h3><div class="row">${names
        .map((n) => `<div class="sw"><i style="background:var(--dc-${n})"></i><b>${label(n)}</b><span>${tokens[n]}</span></div>`)
        .join("")}</div>`)
      .join("");
    return `<div class="card theme-${theme.key}"><h2>${theme.name}</h2>${rows}</div>`;
  };
  return { file: "palettes.png", selector: ".pal", width: 1120, height: 420, html: page(`<div class="pal">${THEMES.map(card).join("")}</div>`, css) };
}

/* ── rendering ───────────────────────────────────────────────────────────── */

(async () => {
  const scenes = [bannerScene(), ...THEMES.map(windowScene), bannersScene(), iconsScene(), palettesScene()];
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch();
  try {
    for (const scene of scenes) {
      const tab = await browser.newPage({ viewport: { width: scene.width, height: scene.height }, deviceScaleFactor: 2 });
      await tab.setContent(scene.html);
      await tab.evaluate(() => document.fonts.ready);
      // The banner is a photo-like gradient: JPEG keeps it small. Everything else stays lossless.
      const format = scene.file.endsWith(".jpg") ? { type: "jpeg", quality: 92 } : { omitBackground: true };
      await tab.locator(scene.selector).first().screenshot({ path: path.join(OUT, scene.file), ...format });
      await tab.close();
      console.log(`wrote assets/${scene.file}`);
    }
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
