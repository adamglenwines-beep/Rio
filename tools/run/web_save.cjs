// v1.141: do saves survive in the BROWSER build? Opens godot-web/ in headless Chromium with a
// browser profile kept on disk, saves (--websave), presses Ctrl+S, closes the browser, opens it
// again with the same profile and looks for the save (--webload).
//   node tools/run/web_save.cjs [seconds per load]
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path'), os = require('os');
const secs = +(process.argv[2] || 400);
const root = process.env.WEB_ROOT || path.join(__dirname, '..', '..', 'godot-web');
const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'borgo-web-'));
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
let flags = [];
const srv = http.createServer((q, r) => {
  const f = path.join(root, q.url === '/' ? 'index.html' : q.url.split('?')[0]);
  if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  if (f.endsWith('index.html')) return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', '"args":' + JSON.stringify(['--'].concat(flags))));
  fs.createReadStream(f).pipe(r);
}).listen(0, async () => {
  const url = 'http://127.0.0.1:' + srv.address().port + '/';
  const args = ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'];
  for (const round of ['--websave', '--webload']) {
    flags = ['--play', round];
    const ctx = await chromium.launchPersistentContext(prof, { args, viewport: { width: 1280, height: 720 } });
    const p = ctx.pages()[0] || await ctx.newPage();
    let said = '';
    p.on('console', m => { const t = m.text(); if (/Web save|Saved to|SCRIPT ERROR|keydown/.test(t)) { console.log(round, t.slice(0, 200)); if (/Web save/.test(t)) said = t; } });
    p.on('pageerror', e => console.log('page error', String(e).slice(0, 200)));
    await p.goto(url);
    for (let i = 0; i < secs && !said; i++) await p.waitForTimeout(1000);
    if (round === '--websave') {
      await p.evaluate(() => window.addEventListener('keydown', e => console.log('keydown ' + e.key + ' ctrl=' + e.ctrlKey + ' defaultPrevented=' + e.defaultPrevented)));
      await p.mouse.click(640, 360);
      await p.keyboard.press('Control+s');
      await p.waitForTimeout(15000);            // time for the browser storage to be written
    }
    await ctx.close();
  }
  srv.close();
});
