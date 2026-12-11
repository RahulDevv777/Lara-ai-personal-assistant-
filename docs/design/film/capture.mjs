import { chromium } from 'playwright-core';
import { mkdirSync } from 'fs';
const mode = process.argv[2] || 'stills';         // stills | all
const stills = (process.argv[3] || '').split(',').filter(Boolean).map(Number);
const fps = 30;
const b = await chromium.launch({ channel: 'chrome', headless: true, args: ['--allow-file-access-from-files'] });
const p = await b.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
await p.goto('file://' + process.cwd() + '/film.html');
await p.evaluate(() => window.ready); const total = Math.round(await p.evaluate(() => window.TOTAL) * fps);
mkdirSync(mode === 'all' ? 'frames' : 'stills', { recursive: true });
const want = new Set(stills.map((s) => Math.round(s * fps)));
for (let f = 0; f < total; f++) {
  await p.evaluate((t) => window.frame(t), f / fps);
  if (mode === 'all') await p.screenshot({ path: `frames/f${String(f).padStart(4, '0')}.png` });
  else if (want.has(f)) await p.screenshot({ path: `stills/s${(f / fps).toFixed(2)}.png`, type: 'png' });
}
await b.close();
console.log('done', mode);
