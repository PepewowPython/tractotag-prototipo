// Arma apps/mobile/assets/demo/datos.json.gz: la flota ficticia que trae la versión de demostración de la app.
// Sale del servidor real, para que los estados y vencimientos sean los que calcula la base.
// Uso: make db && make demo && make api && node tools/generar_demo.mjs
import { randomUUID } from 'node:crypto';
import { mkdirSync, writeFileSync } from 'node:fs';
import { gzipSync } from 'node:zlib';

const API = process.env.API_URL ?? 'http://127.0.0.1:3000';
async function llamar(metodo, ruta, token, cuerpo) {
  const r = await fetch(`${API}/v1${ruta}`, {
    method: metodo,
    headers: { ...(cuerpo && { 'content-type': 'application/json' }), ...(token && { authorization: `Bearer ${token}` }) },
    body: cuerpo && JSON.stringify(cuerpo),
  });
  if (!r.ok) throw new Error(`${ruta} respondió ${r.status}`);
  return r.json();
}
const { token_acceso: token } = await llamar('POST', '/auth/login', null,
  { usuario: 'jefe@demo.tractotag.test', clave: 'tractotag-dev', dispositivo_id: randomUUID() });
const datos = {};
for (let cursor = 0, mas = true; mas;) {
  const r = await llamar('GET', `/sync/pull?cursor=${cursor}&limite=2000`, token);
  for (const [tabla, filas] of Object.entries(r.cambios)) (datos[tabla] ??= []).push(...filas);
  cursor = r.siguiente_cursor;
  mas = r.hay_mas;
}

// Nombres para mostrar. Siguen siendo inventados: la app dice en todo momento que es una demostración.
const NOMBRES = { 'Jefa de Taller Demo': 'Patricia Vega', 'Técnico Demo': 'Julián Castro', 'Conductor Demo': 'Mario Ríos', 'Administrador Demo': 'Laura Gil' };
const CAMIONES = { TFB318: ['Kenworth', 'T680', 'PACCAR MX-13'], TFD536: ['Mack', 'Pinnacle', 'Mack MP8'], TFC427: ['Freightliner', 'Cascadia', 'Cummins ISX15'], TFE645: ['Foton', 'Auman EST GNV', 'Cummins X15N'],
  CMA110: ['Chevrolet', 'NPR', 'Isuzu 4HK1'], CMB220: ['Chevrolet', 'FVR'], BSA310: ['Scania', 'K'], BSB420: ['Mercedes-Benz', 'Sprinter'],
  CMC330: ['Hino', 'FC'], BSC530: ['Volvo', 'B'] };
const KM = { R90001: 352000, R90002: 214000 };
const SOBRA = new Set(['empresa_id', 'seq', 'creado_en', 'actualizado_en', 'acepto_politica', 'version_politica', 'acceso_seq']);
for (const [tabla, filas] of Object.entries(datos)) {
  datos[tabla] = filas.map((f) => {
    if (tabla === 'usuarios') f.nombre = NOMBRES[f.nombre] ?? f.nombre.replace(/ \(fictici[oa]\)/, '');
    if (tabla === 'vehiculos') {
      f.km_actual = KM[f.placa] ?? f.km_actual;
      if (f.tipo !== 'remolque') [f.marca, f.modelo, f.motor] = CAMIONES[f.placa] ?? ['Kenworth', 'T800', 'Cummins ISX15'];
    }
    if (f.observaciones) f.observaciones = f.observaciones.replace(' (dato ficticio)', '');
    return Object.fromEntries(Object.entries(f).filter(([k, v]) => v !== null && !SOBRA.has(k)));
  });
}
const texto = JSON.stringify({ capturado: new Date().toISOString(), datos });
mkdirSync('apps/mobile/assets/demo', { recursive: true });
writeFileSync('apps/mobile/assets/demo/datos.json.gz', gzipSync(texto, { level: 9 }));
console.log(Object.entries(datos).map(([t, f]) => `${t}: ${f.length}`).join('\n'), `\n${texto.length} bytes`);
