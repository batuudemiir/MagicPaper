// SVG katmanlarını varlık kataloğuna 900x1188 PNG olarak basar (Playwright gerekir).
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const from = process.argv[2];
const out = path.join(__dirname, '../../MagicPaper/Assets.xcassets/Scenes');
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 300, height: 396 }, deviceScaleFactor: 3 });
  for (const mode of ['bedtime', 'learning', 'adventure']) for (const layer of ['back', 'hero', 'front']) {
    const name = `mode-${mode}-${layer}`, dir = path.join(out, `${name}.imageset`);
    await page.setContent(`<body style="margin:0">${fs.readFileSync(path.join(from, `${mode}-${layer}.svg`), 'utf8')}</body>`);
    fs.mkdirSync(dir, { recursive: true });
    await page.screenshot({ path: path.join(dir, `${name}.png`), omitBackground: true });
    fs.writeFileSync(path.join(dir, 'Contents.json'), JSON.stringify({
      images: [{ filename: `${name}.png`, idiom: 'universal' }], info: { author: 'xcode', version: 1 } }, null, 2) + '\n');
  }
  await browser.close();
})();
