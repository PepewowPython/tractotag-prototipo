// Ingreso con Google (POST /auth/google) con una identidad simulada: este archivo hace de Google, con su propia
// llave, y levanta otra copia de la API que confía en ella. No usa cuentas reales ni internet.
// Uso:  make api-google   (requiere make db)

import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { generateKeyPairSync, randomUUID, sign } from 'node:crypto';

const CLIENTE = 'prueba.apps.googleusercontent.com';
const API = 'http://127.0.0.1:3100';
let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};

const google = generateKeyPairSync('rsa', { modulusLength: 2048 });
const intruso = generateKeyPairSync('rsa', { modulusLength: 2048 });
const jwks = createServer((_, r) => {
  r.setHeader('cache-control', 'max-age=3600');
  r.end(JSON.stringify({ keys: [{ ...google.publicKey.export({ format: 'jwk' }), kid: 'k1', alg: 'RS256', use: 'sig' }] }));
}).listen(3199, '127.0.0.1');

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
const ahora = Math.floor(Date.now() / 1000);
function token(cambios = {}, { llave = google.privateKey, cabeza = {} } = {}) {
  const t = `${b64({ alg: 'RS256', kid: 'k1', typ: 'JWT', ...cabeza })}.${b64({
    iss: 'https://accounts.google.com', aud: CLIENTE, sub: '1', iat: ahora, exp: ahora + 3600,
    email: 'jefe@demo.tractotag.test', email_verified: true, hd: 'demo.tractotag.test', ...cambios })}`;
  return `${t}.${sign('RSA-SHA256', Buffer.from(t), llave).toString('base64url')}`;
}
async function entrar(id_token, ruta = '') {
  const r = await fetch(`${API}/v1/auth/google${ruta}`, { method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ id_token, dispositivo_id: randomUUID() }) });
  return { status: r.status, json: await r.json() };
}

const api = spawn('node', ['dist/main.js'], { stdio: 'inherit',
  env: { ...process.env, NODE_ENV: 'test', PORT: '3100', GOOGLE_CLIENT_ID: CLIENTE, GOOGLE_JWKS_URL: 'http://127.0.0.1:3199/' } });
try {
  for (let i = 0; ; i++) {
    if (await fetch(`${API}/health`).then((r) => r.ok, () => false)) break;
    if (i > 60) throw new Error('la API no levantó');
    await new Promise((r) => setTimeout(r, 250));
  }
  console.log('Ingreso con Google');
  const bien = await entrar(token());
  ok(bien.status === 200 && bien.json.usuario.rol === 'jefe_taller', 'entra con el correo que registró su administrador');
  const flota = await fetch(`${API}/v1/vehiculos`, { headers: { authorization: `Bearer ${bien.json.token_acceso}` } });
  ok(flota.status === 200, 'y la sesión sirve');
  ok((await entrar(token({ email: 'JEFE@demo.tractotag.test' }))).status === 200, 'sin distinguir mayúsculas');
  const casos = [
    ['firmado por otro', token({}, { llave: intruso.privateKey })],
    ['para otra app', token({ aud: 'otra.apps.googleusercontent.com' })],
    ['de otro emisor', token({ iss: 'https://ejemplo.com' })],
    ['vencido', token({ iat: ahora - 7200, exp: ahora - 3600 })],
    ['con el correo sin verificar', token({ email_verified: false })],
    ['de un correo que Google no administra', token({ hd: undefined })],
    ['de otra organización', token({ hd: 'ejemplo.com' })],
    ['con alg none', token({}, { cabeza: { alg: 'none' } })],
    ['con llave desconocida', token({}, { cabeza: { kid: 'k9' } })],
    ['mal formado', 'a.b.c'],
  ];
  for (const [que, t] of casos) ok((await entrar(t)).status === 401, `rechaza un token ${que}`);

  console.log('Plan individual');
  const correo = `dueno${ahora}@gmail.com`;
  const suyo = token({ email: correo, hd: undefined, name: 'Pedro Dueño' });
  ok((await entrar(suyo)).status === 404, 'un correo sin registrar responde 404 y no crea nada');
  ok((await entrar(token({ email: correo, hd: undefined }, { llave: intruso.privateKey }), '/registro')).status === 401, 'no registra un token falso');
  const altas = await Promise.all([entrar(suyo, '/registro'), entrar(suyo, '/registro')]);
  ok(altas.map((a) => a.status).sort().join() === '201,409', 'dos toques seguidos crean una sola cuenta');
  const alta = altas.find((a) => a.status === 201);
  ok(alta.json.usuario.plan === 'individual' && alta.json.usuario.nombre === 'Pedro Dueño', 'queda con plan individual y su nombre');
  const de = async (metodo, ruta, cuerpo) => {
    const r = await fetch(`${API}/v1${ruta}`, { method: metodo, body: cuerpo && JSON.stringify(cuerpo),
      headers: { authorization: `Bearer ${alta.json.token_acceso}`, ...(cuerpo ? { 'content-type': 'application/json' } : {}) } });
    return { status: r.status, json: await r.json() };
  };
  const nuevo = (tipo, placa) => de('POST', '/vehiculos', { tipo, placa, configuracion: '3S2', km_inicial: 1000 });
  ok((await nuevo('tractocamion', 'IND101')).status === 201, 'registra su tractocamión');
  const otro = await nuevo('tractocamion', 'IND102');
  ok(otro.status === 400 && otro.json.detail.includes('un solo vehículo con motor'), 'un segundo se rechaza y dice por qué');
  const bus = await de('POST', '/vehiculos', { tipo: 'bus', placa: 'IND103', configuracion: 'B2', km_inicial: 1000 });
  ok(bus.status === 400 && bus.json.detail.includes('un solo vehículo con motor'), 'un bus tampoco: cuenta cualquier vehículo con motor');
  ok((await nuevo('remolque', 'IND103')).status === 201, 'y un remolque');
  const { json: { cambios } } = await de('GET', '/sync/pull?cursor=0&limite=2000');
  ok(cambios.vehiculos.length === 2 && cambios.usuarios.length === 1 && cambios.tareas_programadas.length > 0, 'recibe solo lo suyo, con sus primeras tareas');
  ok((await de('POST', '/usuarios', { nombre: 'x', telefono: '3000000097', rol: 'conductor', clave: 'clave-inicial-1' })).status === 403, 'no agrega más personas');
  const r2 = await fetch(`${API}/v1/auth/refresh`, { method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ refresh_token: alta.json.refresh_token }) }).then((r) => r.json());
  ok(r2.usuario.plan === 'individual', 'al renovar la sesión conserva el plan');
  ok((await entrar(suyo)).status === 200, 'y vuelve a entrar con Google');
} finally {
  api.kill();
  jwks.close();
}
console.log(fallas ? `\n${fallas} FALLAS` : '\nGOOGLE OK');
process.exit(fallas ? 1 : 0);
