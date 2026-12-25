// Conector para el Claude del usuario (RF-45, ADR 027), con el cliente oficial del protocolo. Levanta otra copia de la API.
// Uso:  make api-conector   (requiere make db)

import { spawn } from 'node:child_process';
import { createHash, randomBytes, randomInt } from 'node:crypto';
import { auth, Client, StreamableHTTPClientTransport, UnauthorizedError } from '@modelcontextprotocol/client';

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};
const BASE = 'http://localhost:3105';
const MCP = `${BASE}/mcp`;
const REGRESO = 'http://localhost:41999/callback';
const clave = 'clave-de-prueba-1';
const b64 = (b) => Buffer.from(b).toString('base64url');

async function llamar(metodo, ruta, cuerpo, token) {
  const r = await fetch(BASE + ruta, { method: metodo, redirect: 'manual', body: cuerpo && (cuerpo instanceof URLSearchParams ? cuerpo : JSON.stringify(cuerpo)),
    headers: { ...(cuerpo && !(cuerpo instanceof URLSearchParams) ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) } });
  const t = await r.text();
  let json = null;
  try { json = JSON.parse(t); } catch { /* una página */ }
  return { status: r.status, json, texto: t, headers: r.headers };
}
// Lo que hace Claude: guarda lo que le dan y abre la página de permiso. Aquí la "persona" la llena de una vez.
function proveedor(persona) {
  const g = {};
  return {
    g,
    redirectUrl: REGRESO,
    clientMetadata: { client_name: 'Prueba', redirect_uris: [REGRESO], token_endpoint_auth_method: 'none', grant_types: ['authorization_code', 'refresh_token'], response_types: ['code'] },
    state: () => 'estado-1',
    clientInformation: () => g.cliente,
    saveClientInformation: (c) => { g.cliente = c; },
    tokens: () => g.tokens,
    saveTokens: (t) => { g.tokens = t; },
    saveCodeVerifier: (v) => { g.verificador = v; },
    codeVerifier: () => g.verificador,
    saveDiscoveryState: (d) => { g.descubierto = d; },
    discoveryState: () => g.descubierto,
    redirectToAuthorization: async (url) => {
      g.url = url;
      const pagina = await llamar('GET', url.pathname + url.search);
      g.pagina = pagina;
      const r = await llamar('POST', '/conectar/entrar', { ...Object.fromEntries(url.searchParams), usuario: persona, clave });
      g.respuesta = r;
      g.volver = r.json?.volver && new URL(r.json.volver);
    },
  };
}
async function conectar(p, opciones = {}) {
  const transporte = new StreamableHTTPClientTransport(new URL(MCP), { authProvider: p });
  const c = new Client({ name: 'prueba', version: '1.0.0' }, opciones);
  await c.connect(transporte);
  return c;
}
const usar = async (c, name, args = {}) => {
  const r = await c.callTool({ name, arguments: args });
  return { error: r.isError === true, texto: r.content[0].text, json: r.isError ? null : JSON.parse(r.content[0].text) };
};

const api = spawn('node', ['dist/main.js'], { stdio: 'inherit', env: { ...process.env, NODE_ENV: 'test', PORT: '3105', REGISTRO_ABIERTO: '1', COBROS: '0', URL_PUBLICA: BASE } });
try {
  for (let i = 0; ; i++) {
    if (await fetch(`${BASE}/health`).then((r) => r.ok, () => false)) break;
    if (i > 60) throw new Error('la API no levantó');
    await new Promise((r) => setTimeout(r, 250));
  }
  const empresa = async (nombre) => {
    const n = String(randomInt(100000000, 999999999));
    const pesos = [41, 37, 29, 23, 19, 17, 13, 7, 3];
    const r = [...n].reduce((s, c, i) => s + c * pesos[i], 0) % 11;
    const correo = `conector${n}@prueba.test`;
    const alta = await llamar('POST', '/v1/auth/registro', { empresa: nombre, nit: `${n}-${r < 2 ? r : 11 - r}`, nombre: 'Pilar', correo, clave });
    return { n, correo, token: alta.json.token_acceso };
  };
  const [una, otra] = [await empresa('Transportes Conector'), await empresa('Otra Empresa')];
  for (const rol of ['conductor', 'tecnico', 'jefe_taller']) {
    await llamar('POST', '/v1/usuarios', { nombre: rol, correo: `${rol}${una.n}@prueba.test`, rol, clave }, una.token);
  }

  console.log('Encontrar el permiso');
  const sin = await llamar('POST', '/mcp', { jsonrpc: '2.0', id: 1, method: 'tools/list' });
  const meta = /resource_metadata="([^"]+)"/.exec(sin.headers.get('www-authenticate') ?? '')?.[1];
  ok(sin.status === 401 && meta === `${BASE}/.well-known/oauth-protected-resource/mcp`, 'sin permiso responde 401 y dice dónde pedirlo');
  ok((await llamar('GET', new URL(meta).pathname)).json.resource === MCP, 'la dirección publicada es la que escribe la persona');

  console.log('Dar permiso');
  const p = proveedor(una.correo);
  let pidio = false;
  try { await conectar(p); } catch (e) { pidio = e instanceof UnauthorizedError; }
  ok(pidio && p.g.pagina.status === 200 && p.g.pagina.texto.includes('Registrar vehículos'), 'el cliente oficial llega a la página y ella dice qué se permite');
  ok(/frame-ancestors 'none'/.test(p.g.pagina.headers.get('content-security-policy')), 'la página no se puede meter dentro de otra');
  ok(p.g.volver?.searchParams.get('state') === 'estado-1' && p.g.volver.searchParams.get('iss') === BASE, 'vuelve a Claude con su estado');
  const codigo = p.g.volver.searchParams.get('code');
  const canje = (cambios = {}) => new URLSearchParams({ grant_type: 'authorization_code', code: codigo, redirect_uri: REGRESO, client_id: p.g.cliente.client_id,
    code_verifier: p.g.verificador, resource: MCP, ...cambios });
  ok((await llamar('POST', '/conectar/token', canje({ code_verifier: 'x'.repeat(43) }))).json.error === 'invalid_grant', 'el código no sirve sin la prueba de quien lo pidió');
  ok((await llamar('POST', '/conectar/token', canje({ redirect_uri: 'http://localhost:41999/otra' }))).status === 400, 'ni con otra dirección de regreso');
  ok(await auth(p, { serverUrl: MCP, authorizationCode: codigo, iss: BASE }) === 'AUTHORIZED', 'el cliente cambia el código por el permiso');

  console.log('Usarlo');
  const c = await conectar(p);
  const { tools } = await c.listTools();
  ok(tools.map((t) => t.name).sort().join() === 'listar_vehiculos,registrar_vehiculos,ver_cuenta', 'ofrece tres herramientas y nada que edite o borre');
  ok(tools.every((t) => t.title && t.annotations?.readOnlyHint === (t.name !== 'registrar_vehiculos')), 'dice cuáles solo leen');
  ok((await usar(c, 'ver_cuenta')).json.empresa === 'Transportes Conector', 'dice a qué empresa entró');
  const letras = () => String.fromCharCode(...Array.from({ length: 3 }, () => randomInt(65, 91)));
  const placa = () => `${letras()}${randomInt(100, 1000)}`;
  const [t1, r1, b1, x1] = [placa(), `R${randomInt(10000, 99999)}`, placa(), placa()];
  const lote = [
    { tipo: 'tractocamion', placa: `${t1.slice(0, 3).toLowerCase()}-${t1.slice(3)}`, suspension: 'neumatica', km: 152040, combustible: 'diesel', marca: 'Kenworth', anio: 2019 },
    { tipo: 'remolque', placa: r1, suspension: 'ballesta', configuracion: 'S3' },
    { tipo: 'bus', placa: b1, suspension: 'neumatica', km: 80000, combustible: 'gas', configuracion: 'B3', frenos: 'aire' },
    { tipo: 'camion', placa: x1, km: 10 },
    { tipo: 'remolque', placa: `R${x1.slice(3)}00`, suspension: 'ballesta' },
    { tipo: 'tractocamion', placa: r1, suspension: 'ballesta', km: 1, combustible: 'diesel' },
  ];
  const alta = (await usar(c, 'registrar_vehiculos', { vehiculos: lote })).json;
  ok(alta.registrados === 3 && alta.resultados[0].placa === t1, 'registra los que están completos y limpia la placa');
  ok(alta.resultados[3].motivo?.includes('suspension, combustible, configuracion, frenos'), 'dice qué falta en vez de suponerlo');
  ok(alta.resultados[4].motivo?.includes('Falta: configuracion'), 'también los ejes de un remolque');
  ok(alta.resultados[5].resultado === 'ya_existia', 'una placa repetida en el mismo archivo no entra dos veces');
  const otravez = (await usar(c, 'registrar_vehiculos', { vehiculos: lote.slice(0, 3) })).json;
  ok(otravez.registrados === 0 && otravez.resultados.every((r) => r.resultado === 'ya_existia'), 'repetir no duplica');
  const flota = (await llamar('GET', '/v1/vehiculos', null, una.token)).json.datos;
  const tracto = flota.find((v) => v.placa === t1);
  ok(flota.length === 3 && tracto.km_actual === 152040 && tracto.configuracion === '3S2' && tracto.marca === 'Kenworth', 'quedan en la app con sus datos');
  const ficha = (await llamar('GET', `/v1/vehiculos/${tracto.id}`, null, una.token)).json;
  const ficharem = (await llamar('GET', `/v1/vehiculos/${flota.find((v) => v.placa === r1).id}`, null, una.token)).json;
  ok(ficha.posiciones.length > 0 && ficharem.posiciones.some((x) => x.eje === 3), 'y con sus posiciones, también el tercer eje del remolque');
  ok((await usar(c, 'listar_vehiculos')).json.vehiculos.length === 3, 'la lista las muestra');
  const nuevoProtocolo = await conectar(p, { versionNegotiation: { mode: 'auto' } });
  ok(c.getNegotiatedProtocolVersion() < '2026' && nuevoProtocolo.getNegotiatedProtocolVersion() >= '2026'
    && (await usar(nuevoProtocolo, 'ver_cuenta')).json.vehiculos_activos === 3, 'sirve con el protocolo anterior y con el nuevo');
  const invalido = await c.callTool({ name: 'registrar_vehiculos', arguments: { vehiculos: [{ tipo: 'moto', placa: 'ABC123' }] } }).then((r) => r.isError === true, () => true);
  ok(invalido, 'rechaza un tipo de vehículo que no existe');

  console.log('Cada quien en lo suyo');
  ok((await llamar('GET', '/v1/vehiculos', null, p.g.tokens.access_token)).status === 401, 'el permiso de Claude no sirve en la app');
  ok((await llamar('POST', '/mcp', { jsonrpc: '2.0', id: 1, method: 'tools/list' }, una.token)).status === 401, 'el permiso de la app no sirve en el conector');
  ok((await llamar('POST', '/v1/auth/refresh', { refresh_token: p.g.tokens.refresh_token })).status === 401, 'ni la renovación de uno en el otro');
  const p2 = proveedor(otra.correo);
  await conectar(p2).catch(() => {});
  await auth(p2, { serverUrl: MCP, authorizationCode: p2.g.volver.searchParams.get('code'), iss: BASE });
  const c2 = await conectar(p2);
  ok((await usar(c2, 'listar_vehiculos')).json.vehiculos.length === 0, 'otra empresa no ve estos vehículos');
  for (const rol of ['conductor', 'tecnico']) {
    const q = proveedor(`${rol}${una.n}@prueba.test`);
    await conectar(q).catch(() => {});
    ok(q.g.respuesta.status === 403 && !q.g.volver, `el ${rol} no puede conectar Claude`);
  }
  const jefe = proveedor(`jefe_taller${una.n}@prueba.test`);
  await conectar(jefe).catch(() => {});
  ok(Boolean(jefe.g.volver?.searchParams.get('code')), 'el jefe de taller sí');

  console.log('Páginas falsas');
  for (const mala of ['https://malo.test/callback', 'https://claude.ai.malo.test/api/mcp/auth_callback', 'http://localhost.malo.test/callback', 'http://localhost:1@malo.test/callback', 'javascript:alert(1)']) {
    ok((await llamar('POST', '/conectar/registro', { redirect_uris: [mala] })).status === 400, `no admite volver a ${mala}`);
  }
  const web = (await llamar('POST', '/conectar/registro', { redirect_uris: ['https://claude.ai/api/mcp/auth_callback'] })).json.client_id;
  const consulta = (cambios) => `/conectar?${new URLSearchParams({ response_type: 'code', client_id: web, redirect_uri: 'https://claude.ai/api/mcp/auth_callback',
    code_challenge: b64(createHash('sha256').update(randomBytes(32)).digest()), code_challenge_method: 'S256', resource: MCP, ...cambios })}`;
  const buena = await llamar('GET', consulta({}));
  ok(buena.status === 200 && buena.texto.includes('claude.ai'), 'admite claude.ai');
  ok((await llamar('GET', consulta({ redirect_uri: REGRESO }))).status === 400, 'un cliente no puede volver a donde no se registró');
  ok((await llamar('GET', consulta({ code_challenge_method: 'plain' }))).status === 400, 'exige la prueba PKCE');
  ok((await llamar('GET', consulta({ client_id: una.token }))).status === 400, 'un token no sirve como identificador');
  ok((await llamar('GET', consulta({ resource: 'https://otro.test/mcp' }))).status === 400, 'no da permisos para otro servidor');
  const ajeno = await fetch(MCP, { method: 'POST', headers: { origin: 'https://malo.test', authorization: `Bearer ${p.g.tokens.access_token}`, 'content-type': 'application/json' }, body: '{}' });
  ok(ajeno.status === 403, 'otra página no puede usar el conector desde el navegador');

  ok((await llamar('POST', '/v1/auth/login', new URLSearchParams({ usuario: una.correo, clave }))).status === 415, 'el resto de la API sigue sin aceptar formularios');

  console.log('Renovar y quitar');
  const antes = p.g.tokens;
  const renovar = (t) => llamar('POST', '/conectar/token', new URLSearchParams({ grant_type: 'refresh_token', refresh_token: t, client_id: p.g.cliente.client_id }));
  const nuevo = await renovar(antes.refresh_token);
  ok(nuevo.status === 200 && nuevo.json.refresh_token !== antes.refresh_token, 'el permiso se renueva solo');
  ok((await llamar('POST', '/conectar/token', new URLSearchParams({ grant_type: 'refresh_token', refresh_token: nuevo.json.refresh_token, client_id: web }))).status === 400, 'otro programa no puede renovarlo');
  ok((await llamar('POST', '/v1/auth/clave', { actual: clave, nueva: 'otra-clave-de-prueba-2' }, una.token)).status === 204
    && (await renovar(nuevo.json.refresh_token)).json.error === 'invalid_grant', 'cambiar la contraseña le quita el permiso a Claude');
  const cod2 = p2.g.volver.searchParams.get('code');
  const repetido = await llamar('POST', '/conectar/token', new URLSearchParams({ grant_type: 'authorization_code', code: cod2, redirect_uri: REGRESO,
    client_id: p2.g.cliente.client_id, code_verifier: p2.g.verificador }));
  const despues = await llamar('POST', '/conectar/token', new URLSearchParams({ grant_type: 'refresh_token', refresh_token: p2.g.tokens.refresh_token, client_id: p2.g.cliente.client_id }));
  ok(repetido.status === 400 && despues.status === 400, 'usar dos veces un código cierra el permiso');
  console.log(fallas ? `CONECTOR: ${fallas} fallas` : 'CONECTOR OK');
} finally {
  api.kill();
}
process.exitCode = fallas ? 1 : 0;
