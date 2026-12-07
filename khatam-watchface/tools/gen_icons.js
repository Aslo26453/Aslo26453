// Rasterises the complication icons into one strip (white on black) used as a bitmap font.
// Usage: node tools/gen_icons.js   (needs playwright + chromium)
const { chromium } = require('playwright');
const path = require('path');
const ICONS = [
  'M8 4c1.7 0 2.5 2 2.5 4.5S9.5 13 8 13s-2.5-2-2.5-4.5S6.3 4 8 4zM16 8c1.7 0 2.5 2 2.5 4.5S17.5 17 16 17s-2.5-2-2.5-4.5S14.3 8 16 8z', // A steps
  'M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z', // B heart
  'M13 3L5 13h6l-1 8 8-10h-6z', // C body battery
  'M7 18h10a4 4 0 0 0 .5-8A6 6 0 0 0 6 9.5 4.3 4.3 0 0 0 7 18z', // D weather
  'M3 12h3l2-6 4 12 3-9 2 3h4', // E stress
  'M12 3c1 4 5 5 5 10a5 5 0 0 1-10 0c0-2 1-3 2-4 0 2 1 3 2 3 0-3-1-5 1-9z', // F calories
  'M4 8h14v8H4zM18 10.5h2v3h-2z', // G battery
  'M4 18h16M7 14a5 5 0 0 1 10 0M12 4v3M5 8l2 2M19 8l-2 2', // H sunset
  'M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4', // I notifications
];
const S = 26;
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: S * ICONS.length, height: S }, deviceScaleFactor: 1 });
  const svgs = ICONS.map(d => `<svg viewBox="0 0 24 24" width="${S}" height="${S}" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="${d}"/></svg>`).join('');
  await p.setContent(`<body style="margin:0;background:#000;display:flex">${svgs}</body>`);
  await p.screenshot({ path: path.join(__dirname, 'icons_strip.png') });
  await b.close();
})();
