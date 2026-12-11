// Opens the exported browser build (godot-web/) in headless Chromium and saves a picture, to check that
// the download really starts. Usage: node tools/run/web_check.cjs OUT.png [seconds] [width] [height]
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const out = process.argv[2] || 'web.png', secs = +(process.argv[3] || 90);
const W = +(process.argv[4] || 1600), H = +(process.argv[5] || 900);
const root = path.join(__dirname, '..', '..', 'godot-web');
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const f = path.join(root, q.url === '/' ? 'index.html' : q.url.split('?')[0]);
  if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: W, height: H } });
  const errs = [];
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  p.on('pageerror', e => errs.push(String(e)));
  await p.goto('http://127.0.0.1:' + srv.address().port + '/');
  await p.waitForTimeout(secs * 1000);
  await p.screenshot({ path: out });
  console.log('errors:', errs.length); errs.slice(0, 8).forEach(e => console.log(' ', e.slice(0, 300)));
  await b.close(); srv.close();
});
