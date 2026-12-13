// Turns art/svg/*.svg into PNG files in art/ (and a contact sheet). Run: node art/render.js
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const dir = path.join(__dirname, 'svg');
  const b = await chromium.launch();
  const names = fs.readdirSync(dir).filter(f => f.endsWith('.svg')).sort();
  for (const f of names) {
    const svg = fs.readFileSync(path.join(dir, f), 'utf8');
    const m = svg.match(/width="(\d+)" height="(\d+)"/); const w = +m[1], h = +m[2];
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.setContent('<body style="margin:0">' + svg + '</body>');
    const sub = f.startsWith('pass-') || f.startsWith('product-') ? 'items' : '';
    fs.mkdirSync(path.join(__dirname, sub), { recursive: true });
    await p.screenshot({ path: path.join(__dirname, sub, f.replace('.svg', '.png')) });
    await p.close();
  }
  const items = names.filter(f => /^(pass|product)-/.test(f));
  const p = await b.newPage({ viewport: { width: 6 * 266 + 10, height: 3 * 266 + 10 } });
  await p.setContent('<body style="margin:5px;background:#222">' + items.map(f =>
    '<div style="display:inline-block;width:256px;height:256px;margin:5px;border-radius:50%;overflow:hidden">' +
    fs.readFileSync(path.join(dir, f), 'utf8').replace('width="512" height="512"', 'width="256" height="256"') + '</div>').join('') + '</body>');
  await p.screenshot({ path: '/tmp/sheet.png' });
  await b.close();
})();
