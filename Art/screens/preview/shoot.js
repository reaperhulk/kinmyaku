// Pictures of the screens. Usage: node shoot.js OUTDIR SCALE PHONE/SCREEN ...   (serve the repository on port 8123 first)
const { chromium } = require('playwright');
const D = { max: [440, 956], maxL: [956, 440], shutL: [678, 466], shut: [466, 678], open: [669, 951], openL: [951, 669], stack: [669, 951], side: [951, 669],
  mini: [744, 1133], miniL: [1133, 744], pad: [834, 1194], padL: [1194, 834], big: [1032, 1376], bigL: [1376, 1032] };
// A window of any size on an iPad: 600x900/shop
const sizeOf = name => D[name] ?? name.split('x').map(Number);
(async () => {
  const [out, scale, ...asks] = process.argv.slice(2), b = await chromium.launch();
  await Promise.all([0, 1, 2, 3].map(async n => {
    for (let i = n; i < asks.length; i += 4) {
      const [w, h] = sizeOf(asks[i].split('/')[0]), c = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: +scale }), p = await c.newPage();
      p.on('console', m => console.log(asks[i], m.text())); p.on('pageerror', e => console.log(asks[i], e.message));
      await p.goto('http://localhost:8123/Art/screens/preview/screens.html#' + asks[i]); await p.waitForFunction(() => document.title === 'ready', null, { timeout: 20000 }).catch(() => console.log(asks[i], 'did not finish'));
      await p.waitForLoadState('networkidle'); await p.waitForTimeout(150);
      await p.screenshot({ path: `${out}/${asks[i].replace(/\//g, '_')}.png` }); await c.close();
    }
  })); await b.close();
})();
