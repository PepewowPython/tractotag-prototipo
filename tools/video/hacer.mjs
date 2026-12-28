// Arma los cuadros del video. Uso:
//   node tools/video/hacer.mjs <carpeta de clips en jpg> <carpeta de salida> [--vertical] [--hoja 1.5,4,...]
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const [clips, salida, ...resto] = process.argv.slice(2);
const vertical = resto.includes('--vertical'), hoja = resto.includes('--hoja') && resto[resto.indexOf('--hoja') + 1].split(',').map(Number);
const repo = join(dirname(fileURLToPath(import.meta.url)), '../..');
const TIPOS = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.ttf': 'font/ttf' };
const servidor = createServer((q, r) => {
  const ruta = normalize(decodeURIComponent(q.url.split('?')[0]));
  const archivo = ruta.startsWith('/clips/') ? join(clips, ruta.slice(7)) : ruta.startsWith('/repo/') ? join(repo, ruta.slice(6)) : join(repo, 'tools/video', ruta);
  try { const d = readFileSync(archivo); r.writeHead(200, { 'content-type': TIPOS[extname(archivo)] ?? 'application/octet-stream' }).end(d); } catch { r.writeHead(404).end(); }
}).listen(0, '127.0.0.1');
await new Promise((r) => servidor.once('listening', r));
const url = `http://127.0.0.1:${servidor.address().port}/index.html${vertical ? '?vertical' : ''}`;

if (!hoja) rmSync(salida, { recursive: true, force: true });
mkdirSync(salida, { recursive: true });
const navegador = await chromium.launch();
const abrir = async () => {
  const p = await navegador.newPage();
  p.on('pageerror', (e) => { console.error(e.message); process.exitCode = 1; });
  await p.goto(url);
  await p.waitForFunction('window.lista', null, { timeout: 20000 });
  return p;
};
const guardar = async (p, t, nombre) => writeFileSync(join(salida, nombre), Buffer.from(await p.evaluate(async (t) => {
  const b = await window.cuadroJpg(t); let s = ''; for (let i = 0; i < b.length; i += 32768) s += String.fromCharCode(...b.subarray(i, i + 32768)); return btoa(s);
}, t), 'base64'));
const primera = await abrir(), datos = await primera.evaluate('window.datos');
writeFileSync(join(salida, 'datos.json'), JSON.stringify(datos));
if (hoja) {
  for (const t of hoja) await guardar(primera, t, `h${String(Math.round(t * 100)).padStart(6, '0')}.jpg`);
} else {
  const total = Math.round(datos.dura * 30), partes = 4;
  await Promise.all([...Array(partes).keys()].map(async (k) => {
    const p = k ? await abrir() : primera;
    for (let n = Math.floor((total * k) / partes); n < Math.floor((total * (k + 1)) / partes); n++) await guardar(p, n / 30, `${String(n).padStart(5, '0')}.jpg`);
  }));
}
console.log(datos.dura.toFixed(1), 's', datos.escenas.map((e) => `${e.id} ${e.t0.toFixed(1)}`).join(' | '));
await navegador.close();
servidor.close();
