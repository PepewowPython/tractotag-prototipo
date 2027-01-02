// Mecánico externo por trabajo (CAM-30) contra la API corriendo: código de un solo uso, qué ve, cotización con fotos y
// novedades, aprobar y rechazar, y que al terminar el trabajo se apaga todo.
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/externos.mjs
// Requiere la base con las semillas ficticias (make db). Crea su propio vehículo en cada corrida.

import { randomUUID, randomInt } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const sufijo = String(randomInt(100000, 999999));

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};

async function llamar(metodo, ruta, token, cuerpo, extra = {}) {
  const r = await fetch(`${API}${ruta}`, {
    method: metodo,
    headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}), ...extra },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await r.text();
  return { status: r.status, json: texto ? JSON.parse(texto) : null };
}

async function entrar(usuario) {
  const r = await llamar('POST', '/v1/auth/login', null, { usuario, clave: CLAVE, dispositivo_id: randomUUID() });
  if (r.status !== 200) throw new Error(`login de ${usuario} respondió ${r.status}`);
  return { token: r.json.token_acceso, id: r.json.usuario.id };
}

// Cada corrida usa una dirección distinta para el límite de intentos por dirección de la API.
const ip = `10.${randomInt(256)}.${randomInt(256)}.${randomInt(256)}`;
const activar = (codigo, dispositivo = randomUUID()) => llamar('POST', '/v1/auth/externo', null, { codigo, dispositivo_id: dispositivo }, { 'x-forwarded-for': ip });

const jefe = await entrar('jefe@demo.tractotag.test');
const tecnico = await entrar('tecnico@demo.tractotag.test');
const otra = await entrar('jefe@prueba.tractotag.test');
const vehiculo = (await llamar('POST', '/v1/vehiculos', jefe.token, { tipo: 'tractocamion', placa: `EXT${sufijo.slice(0, 3)}`, configuracion: '3S2', km_inicial: 5000 })).json;
const otroVehiculo = (await llamar('POST', '/v1/vehiculos', jefe.token, { tipo: 'remolque', placa: `EXR${sufijo.slice(0, 3)}` })).json;

console.log('Invitar');
const datos = { vehiculo_id: vehiculo.id, descripcion: 'Revisar caja, se salen los cambios', nombre: 'Taller Caja Fuerte', celular: '300 123 4567' };
ok((await llamar('POST', '/v1/trabajos-externos', tecnico.token, datos)).status === 403, 'un técnico no llama externos (403)');
ok((await llamar('POST', '/v1/trabajos-externos', jefe.token, { ...datos, celular: 'abc' })).status === 400, 'celular inválido (400)');
ok((await llamar('POST', '/v1/trabajos-externos', otra.token, datos)).status === 400, 'otra empresa no llama externos a este vehículo (400)');
const creado = await llamar('POST', '/v1/trabajos-externos', jefe.token, datos);
ok(creado.status === 201 && /^[A-Z2-9]{8}$/.test(creado.json.codigo) && creado.json.estado === 'invitado', 'el jefe abre el trabajo y recibe un código de 8');
ok(creado.json.celular === '3001234567' && creado.json.placa === vehiculo.placa, 'el trabajo guarda el celular sin espacios y la placa');
const trabajo = creado.json.id;
ok((await llamar('GET', `/v1/trabajos-externos/${trabajo}`, otra.token)).status === 404, 'otra empresa no ve el trabajo (404)');

console.log('Activar');
ok((await activar('AAAA')).status === 400, 'un código corto no sirve (400)');
ok((await activar('ZZZZZZZZ')).status === 400, 'un código inventado no sirve (400)');
const dispositivo = randomUUID();
const entrada = await activar(creado.json.codigo.toLowerCase().replace(/(....)/, '$1-'), dispositivo);
ok(entrada.status === 200 && entrada.json.usuario.rol === 'externo' && entrada.json.usuario.nombre === 'Taller Caja Fuerte',
  'el mecánico entra con el código, escrito en minúsculas y con guion');
ok((await activar(creado.json.codigo)).status === 400, 'el código sirve una sola vez (400)');
const ext = { token: entrada.json.token_acceso, refresh: entrada.json.refresh_token };

console.log('Qué ve');
for (const [ruta, que] of [['/v1/sync/pull?cursor=0', 'la sincronización'], ['/v1/vehiculos', 'la flota'], ['/v1/usuarios', 'los usuarios'],
  [`/v1/vehiculos/${otroVehiculo.id}`, 'otro vehículo'], [`/v1/trabajos-externos/${trabajo}`, 'la vista del jefe'], ['/v1/bitacora', 'la bitácora'],
  ['/v1/cuenta', 'la cuenta'], ['/v1/tareas/vencimientos', 'los vencimientos']]) {
  ok((await llamar('GET', ruta, ext.token)).status === 403, `no ve ${que} (403)`);
}
ok((await llamar('POST', '/v1/sync/push', ext.token, { lote_id: randomUUID(), dispositivo_id: dispositivo, cambios: [] })).status === 403, 'no envía por sincronización (403)');
ok((await llamar('POST', '/v1/fotos/subida', ext.token, { foto_id: randomUUID(), bytes: 10 })).status === 403, 'no sube fotos de la flota (403)');
ok((await llamar('POST', `/v1/vehiculos/${vehiculo.id}/km`, ext.token, { km: 6000 })).status === 403, 'no anota kilometraje (403)');
const suyo = await llamar('GET', '/v1/externo/trabajo', ext.token);
ok(suyo.status === 200 && suyo.json.placa === vehiculo.placa && suyo.json.llamado_por && suyo.json.celular === undefined,
  've su trabajo, la placa y quién lo llamó, sin el celular');
ok(!JSON.stringify(suyo.json).includes('costo') && !('proveedor_id' in suyo.json), 'no recibe costos ni proveedores');
ok((await llamar('GET', '/v1/externo/trabajo', jefe.token)).status === 403, 'el jefe no usa las rutas del externo (403)');

console.log('Cotizar');
const foto = randomUUID();
const subida = await llamar('POST', '/v1/externo/fotos', ext.token, { foto_id: foto, bytes: 4 });
ok(subida.status === 200 && subida.json.ruta.includes('/externos/'), 'anuncia una foto y recibe la URL para subirla');
const put = await fetch(subida.json.url, { method: 'PUT', headers: { 'content-type': 'image/jpeg' }, body: Buffer.from([0xff, 0xd8, 0xff, 0xe0]) });
ok(put.status === 204, 'sube la foto');
const sinMonto = await llamar('POST', '/v1/externo/cotizaciones', ext.token, { id: randomUUID(), mano_obra_cop: 0, repuestos_cop: 0 });
ok(sinMonto.status === 400, 'una cotización en cero no se manda (400)');
const c1 = randomUUID();
const cot = await llamar('POST', '/v1/externo/cotizaciones', ext.token, {
  id: c1, mano_obra_cop: 250000, repuestos_cop: 380000, detalle: 'Sincronizador de tercera y aceite de caja', dias_estimados: 2,
  novedades: ['Se sale la tercera', 'Fuga de aceite en el retén trasero'], fotos: [foto] });
ok(cot.status === 201 && cot.json.cotizaciones[0].estado === 'enviada' && cot.json.cotizaciones[0].total_cop === 630000, 'manda la cotización');
ok(cot.json.cotizaciones[0].fotos[0] === foto && cot.json.cotizaciones[0].novedades.length === 2, 'con su foto y sus dos novedades');
ok(cot.json.novedades.filter((n) => n.mia).length === 2, 'las novedades quedan en el vehículo');
const repetida = await llamar('POST', '/v1/externo/cotizaciones', ext.token, { id: c1, mano_obra_cop: 250000, repuestos_cop: 380000, novedades: ['Se sale la tercera'] });
ok(repetida.status === 201 && repetida.json.cotizaciones.length === 1 && repetida.json.novedades.filter((n) => n.mia).length === 2,
  'el mismo envío repetido no duplica nada');

console.log('Decidir');
const lista = await llamar('GET', '/v1/trabajos-externos', jefe.token);
ok(lista.json.datos.some((t) => t.id === trabajo && t.por_decidir === 1 && t.estado === 'activo'), 'el jefe ve el trabajo con una cotización por decidir');
const url = await llamar('GET', `/v1/trabajos-externos/fotos/${foto}/url`, jefe.token);
ok(url.status === 200 && (await fetch(url.json.url)).status === 200, 'el jefe ve la foto');
ok((await llamar('GET', `/v1/trabajos-externos/fotos/${foto}/url`, otra.token)).status === 404, 'otra empresa no ve la foto (404)');
ok((await llamar('POST', `/v1/trabajos-externos/cotizaciones/${c1}/decision`, ext.token, { aprobar: true })).status === 403, 'el mecánico no aprueba lo suyo (403)');
ok((await llamar('POST', `/v1/trabajos-externos/cotizaciones/${c1}/decision`, jefe.token, { aprobar: false })).status === 400, 'rechazar pide el motivo (400)');
const rechazo = await llamar('POST', `/v1/trabajos-externos/cotizaciones/${c1}/decision`, jefe.token, { aprobar: false, motivo: 'La mano de obra está alta' });
ok(rechazo.status === 200 && rechazo.json.cotizaciones[0].estado === 'rechazada', 'el jefe la rechaza con motivo');
ok((await llamar('GET', '/v1/externo/trabajo', ext.token)).json.cotizaciones[0].motivo === 'La mano de obra está alta', 'el mecánico ve el motivo');
const c2 = randomUUID();
await llamar('POST', '/v1/externo/cotizaciones', ext.token, { id: c2, mano_obra_cop: 180000, repuestos_cop: 380000 });
const aprobada = await llamar('POST', `/v1/trabajos-externos/cotizaciones/${c2}/decision`, jefe.token, { aprobar: true });
ok(aprobada.json.cotizaciones[0].estado === 'aprobada' && aprobada.json.cotizaciones[0].decidida_por, 'el jefe aprueba la segunda');
ok((await llamar('POST', `/v1/trabajos-externos/cotizaciones/${c2}/decision`, jefe.token, { aprobar: false, motivo: 'x' })).status === 409, 'no se decide dos veces (409)');
ok((await llamar('POST', '/v1/externo/termine', ext.token)).json.aviso_terminado, 'el mecánico avisa que terminó');

console.log('Terminar');
const renovado = await llamar('POST', '/v1/auth/refresh', null, { refresh_token: ext.refresh });
ok(renovado.status === 200, 'mientras el trabajo sigue, renueva la sesión');
await llamar('POST', `/v1/trabajos-externos/${trabajo}/terminar`, jefe.token, { motivo: 'Listo' });
ok((await llamar('POST', '/v1/auth/refresh', null, { refresh_token: renovado.json.refresh_token })).status === 401, 'terminado, ya no renueva (401)');
ok((await llamar('GET', '/v1/externo/trabajo', ext.token)).status === 401, 'terminado, el token que tenía ya no sirve (401)');
ok((await llamar('POST', `/v1/trabajos-externos/${trabajo}/alargar`, jefe.token, { dias: 2 })).status === 409, 'un trabajo terminado no se alarga (409)');
const usuarios = (await llamar('GET', '/v1/usuarios', (await entrar('admin@demo.tractotag.test')).token)).json;
const admin = await entrar('admin@demo.tractotag.test');
const mecanico = (usuarios.datos ?? usuarios).find?.((u) => u.rol === 'externo' && u.nombre === 'Taller Caja Fuerte');
if (mecanico) {
  ok((await llamar('PATCH', `/v1/usuarios/${mecanico.id}`, admin.token, { rol: 'tecnico', activo: true })).status === 400,
    'el administrador no lo vuelve técnico (400)');
}

console.log('Otro código');
const segundo = await llamar('POST', '/v1/trabajos-externos', jefe.token, { ...datos, descripcion: 'Aire acondicionado', dias: 1 });
const nuevo = await llamar('POST', `/v1/trabajos-externos/${segundo.json.id}/codigo`, jefe.token);
ok(nuevo.status === 200 && nuevo.json.codigo !== segundo.json.codigo, 'el jefe pide otro código');
ok((await activar(segundo.json.codigo)).status === 400, 'el código anterior ya no sirve');
ok((await activar(nuevo.json.codigo)).status === 200, 'el nuevo sí');
ok((await llamar('POST', `/v1/trabajos-externos/${segundo.json.id}/codigo`, jefe.token)).status === 409, 'activado, no se pide otro (409)');
await llamar('POST', `/v1/trabajos-externos/${segundo.json.id}/terminar`, jefe.token, {});

console.log(fallas === 0 ? '\nEXTERNOS OK' : `\n${fallas} FALLAS`);
process.exit(fallas === 0 ? 0 : 1);
