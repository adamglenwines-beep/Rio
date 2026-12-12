// K6: frame time in the BROWSER build (godot-web/), in headless Chromium with software WebGL.
// The page is served with game flags put into Godot's start-up arguments, so the same scripted scene
// and views as on the desktop can be run in the browser; the game's own "--timing" lines are read
// from the console. Software drawing is many times slower than a real graphics card: compare two
// builds with each other, do not read the numbers as what a player gets.
//   node tools/run/web_bench.cjs "<game flags>" [seconds] [width] [height] [out.png]
// Example flags: --play --playtest --town2 --routes --cargoshow --timing --cam=a,84,4,-40,72,-34,90,46 --views=a --shots=user://bench
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const flags = (process.argv[2] || '').split(' ').filter(Boolean);
const secs = +(process.argv[3] || 600), W = +(process.argv[4] || 1280), H = +(process.argv[5] || 720), out = process.argv[6] || '';
const root = process.env.WEB_ROOT || path.join(__dirname, '..', '..', 'godot-web');   // WEB_ROOT=/path: another copy of the build
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const f = path.join(root, q.url === '/' ? 'index.html' : q.url.split('?')[0]);
  if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  if (f.endsWith('index.html')) return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', '"args":' + JSON.stringify(['--'].concat(flags))));
  fs.createReadStream(f).pipe(r);
}).listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: W, height: H } });
  let done = false, seen = 0; const t0 = Date.now();
  const want = ((flags.find(f => f.startsWith('--views=')) || '').slice(8).split(',').filter(Boolean).length) || 1;
  p.on('console', m => {
    const t = m.text();
    if (/Frame time|Script time|Drawn in|Bench|SCRIPT ERROR|Start-up|PASS|FAIL/.test(t)) console.log(((Date.now() - t0) / 1000).toFixed(0) + 's', t.slice(0, 260));
    if (/Frame time in/.test(t) && ++seen >= want) done = true;
  });
  p.on('pageerror', e => console.log('page error', String(e).slice(0, 200)));
  await p.goto('http://127.0.0.1:' + srv.address().port + '/');
  for (let i = 0; i < secs && !done; i++) await p.waitForTimeout(1000);
  if (out) await p.screenshot({ path: out });
  console.log(done ? 'finished' : 'stopped after ' + secs + ' s');
  await b.close(); srv.close();
});
