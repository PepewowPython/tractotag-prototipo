// Prueba de aislamiento entre empresas contra la API corriendo (condición del consejo antes de S1).
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/aislamiento.mjs
// Requiere la base con las semillas ficticias (make db). Escribe lecturas de km de prueba.

import { randomUUID } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const EMPRESA = { A: '00000000-0000-7000-8000-000000000001', B: '00000000-0000-7000-8000-000000000002' };
const TRACTO = { A: '00000000-0000-7000-8000-000000001001', B: '00000000-0000-7000-8000-000000002001' };
const CONCURRENTES = 50;

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};

async function llamar(metodo, ruta, { token, cuerpo, encabezados = {} } = {}) {
  const r = await fetch(`${API}${ruta}`, {
    method: metodo,
    headers: {
      ...(cuerpo ? { 'content-type': 'application/json' } : {}),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      ...encabezados,
    },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await r.text();
  return { status: r.status, json: texto ? JSON.parse(texto) : null };
}

async function login(usuario) {
  const dispositivo = randomUUID();
  const r = await llamar('POST', '/v1/auth/login', { cuerpo: { usuario, clave: CLAVE, dispositivo_id: dispositivo } });
  if (r.status !== 200) throw new Error(`login de ${usuario} respondió ${r.status}: ${JSON.stringify(r.json)}`);
  return { token: r.json.token_acceso, refresh: r.json.refresh_token, dispositivo, usuario: r.json.usuario };
}

// Todas las filas de un pull deben ser de la empresa esperada.
function filasAjenas(pull, empresa) {
  let ajenas = 0;
  for (const [tabla, filas] of Object.entries(pull.cambios ?? {})) {
    for (const f of filas) {
      const de = tabla === 'empresas' ? f.id : f.empresa_id;
      if (de !== empresa) ajenas++;
    }
  }
  return ajenas;
}

function lecturaKm(sesion, tracto, km) {
  return {
    lote_id: randomUUID(),
    dispositivo_id: sesion.dispositivo,
    cambios: [{ tabla: 'lecturas_km', operacion: 'insert', id: randomUUID(), hecho_en: new Date().toISOString(),
                datos: { vehiculo_id: tracto, km, leido_en: new Date().toISOString() } }],
  };
}

async function main() {
  console.log(`Prueba de aislamiento contra ${API}`);
  const salud = await llamar('GET', '/health');
  ok(salud.status === 200, 'la API responde /health');

  console.log('\nAutenticación');
  ok((await llamar('POST', '/v1/auth/login', { cuerpo: { usuario: 'jefe@demo.tractotag.test', clave: 'mala' } })).status === 401,
     'clave incorrecta → 401');
  ok((await llamar('GET', '/v1/sync/pull?cursor=0')).status === 401, 'pull sin token → 401');
  const falso = 'eyJhbGciOiJub25lIn0.' + Buffer.from(JSON.stringify({ sub: 'x', emp: EMPRESA.A, rol: 'administrador', typ: 'acceso' })).toString('base64url') + '.';
  ok((await llamar('GET', '/v1/sync/pull?cursor=0', { token: falso })).status === 401, 'token sin firma (alg none) → 401');

  const A = await login('jefe@demo.tractotag.test');
  const B = await login('jefe@prueba.tractotag.test');
  ok(A.usuario.empresa_id === EMPRESA.A && B.usuario.empresa_id === EMPRESA.B, 'cada jefe entra a su empresa');
  ok((await llamar('GET', '/v1/sync/pull?cursor=0', { token: A.refresh })).status === 401, 'el refresh token no sirve como token de acceso');
  const renovado = await llamar('POST', '/v1/auth/refresh', { cuerpo: { refresh_token: A.refresh } });
  ok(renovado.status === 200 && renovado.json.usuario.empresa_id === EMPRESA.A, 'refresh entrega tokens nuevos de la misma empresa');

  console.log('\nEl cliente no puede elegir la empresa');
  const conEncabezado = await llamar('GET', '/v1/sync/pull?cursor=0&limite=2000', {
    token: B.token, encabezados: { 'x-empresa-id': EMPRESA.A },
  });
  ok(conEncabezado.status === 200 && filasAjenas(conEncabezado.json, EMPRESA.B) === 0,
     'el encabezado x-empresa-id se ignora: B sigue viendo solo lo suyo');
  const ajeno = await llamar('POST', '/v1/sync/push', { token: A.token, cuerpo: lecturaKm(A, TRACTO.B, 999999) });
  ok(ajeno.status === 200 && ajeno.json.aplicados === 0 && ajeno.json.rechazados.length === 1,
     'A no puede registrar km en un vehículo de B');
  const otroCelular = await llamar('POST', '/v1/sync/push', { token: A.token, cuerpo: { ...lecturaKm(A, TRACTO.A, 1), dispositivo_id: B.dispositivo } });
  ok(otroCelular.status === 403, 'A no puede enviar con el celular de B → 403');

  console.log(`\n${CONCURRENTES} peticiones concurrentes de las dos empresas por el mismo pool`);
  let kmA = 500000, kmB = 700000;
  const tareas = Array.from({ length: CONCURRENTES }, (_, i) => {
    const s = i % 2 === 0 ? 'A' : 'B';
    const sesion = s === 'A' ? A : B;
    if (i % 4 < 2) {
      return llamar('GET', '/v1/sync/pull?cursor=0&limite=2000', { token: sesion.token }).then((r) => ({ s, tipo: 'pull', r }));
    }
    const km = s === 'A' ? ++kmA : ++kmB;
    return llamar('POST', '/v1/sync/push', { token: sesion.token, cuerpo: lecturaKm(sesion, TRACTO[s], km) })
      .then((r) => ({ s, tipo: 'push', r }));
  });
  const resultados = await Promise.all(tareas);
  const errores = resultados.filter((x) => x.r.status !== 200);
  ok(errores.length === 0, `todas respondieron 200 (${errores.map((e) => e.r.status).join(',') || 'sin errores'})`);
  const fugas = resultados.filter((x) => x.tipo === 'pull').reduce((n, x) => n + filasAjenas(x.r.json, EMPRESA[x.s]), 0);
  ok(fugas === 0, `ningún pull trajo filas de la otra empresa (${fugas} ajenas)`);
  ok(resultados.filter((x) => x.tipo === 'push').every((x) => x.r.json.aplicados === 1), 'cada push aplicó su lectura');

  console.log('\nIdempotencia');
  const lote = lecturaKm(A, TRACTO.A, ++kmA);
  const p1 = await llamar('POST', '/v1/sync/push', { token: A.token, cuerpo: lote });
  const p2 = await llamar('POST', '/v1/sync/push', { token: A.token, cuerpo: lote });
  ok(JSON.stringify(p1.json) === JSON.stringify(p2.json) && p1.json.aplicados === 1, 'reenviar el mismo lote devuelve lo mismo');

  console.log(fallas ? `\n${fallas} FALLAS` : '\nAISLAMIENTO OK');
  process.exit(fallas ? 1 : 0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
