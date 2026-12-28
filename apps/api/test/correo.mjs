// Códigos por correo (RF-46, RF-47, ADR 029): recuperar la contraseña y comprobar el correo al registrarse. Los recibe un servidor de
// correo simulado, dentro de esta prueba: no sale ninguno. Adelanta la hora de los pedidos con el usuario dueño de la base.
// Uso:  make api-correo   (requiere make db)

import { spawn, spawnSync } from 'node:child_process';
import { randomInt, randomUUID } from 'node:crypto';
import { createServer } from 'node:net';
import pg from 'pg';

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};

// Lo mínimo de SMTP. Con rechazar en 'antes' responde 451 (temporal) una vez.
const buzon = [];
let fallarUna = false;
const smtp = createServer((s) => {
  let datos = null, resto = '', para = [];
  s.on('error', () => {});
  s.write('220 prueba\r\n');
  s.on('data', (b) => {
    resto += b;
    for (let i; (i = resto.indexOf('\r\n')) >= 0;) {
      const l = resto.slice(0, i);
      resto = resto.slice(i + 2);
      if (datos !== null) {
        if (l === '.') { buzon.push({ para, crudo: datos }); datos = null; para = []; s.write('250 ok\r\n'); } else datos += `${l}\r\n`;
      } else if (/^EHLO/i.test(l)) s.write('250 prueba\r\n');
      else if (/^MAIL/i.test(l) && fallarUna) { fallarUna = false; s.write('451 luego\r\n'); }
      else if (/^RCPT/i.test(l)) { para.push(l.match(/<(.*)>/)[1]); s.write('250 ok\r\n'); }
      else if (/^DATA/i.test(l)) { datos = ''; s.write('354 siga\r\n'); }
      else if (/^QUIT/i.test(l)) s.end('221 chao\r\n');
      else s.write('250 ok\r\n');
    }
  });
});
const qp = (t) => Buffer.from(t.replace(/=\r\n/g, '').replace(/=([0-9A-F]{2})/g, (_, h) => String.fromCharCode(parseInt(h, 16))), 'latin1').toString('utf8');
const espera = (ms) => new Promise((r) => setTimeout(r, ms));
// El siguiente correo para esa dirección, o null si no llega.
async function llega(para, ms = 5000) {
  for (let t = 0; t < ms; t += 50) {
    const i = buzon.findIndex((m) => m.para.includes(para));
    if (i >= 0) {
      const [m] = buzon.splice(i, 1);
      const parte = m.crudo.split(/Content-Type: text\/html/i)[0].split(/Content-Type: text\/plain[^\r]*\r\n/i)[1];
      const [cab, ...cuerpo] = parte.split('\r\n\r\n');
      const crudo = cuerpo.join('\r\n\r\n').split('\r\n--')[0];
      const texto = /base64/i.test(cab) ? Buffer.from(crudo, 'base64').toString('utf8') : qp(crudo);
      return { ...m, texto, codigos: [...texto.matchAll(/\b\d{6}\b/g)].map((x) => x[0]) };
    }
    await espera(50);
  }
  return null;
}

const entorno = { ...process.env, NODE_ENV: 'test', REGISTRO_ABIERTO: '1', SMTP_URL: 'smtp://127.0.0.1:2525', CORREO_DE: 'Tractotag <no-responder@prueba.test>' };
const copia = (puerto, extra) => spawn('node', ['dist/main.js'], { stdio: ['ignore', 'inherit', 'inherit'], env: { ...entorno, PORT: String(puerto), ...extra } });
async function lista(puerto) {
  for (let i = 0; i < 60; i++) {
    if (await fetch(`http://127.0.0.1:${puerto}/health`).then((r) => r.ok, () => false)) return;
    await espera(250);
  }
  throw new Error('la API no levantó');
}
async function llamar(metodo, ruta, cuerpo, token, puerto = 3105) {
  const r = await fetch(`http://127.0.0.1:${puerto}/v1${ruta}`, { method: metodo, body: cuerpo && JSON.stringify(cuerpo),
    headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) } });
  const t = await r.text();
  return { status: r.status, json: t ? JSON.parse(t) : null };
}
function conDigito(n) {
  const p = [41, 37, 29, 23, 19, 17, 13, 7, 3];
  const r = [...n].reduce((s, c, i) => s + c * p[i], 0) % 11;
  return `${n}-${r < 2 ? r : 11 - r}`;
}

smtp.listen(2525, '127.0.0.1');
const apis = [copia(3105, {}), copia(3106, { SMTP_URL: '', CORREO_DE: '' })];
const dueno = new pg.Client({ connectionString: process.env.DUENO_URL });
try {
  await Promise.all([lista(3105), lista(3106), dueno.connect()]);
  // Como si los pedidos hubieran sido hace 2 minutos: se puede pedir otro y los códigos siguen sirviendo.
  const pasan = (t = '2 minutes') => dueno.query('UPDATE tt.codigos_correo SET creado_en = creado_en - $1::interval', [t]);
  const limpiar = () => dueno.query('DELETE FROM tt.codigos_correo');
  await limpiar();
  const n = String(randomInt(100000000, 999999999));
  const correo = `pilar${n}@prueba.test`;
  const clave = 'clave-de-prueba-1';
  const pedir = (c, motivo, mas = {}, puerto) => llamar('POST', '/auth/codigo', { correo: c, motivo, ...mas }, null, puerto);
  const datos = { empresa: 'Correos & <Prueba>', nit: conDigito(n), nombre: 'Pilar Prueba', correo, clave };
  const registrar = (mas) => llamar('POST', '/auth/registro', { ...datos, dispositivo_id: randomUUID(), ...mas });
  const entrar = (usuario, c) => llamar('POST', '/auth/login', { usuario, clave: c, dispositivo_id: randomUUID() });
  const recuperar = (c, codigo, nueva) => llamar('POST', '/auth/recuperar', { correo: c, codigo, nueva });
  const otroCodigo = (c) => String((Number(c) + 1) % 1_000_000).padStart(6, '0');

  console.log('Configuración');
  ok((await llamar('GET', '/version')).json.correo === true && (await llamar('GET', '/version', null, null, 3106)).json.correo === false, 'la app sabe si el servidor envía correos');
  ok((await pedir(correo, 'clave', {}, 3106)).status === 503, 'sin correo configurado, lo dice');
  const arranca = (extra) => spawnSync('node', ['dist/main.js'], { env: { ...entorno, PORT: '3107', ...extra }, timeout: 8000 });
  ok(arranca({ NODE_ENV: 'production', SMTP_URL: '' }).stderr.toString().includes('SMTP_URL'), 'en producción no abre el registro sin correo');
  const { BORRADOR } = await import('../dist/legal/textos.js');
  if (BORRADOR) ok(arranca({ NODE_ENV: 'production' }).stderr.toString().includes('legal/datos.json'), 'ni con la política y los términos en borrador');
  ok(arranca({ CORREO_DE: '' }).stderr.toString().includes('CORREO_DE'), 'ni arranca sin remitente');

  console.log('Registro');
  ok((await registrar()).status === 400, 'sin código no crea la cuenta');
  ok((await pedir('pilar', 'registro')).status === 400 && (await pedir(correo, 'otro')).status === 400, 'rechaza un pedido mal hecho');
  ok((await pedir(correo.toUpperCase(), 'registro')).status === 202, 'pide el código');
  const m1 = await llega(correo);
  ok(m1?.codigos.length === 1 && m1.crudo.includes('no-responder@prueba.test'), 'llega un código al correo');
  ok(!m1.crudo.split('\r\n\r\n')[0].includes(m1.codigos[0]), 'que no se ve en el asunto');
  ok((await pedir(correo, 'registro')).status === 429, 'no deja pedir otro enseguida');
  ok((await registrar({ codigo: otroCodigo(m1.codigos[0]) })).status === 400, 'con otro código no crea la cuenta');
  ok((await registrar({ codigo: m1.codigos[0], correo: `otra${n}@prueba.test` })).status === 400, 'ni con el código de otro correo');
  const alta = await registrar({ codigo: ` ${m1.codigos[0].slice(0, 3)} ${m1.codigos[0].slice(3)} ` });
  ok(alta.status === 201, 'con el código correcto, aunque lleve espacios, la crea');
  const persona = `pedro${n}@prueba.test`;
  await pedir(persona, 'registro');
  const mp = await llega(persona);
  ok((await registrar({ codigo: mp.codigos[0], correo: persona })).status === 409, 'un NIT repetido no abre otra');
  ok((await registrar({ codigo: mp.codigos[0], correo: persona, nit: undefined, empresa: undefined, documento: { tipo: 'CC', numero: `1${n}` } })).status === 201, 'y el mismo código sirve al corregirlo');
  await pasan();
  ok((await pedir(correo, 'registro')).status === 202, 'con un correo que ya tiene cuenta responde lo mismo');
  const m2 = await llega(correo);
  ok(m2?.codigos.length === 0 && m2.texto.includes('ya tiene una'), 'y a ese correo le llega un aviso, sin código');

  console.log('Recuperar la contraseña');
  await pasan();
  const abierta = (await entrar(correo, clave)).json;
  const nadie = `nadie${n}@prueba.test`;
  const [si, no] = [await pedir(correo, 'clave'), await pedir(nadie, 'clave')];
  ok(si.status === 202 && no.status === 202 && JSON.stringify(si.json) === JSON.stringify(no.json), 'responde igual con y sin cuenta');
  ok((await pedir(correo, 'clave')).status === 429 && (await pedir(nadie, 'clave')).status === 429, 'y los límites son los mismos');
  const m3 = await llega(correo);
  ok(m3?.codigos.length === 1 && !(await llega(nadie, 600)), 'solo le llega a quien tiene cuenta');
  ok((await recuperar(correo, m3.codigos[0], 'corta')).status === 400, 'rechaza una contraseña corta');
  ok((await registrar({ codigo: m3.codigos[0], nit: conDigito(String(randomInt(100000000, 999999999))) })).status === 400, 'ese código no sirve para registrarse');
  ok((await recuperar(correo, m3.codigos[0], 'clave-nueva-22')).status === 204, 'con el código pone una nueva');
  ok((await entrar(correo, clave)).status === 401 && (await entrar(correo, 'clave-nueva-22')).status === 200, 'la vieja ya no sirve y la nueva sí');
  ok((await llamar('POST', '/auth/refresh', { refresh_token: abierta.refresh_token })).status === 401, 'y se cerraron las sesiones que tenía');
  ok((await recuperar(correo, m3.codigos[0], 'clave-nueva-33')).status === 400, 'el código no sirve dos veces');

  console.log('Límites');
  await pasan();
  await pedir(correo, 'clave');
  const viejo = (await llega(correo)).codigos[0];
  await pasan();
  await pedir(correo, 'clave');
  const m4 = (await llega(correo)).codigos[0];
  ok((await recuperar(correo, viejo, 'clave-nueva-33')).status === 400, 'pedir otro anula el anterior');
  for (let i = 0; i < 4; i++) await recuperar(correo, otroCodigo(m4), 'clave-nueva-33');
  ok((await recuperar(correo, m4, 'clave-nueva-33')).status === 400, 'a los 5 fallos se bloquea, aunque después sea el correcto');
  await limpiar();
  await pedir(correo, 'clave');
  const m5 = (await llega(correo)).codigos[0];
  await pasan('16 minutes');
  ok((await recuperar(correo, m5, 'clave-nueva-33')).status === 400, 'vence a los 15 minutos');
  await limpiar();
  await pedir(correo, 'clave');
  const m6 = (await llega(correo)).codigos[0];
  const juntos = await Promise.all([1, 2, 3].map((i) => recuperar(correo, m6, `clave-a-la-vez-${i}`)));
  ok(juntos.filter((r) => r.status === 204).length === 1, 'usado tres veces a la vez, sirve una');

  console.log('El mismo correo en dos empresas');
  await limpiar();
  await dueno.query('UPDATE tt.usuarios SET correo = $1 WHERE correo = $2', [correo, persona]);
  await pedir(correo, 'clave');
  const m7 = await llega(correo);
  ok(m7.codigos.length === 2 && m7.texto.includes('Correos & <Prueba>') && !m7.crudo.includes('<Prueba><br>'), 'llega un código para cada una, con su nombre');
  const deEmpresa = m7.texto.match(/Prueba>: (\d{6})/)[1];
  ok((await recuperar(correo, deEmpresa, 'clave-empresa-1')).status === 204, 'cambia la que eligió');
  const e = await entrar(correo, 'clave-empresa-1');
  ok(e.json?.usuario?.empresa_id === alta.json.usuario.empresa_id && (await entrar(correo, clave)).status === 200, 'y la otra sigue igual');
  ok((await recuperar(correo, m7.codigos.find((c) => c !== deEmpresa), 'clave-nueva-44')).status === 400, 'el código de la otra queda anulado');

  console.log('Idiomas y fallas');
  for (const [idioma, palabra] of [['es', 'contraseña nueva'], ['en', 'new password'], ['pt', 'senha nova'], ['de', 'neues Passwort'], ['fr', 'nouveau mot de passe'], ['xx', 'contraseña nueva']]) {
    await limpiar();
    await pedir(correo, 'clave', { idioma });
    ok((await llega(correo))?.texto.includes(palabra), `en ${idioma}`);
  }
  await limpiar();
  fallarUna = true;
  await pedir(correo, 'clave');
  ok(!!(await llega(correo, 8000)), 'si el servicio falla una vez, lo intenta de nuevo');
  const { rows } = await dueno.query('SELECT * FROM tt.codigos_correo');
  ok(rows.length > 0 && !JSON.stringify(rows).includes(n), 'la base no guarda el correo');
  await limpiar();
} finally {
  for (const a of apis) a.kill();
  smtp.close();
  await dueno.end();
}
console.log(fallas ? `\n${fallas} FALLAS` : '\nCORREO OK');
process.exit(fallas ? 1 : 0);
