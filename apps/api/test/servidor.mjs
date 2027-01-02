// Conductor por vehículo, sesiones, usuarios, fotos, historiales y reportes contra la API corriendo
// (RF-09, RF-12, RF-13, RF-21, RF-22, RNF-08). Sin dependencias: solo Node 20+.
// Uso:  API_URL=http://127.0.0.1:3000 node test/servidor.mjs   (requiere make db)

import { randomUUID, randomInt } from 'node:crypto';
import { inflateRawSync } from 'node:zlib';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const sufijo = String(randomInt(100000, 999999));
const AHORA = new Date().toISOString();
const HOY = AHORA.slice(0, 10);

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};
const espera = (ms) => new Promise((r) => setTimeout(r, ms));

async function llamar(metodo, ruta, token, cuerpo) {
  const r = await fetch(`${API}${ruta}`, {
    method: metodo,
    headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await r.text();
  return { status: r.status, json: texto ? JSON.parse(texto) : null };
}
async function entrar(usuario, clave = CLAVE) {
  const dispositivo = randomUUID();
  const r = await llamar('POST', '/v1/auth/login', null, { usuario, clave, dispositivo_id: dispositivo });
  return { status: r.status, token: r.json?.token_acceso, refresh: r.json?.refresh_token, dispositivo, id: r.json?.usuario?.id };
}
const renovar = (refresh_token) => llamar('POST', '/v1/auth/refresh', null, { refresh_token });
async function enviar(s, ...cambios) {
  const r = await llamar('POST', '/v1/sync/push', s.token, { lote_id: randomUUID(), dispositivo_id: s.dispositivo,
    cambios: cambios.map(([tabla, operacion, id, datos]) => ({ tabla, operacion, id, datos, hecho_en: AHORA })) });
  return r.json;
}
async function bajar(s, desde = 0, limite = 2000) {
  const todo = {};
  let cursor = desde;
  for (let mas = true; mas;) {
    const r = await llamar('GET', `/v1/sync/pull?cursor=${cursor}&limite=${limite}`, s.token);
    if (r.status !== 200) return { status: r.status };
    for (const [t, filas] of Object.entries(r.json.cambios)) (todo[t] ??= []).push(...filas);
    cursor = r.json.siguiente_cursor;
    mas = r.json.hay_mas;
  }
  return { status: 200, cursor, ...todo };
}

const s = {
  admin: await entrar('admin@demo.tractotag.test'), jefe: await entrar('jefe@demo.tractotag.test'),
  tecnico: await entrar('tecnico@demo.tractotag.test'), otra: await entrar('jefe@prueba.tractotag.test'),
};

console.log('Usuarios (RF-22)');
const telefono = `31${sufijo}00`;
const nuevo = await llamar('POST', '/v1/usuarios', s.admin.token, { nombre: 'Conductor de prueba', telefono: `31${sufijo} 00`, rol: 'conductor', clave: 'clave-inicial-1' });
ok(nuevo.status === 201 && nuevo.json.telefono === telefono && !('hash_clave' in nuevo.json), 'el administrador crea un conductor; la respuesta no trae la clave');
const uid = nuevo.json.id;
ok((await llamar('POST', '/v1/usuarios', s.jefe.token, { nombre: 'x', telefono: '3000000099', rol: 'conductor', clave: 'clave-inicial-1' })).status === 403, 'el jefe no crea usuarios (403)');
ok((await llamar('POST', '/v1/usuarios', s.admin.token, { nombre: 'x', telefono, rol: 'conductor', clave: 'clave-inicial-1' })).status === 409, 'un teléfono repetido responde 409');
ok((await llamar('POST', '/v1/usuarios', s.admin.token, { nombre: 'x', telefono: '3000000098', rol: 'conductor', clave: 'corta' })).status === 400, 'una clave corta responde 400');
ok((await llamar('GET', '/v1/usuarios?rol=conductor', s.jefe.token)).json.datos.some((u) => u.id === uid), 'el jefe ve los conductores');
ok(!(await llamar('GET', '/v1/usuarios', s.otra.token)).json.datos.some((u) => u.id === uid), 'otra empresa no lo ve');
ok((await llamar('PATCH', `/v1/usuarios/${uid}`, s.otra.token, { nombre: 'x' })).status === 403
   && (await llamar('PATCH', `/v1/usuarios/${s.admin.id}`, s.admin.token, { activo: false })).status === 400, 'el administrador no se puede desactivar a sí mismo');

console.log('Sesiones (RNF-08)');
let c = await entrar(telefono, 'clave-inicial-1');
ok(c.status === 200, 'el conductor nuevo inicia sesión');
ok((await llamar('POST', '/v1/auth/politica', c.token, { version: 'v1' })).status === 204, 'acepta la política de datos');
ok((await llamar('POST', '/v1/auth/politica', c.token, { version: 'v2' })).status === 204, 'acepta un texto nuevo');
ok((await llamar('POST', '/v1/auth/politica', c.token)).status === 204, 'una app vieja no envía la versión');
ok((await llamar('POST', '/v1/auth/politica', c.token, { version: 'a b' })).status === 400, 'rechaza una versión mal escrita');
ok((await llamar('POST', '/v1/auth/politica', c.token, { version: 'v2', terminos: 'a b' })).status === 400, 'y unos términos mal escritos');
const r1 = await renovar(c.refresh);
const repetido = await renovar(c.refresh);
ok(r1.status === 200 && repetido.status === 200, 'un reintento inmediato con el mismo refresh token funciona (respuesta perdida)');
await espera(2500);
ok((await renovar(c.refresh)).status === 401, 'reutilizarlo después responde 401');
ok((await renovar(r1.json.refresh_token)).status === 401, 'y cierra toda la sesión');
c = await entrar(telefono, 'clave-inicial-1');
ok((await llamar('POST', '/v1/auth/logout', c.token)).status === 204 && (await renovar(c.refresh)).status === 401, 'cerrar sesión invalida el refresh token');
c = await entrar(telefono, 'clave-inicial-1');
ok((await llamar('POST', '/v1/auth/clave', c.token, { actual: 'otra', nueva: 'clave-nueva-123' })).status === 403, 'no cambia la clave sin la actual');
ok((await llamar('POST', '/v1/auth/clave', c.token, { actual: 'clave-inicial-1', nueva: 'clave-nueva-123' })).status === 204
   && (await renovar(c.refresh)).status === 401 && (await entrar(telefono, 'clave-inicial-1')).status === 401, 'cambiar la clave cierra las sesiones y anula la anterior');
c = await entrar(telefono, 'clave-nueva-123');
const intentos = await Promise.all(Array.from({ length: 15 }, () => entrar(`nadie${sufijo}`, 'x')));
ok(intentos.filter((r) => r.status === 401).length === 10 && intentos.filter((r) => r.status === 429).length === 5, 'tras 10 fallos, aun simultáneos, responde 429');
ok((await entrar(telefono, 'clave-nueva-123')).status === 200, 'los demás usuarios siguen entrando');
c = await entrar(telefono, 'clave-nueva-123');

console.log('Primeras tareas (RF-13) y conductor por vehículo (RF-22)');
const crear = async (tipo, placa) => (await llamar('POST', '/v1/vehiculos', s.jefe.token, { tipo, placa, configuracion: '3S2', km_inicial: 5000 })).json;
const tracto = await crear('tractocamion', `C${sufijo}`);
const remolque = await crear('remolque', `D${sufijo}`);
const ajeno = await crear('tractocamion', `E${sufijo}`);
let flota = await bajar(s.jefe);
const aceite = flota.plantillas_tarea.find((p) => p.codigo === 'T-ACE-MOT');
const iniciales = flota.tareas_programadas.filter((t) => t.vehiculo_id === tracto.id);
ok(iniciales.filter((t) => t.plantilla_id === aceite.id).length === 1
   && iniciales.find((t) => t.plantilla_id === aceite.id).vence_km === 5000 + aceite.intervalo_km, 'el vehículo nace con sus tareas programadas desde el km inicial');
const conDisparador = flota.plantillas_tarea.filter((p) => p.disparador).map((p) => p.id);
ok(!iniciales.some((t) => conDisparador.includes(t.plantilla_id)), 'las que nacen de un cambio de pieza no se programan');
ok((await bajar(c)).vehiculos === undefined, 'un conductor sin vehículo no descarga ninguno');
const antes = (await bajar(c)).cursor;
ok((await llamar('PATCH', `/v1/vehiculos/${tracto.id}`, s.jefe.token, { conductor_id: s.tecnico.id })).status === 400, 'no se asigna a quien no es conductor (400)');
ok((await llamar('PATCH', `/v1/vehiculos/${tracto.id}`, s.jefe.token, { conductor_id: uid })).json.conductor_id === uid, 'el jefe asigna el conductor');
ok((await bajar(c, antes)).status === 410, 'al conductor se le pide una carga inicial (410)');
let suyo = await bajar(c, 0, 20);
ok(suyo.vehiculos?.map((v) => v.id).join() === tracto.id && suyo.posiciones.every((p) => p.vehiculo_id === tracto.id)
   && suyo.tareas_programadas.every((t) => t.vehiculo_id === tracto.id), 'descarga solo su vehículo, en páginas de 20');
await enviar(s.jefe, ['acoples', 'insert', randomUUID(), { tracto_id: tracto.id, remolque_id: remolque.id, desde: AHORA }]);
ok((await bajar(c, suyo.cursor)).status === 410, 'al enganchar un remolque, otra carga inicial');
suyo = await bajar(c);
ok(suyo.vehiculos.length === 2 && suyo.vehiculos.some((v) => v.id === remolque.id), 'ahora incluye el remolque (RF-02)');
ok((await llamar('POST', `/v1/vehiculos/${tracto.id}/km`, c.token, { km: 5100 })).status === 200, 'registra el km de su vehículo');
ok((await llamar('POST', `/v1/vehiculos/${ajeno.id}/km`, c.token, { km: 5100 })).status === 403, 'pero no el de otro (403)');

console.log('Carga inicial de 12 meses');
const [viejo, reciente] = [randomUUID(), randomUUID()];
const hace = (dias) => new Date(Date.now() - dias * 86400000).toISOString();
const trabajo = (datos) => ({ vehiculo_id: tracto.id, tipo: 'tarea', km: 4000, realizado_por: s.tecnico.id, ...datos });
await enviar(s.tecnico, ['intervenciones', 'insert', viejo, trabajo({ realizado_en: hace(400) })], ['intervenciones', 'insert', reciente, trabajo({ realizado_en: hace(30) })]);
const tiene = (d, id) => !!d.intervenciones?.some((i) => i.id === id);
ok(tiene(await bajar(s.jefe, flota.cursor), viejo), 'un registro viejo que llega hoy se envía a quien ya estaba al día');
flota = await bajar(s.jefe);
ok(!tiene(flota, viejo) && tiene(flota, reciente), 'una carga inicial trae solo los últimos 12 meses');

console.log('Fotos (RF-12)');
const jpeg = Buffer.from('/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAAMCAgICAgMCAgIDAwMDBAYEBAQEBAgGBgUGCQgKCgkICQkKDA8MCgsOCwkJDRENDg8QEBEQCgwSExIQEw8QEBD/yQALCAABAAEBAREA/8wABgAQEAX/2gAIAQEAAD8A0s8g/9k=', 'base64');
const foto = randomUUID();
const novedad = randomUUID();
const pedirUrl = (quien, id, bytes = jpeg.length) => llamar('POST', '/v1/fotos/subida', quien.token, { foto_id: id, bytes });
ok((await pedirUrl(s.tecnico, foto)).status === 404, 'sin sincronizar la fila no hay URL (404)');
await enviar(s.tecnico, ['fotos', 'insert', foto, { intervencion_id: reciente, ruta: '../../otra/empresa.jpg', tomada_en: AHORA }]);
ok((await pedirUrl(s.tecnico, foto, 2_000_000)).status === 400, 'más de 1 MB responde 400');
ok((await pedirUrl(c, foto)).status === 403 && (await pedirUrl(s.otra, foto)).status === 404, 'nadie sube la foto de otro');
const url = (await pedirUrl(s.tecnico, foto)).json;
ok(url.metodo === 'PUT' && !url.ruta.includes('..') && url.ruta.endsWith(`${foto}.jpg`), 'la ruta la decide el servidor');
// La URL lleva la dirección pública; la prueba le habla a API_URL.
const aqui = (u) => u.replace(/^https?:\/\/[^/]+/, API);
const subir = (u, cuerpo, tipo = 'image/jpeg') => fetch(aqui(u), { method: 'PUT', headers: { 'content-type': tipo }, body: cuerpo }).then((r) => r.status);
ok((await llamar('GET', `/v1/fotos/${foto}/url`, s.jefe.token)).status === 404, 'antes de subirla no se puede ver');
ok((await subir(url.url.replace(foto, randomUUID()), jpeg)) === 403 && (await subir(url.url.replace(/max=\d+/, 'max=999999'), jpeg)) === 403, 'una URL alterada responde 403');
ok((await subir(url.url, Buffer.from('no soy una foto'))) === 400, 'un archivo que no es JPEG responde 400');
ok((await subir(url.url, jpeg)) === 204, 'sube la foto');
ok((await subir(url.url, jpeg)) === 409, 'no se puede reemplazar (409)');
ok((await bajar(s.jefe, flota.cursor)).fotos.find((f) => f.id === foto)?.subida === true, 'queda marcada como subida');
const ver = (await llamar('GET', `/v1/fotos/${foto}/url`, s.jefe.token)).json;
const vista = await fetch(aqui(ver.url));
ok(vista.headers.get('content-type') === 'image/jpeg' && Buffer.from(await vista.arrayBuffer()).equals(jpeg), 'el jefe la descarga idéntica');
ok((await fetch(aqui(ver.url).replace('vence=', 'vence=9'))).status === 403, 'no se puede alargar el vencimiento');
ok((await llamar('GET', `/v1/fotos/${foto}/url`, c.token)).status === 200, 'el conductor ve la foto de su vehículo');
const rn = await enviar(s.tecnico, ['novedades', 'insert', novedad, { vehiculo_id: ajeno.id, descripcion: 'x', reportado_en: AHORA, reportado_por: s.tecnico.id }]);
ok(rn.aplicados === 1 && (await enviar(c, ['fotos', 'insert', randomUUID(), { novedad_id: novedad, ruta: 'x.jpg', tomada_en: AHORA }])).rechazados.length === 1, 'el conductor no adjunta fotos a novedades ajenas');

console.log('Historiales (RF-09)');
const h = (q = '') => llamar('GET', `/v1/vehiculos/${tracto.id}/historial${q}`, s.tecnico.token);
ok((await h()).json.datos.map((i) => i.id).join() === [reciente, viejo].join(), 'el historial en línea sí trae lo de más de 12 meses, del más nuevo al más viejo');
ok((await h(`?hasta=${hace(200).slice(0, 10)}`)).json.datos.map((i) => i.id).join() === viejo, 'filtra por fecha');
ok((await h('?desde=2026-02-31')).status === 400 && (await h('?pagina=xx')).status === 400, 'fecha o página inválidas responden 400');
ok((await llamar('GET', `/v1/vehiculos/${tracto.id}/historial`, s.otra.token)).status === 404, 'otra empresa no lo ve (404)');
await enviar(s.tecnico, ...Array.from({ length: 205 }, () => ['intervenciones', 'insert', randomUUID(), trabajo({ vehiculo_id: ajeno.id, realizado_en: hace(10) })]));
const p1 = (await llamar('GET', `/v1/vehiculos/${ajeno.id}/historial`, s.tecnico.token)).json;
const p2 = (await llamar('GET', `/v1/vehiculos/${ajeno.id}/historial?pagina=${p1.siguiente}`, s.tecnico.token)).json;
ok(new Set([...p1.datos, ...p2.datos].map((i) => i.id)).size === 205 && p2.siguiente === null, '205 trabajos con la misma hora llegan completos en dos páginas');
const llanta = randomUUID();
const [posA, posB] = flota.posiciones.filter((p) => p.vehiculo_id === tracto.id && p.tipo === 'LLA').map((p) => p.id);
const i1 = randomUUID();
await enviar(s.jefe, ['piezas', 'insert', llanta, { tipo_pieza_id: flota.tipos_pieza.find((t) => t.codigo === 'LLA').id }]);
await enviar(s.tecnico, ['instalaciones', 'insert', i1, { pieza_id: llanta, posicion_id: posA, desde: hace(20), km_desde: 1000 }],
  ['instalaciones', 'cerrar', i1, { hasta: hace(10), km_hasta: 3000 }],
  ['instalaciones', 'insert', randomUUID(), { pieza_id: llanta, posicion_id: posB, desde: hace(10), km_desde: 5000 }]);
const hp = (await llamar('GET', `/v1/piezas/${llanta}/historial`, s.tecnico.token)).json;
ok(hp.instalaciones.length === 2 && hp.km_recorridos === 2000 + 100, 'la pieza suma los km de sus dos instalaciones, la abierta hasta hoy');
const conf = await llamar('GET', '/v1/configuraciones/3S2', c.token);
ok(conf.json.posiciones.length === 133 && (await llamar('GET', '/v1/configuraciones/9X9', c.token)).status === 404, 'la plantilla 3S2 trae sus 133 posiciones, las de todas las variantes');

console.log('Reportes (RF-21)');
const pedir = (token, cuerpo, id = tracto.id) => llamar('POST', `/v1/reportes/vehiculo/${id}`, token, cuerpo);
ok((await pedir(s.tecnico.token, { formato: 'pdf' })).status === 403 && (await pedir(s.otra.token, { formato: 'pdf' })).status === 404, 'solo jefe y administrador de la empresa');
ok((await pedir(s.jefe.token, { formato: 'doc' })).status === 400, 'un formato desconocido responde 400');
const costos = (token, cuerpo) => llamar('POST', '/v1/reportes/costos', token, cuerpo);
ok((await costos(s.tecnico.token, { formato: 'pdf' })).status === 403 && (await costos(c.token, { formato: 'pdf' })).status === 403, 'el informe de costos es del jefe y del administrador (RF-51)');
for (const [formato, firma, id] of [['pdf', '%PDF-', tracto.id], ['xlsx', 'PK', ajeno.id], ['pdf', '%PDF-'], ['xlsx', 'PK']]) {
  const cuerpo = { formato, incluir_fotos: true, desde: '2025-01-01', hasta: HOY };
  const t = (await (id ? pedir(s.jefe.token, cuerpo, id) : costos(s.jefe.token, cuerpo))).json.trabajo_id;
  let e;
  for (let i = 0; i < 60; i++) {
    e = (await llamar('GET', `/v1/reportes/trabajos/${t}`, s.jefe.token)).json;
    if (e.estado === 'listo' || e.estado === 'fallido') break;
    await espera(250);
  }
  const archivo = e.url ? Buffer.from(await (await fetch(aqui(e.url))).arrayBuffer()) : Buffer.alloc(0);
  ok(e.estado === 'listo' && archivo.subarray(0, firma.length).toString() === firma, `genera y descarga el ${formato} ${id ? 'del vehículo' : 'de costos'} (${archivo.length} bytes)`);
  ok((await llamar('GET', `/v1/reportes/trabajos/${t}`, s.otra.token)).status === 404, 'otra empresa no ve el reporte');
  if (process.env.GUARDAR) (await import('node:fs')).writeFileSync(`${process.env.GUARDAR}/${id ? 'reporte' : 'costos'}.${formato}`, archivo);
}

console.log('Compras para el contador (RF-62)');
const compras = (token, cuerpo) => llamar('POST', '/v1/reportes/compras', token, cuerpo);
ok((await compras(s.tecnico.token, { formato: 'pdf' })).status === 403 && (await compras(c.token, { formato: 'pdf' })).status === 403, 'solo jefe y administrador');
const clase = (await bajar(s.jefe)).tipos_pieza[0];
const vendedor = randomUUID();
const factura = `FE-${Date.now()}`;
await enviar(s.jefe, ['proveedores', 'insert', vendedor, { nombre: `Vende ${factura}`, nit: '900123456-8' }]);
const comprado = await llamar('POST', '/v1/piezas', s.jefe.token, { tipo_pieza_id: clase.id, codigo: factura, proveedor_id: vendedor, costo_cop: 123456, fecha_compra: '2019-03-10', factura });
ok(comprado.status === 201 && comprado.json.factura === factura, 'el repuesto se registra en línea con su factura');
// CAM-29: una factura con IVA aparte, y un repuesto ligado a ella por la API.
const facturaId = randomUUID();
await enviar(s.jefe, ['facturas_compra', 'insert', facturaId, { proveedor_id: vendedor, numero: `${factura}-F`, fecha: '2019-03-20',
  tipo_soporte: 'factura_electronica', subtotal_cop: 100000, iva_cop: 19000, total_cop: 119000, forma_pago: 'transferencia' }]);
const ligado = await llamar('POST', '/v1/piezas', s.jefe.token, { tipo_pieza_id: clase.id, codigo: `${factura}-L`, costo_cop: 100000,
  fecha_compra: '2019-03-20', factura_compra_id: facturaId });
ok(ligado.status === 201 && ligado.json.factura_compra_id === facturaId, 'el repuesto se liga a su factura en línea');
await llamar('POST', '/v1/piezas', s.jefe.token, { tipo_pieza_id: clase.id, codigo: `${factura}-B`, fecha_compra: '2019-03-31' });
await llamar('POST', '/v1/piezas', s.jefe.token, { tipo_pieza_id: clase.id, codigo: `${factura}-C`, costo_cop: 999, fecha_compra: '2019-04-01' });
for (const formato of ['pdf', 'xlsx']) {
  const t = (await compras(s.jefe.token, { formato, desde: '2019-03-01', hasta: '2019-03-31' })).json.trabajo_id;
  let e;
  for (let i = 0; i < 60; i++) {
    e = (await llamar('GET', `/v1/reportes/trabajos/${t}`, s.jefe.token)).json;
    if (e.estado === 'listo' || e.estado === 'fallido') break;
    await espera(250);
  }
  const archivo = e.url ? Buffer.from(await (await fetch(aqui(e.url))).arrayBuffer()) : Buffer.alloc(0);
  ok(e.estado === 'listo' && archivo.length > 1000, `genera y descarga el ${formato} (${archivo.length} bytes)`);
  if (process.env.GUARDAR) (await import('node:fs')).writeFileSync(`${process.env.GUARDAR}/compras.${formato}`, archivo);
  if (formato === 'xlsx') {
    const { default: ExcelJS } = await import('exceljs');
    const libro = new ExcelJS.Workbook();
    await libro.xlsx.load(archivo);
    const filas = libro.getWorksheet('Compras').getSheetValues().filter(Boolean);
    const mia = filas.find((f) => f[2] === factura);
    ok(mia?.[1] === '2019-03-10' && mia[4] === '900123456-8' && mia[10] === 123456, 'con la fecha, la factura, el NIT y el valor');
    ok(filas.some((f) => f[8] === `${factura}-B`) && !filas.some((f) => f[8] === `${factura}-C`), 'incluye el último día y no el siguiente');
    ok(/sin factura/.test(filas[2][1]) && /no un documento de la DIAN/.test(filas[2][1]), 'dice qué falta y que no es oficial');
    const conFactura = filas.find((f) => f[8] === `${factura}-L`);
    ok(conFactura?.[2] === `${factura}-F` && conFactura[11] === 'Factura electrónica' && conFactura[12] === 'Transferencia',
      'el repuesto toma el número, el soporte y el pago de su factura');
    const hoja = libro.getWorksheet('Facturas').getSheetValues().filter(Boolean);
    const suya = hoja.find((f) => f[2] === `${factura}-F`);
    ok(suya?.[4] === '900123456-8' && suya[8] === 19000 && suya[9] === 119000 && suya[12] === 100000, 'la hoja de facturas trae NIT, IVA, total y lo cargado');
  }
}

console.log('Dispositivo y panel');
ok((await llamar('PUT', `/v1/dispositivos/${c.dispositivo}`, c.token, { token_push: 'abc', plataforma: 'android', version_app: '0.1.0' })).status === 204
   && (await llamar('PUT', `/v1/dispositivos/${s.jefe.dispositivo}`, c.token, { token_push: 'x' })).status === 403, 'cada uno actualiza solo su celular');
const motor = (await llamar('GET', '/v1/tareas/vencimientos?sistema=motor', s.jefe.token)).json;
ok(motor.length > 0 && motor.every((t) => t.sistema === 'motor'), 'el panel filtra por sistema (RF-19)');

console.log('Desactivar un usuario');
ok((await llamar('PATCH', `/v1/usuarios/${uid}`, s.admin.token, { activo: false })).json.activo === false
   && (await renovar(c.refresh)).status === 401 && (await entrar(telefono, 'clave-nueva-123')).status === 401, 'pierde la sesión y no vuelve a entrar');
ok((await llamar('GET', `/v1/vehiculos/${tracto.id}`, s.jefe.token)).json.conductor_id === null, 'y su vehículo queda sin conductor');

console.log('Datos personales (CAM-18)');
for (const [ruta, texto] of [['/privacidad', 'Quién responde por sus datos'], ['/terminos', 'Con quién es el acuerdo']]) {
  const p = await fetch(API.replace(/\/v1$/, '') + ruta);
  const html = await p.text();
  ok(p.status === 200 && html.includes(texto) && html.includes('https://www.sic.gov.co') && p.headers.get('content-security-policy')?.includes("default-src 'none'"),
     `${ruta} se lee sin cuenta`);
}
const admin = s.admin;
ok((await llamar('POST', '/v1/auth/politica', admin.token, { version: 'v2', terminos: 't1' })).status === 204, 'quien crea la cuenta acepta los términos');
ok((await llamar('POST', '/v1/empresa/exportacion', s.jefe.token)).status === 403, 'el jefe no descarga los datos de la empresa');
// Un .xlsx es un zip de archivos XML: se leen todos, sin depender de una biblioteca.
const abrirXlsx = (b) => {
  const partes = {};
  let p = b.readUInt32LE(b.lastIndexOf(Buffer.from('PK\x05\x06')) + 16);
  while (b.readUInt32LE(p) === 0x02014b50) {
    const [metodo, bytes, nombre, extra, nota, inicio] = [b.readUInt16LE(p + 10), b.readUInt32LE(p + 20), b.readUInt16LE(p + 28), b.readUInt16LE(p + 30), b.readUInt16LE(p + 32), b.readUInt32LE(p + 42)];
    const d = inicio + 30 + b.readUInt16LE(inicio + 26) + b.readUInt16LE(inicio + 28);
    const datos = b.subarray(d, d + bytes);
    partes[b.toString('utf8', p + 46, p + 46 + nombre)] = (metodo ? inflateRawSync(datos) : datos).toString('utf8');
    p += 46 + nombre + extra + nota;
  }
  return partes;
};
const exportar = async () => {
  const r = await llamar('POST', '/v1/empresa/exportacion', admin.token);
  if (r.status !== 200) return null;
  const partes = abrirXlsx(Buffer.from(await (await fetch(r.json.url)).arrayBuffer()));
  return { url: r.json.url, hojas: partes['xl/workbook.xml'], texto: Object.values(partes).join('') };
};
const paraSuprimir = await llamar('POST', '/v1/usuarios', admin.token, { nombre: 'Persona Que Se Fue', correo: `sefue${Date.now()}@demo.test`, rol: 'tecnico', clave: 'clave-de-prueba' });
const descarga = await exportar();
ok(['Vehículos', 'Trabajos', 'Repuestos', 'Kilometraje'].every((h) => descarga?.hojas.includes(h)) && descarga.texto.includes('Persona Que Se Fue') && descarga.texto.includes('t1'), 'el administrador descarga todo en Excel');
ok(!descarga.texto.includes('Carga de Prueba') && !descarga.texto.includes('argon2'), 'sin datos de otra empresa ni contraseñas');
ok((await llamar('POST', `/v1/usuarios/${paraSuprimir.json.id}/suprimir`, s.jefe.token)).status === 403, 'el jefe no borra los datos de nadie');
ok((await llamar('POST', `/v1/usuarios/${admin.id}/suprimir`, admin.token)).status === 400, 'el administrador no se borra por esta vía');
ok((await llamar('POST', `/v1/usuarios/${paraSuprimir.json.id}/suprimir`, admin.token)).status === 204, 'borra los datos de quien se fue');
ok((await fetch(descarga.url)).status === 404, 'la descarga vieja, que tenía su nombre, desaparece');
ok(!(await exportar()).texto.includes('Persona Que Se Fue'), 'y no vuelve a salir');
ok((await llamar('POST', `/v1/usuarios/${paraSuprimir.json.id}/suprimir`, admin.token)).status === 409, 'no hay nada que borrar dos veces');

console.log('Inventario (RF-63) y superusuario (RF-64)');
{
  const clase = (await bajar(s.admin)).tipos_pieza[0].id;
  const [pieza1, pieza2, inventario] = [randomUUID(), randomUUID(), randomUUID()];
  await enviar(s.jefe, ...[pieza1, pieza2].map((id, i) => ['piezas', 'insert', id, { tipo_pieza_id: clase, codigo: `INV-${sufijo}-${i}`, costo_cop: 50000 }]));
  const linea = { tipo_pieza_id: clase, clase: `Clase ${sufijo}`, codigo: `INV-${sufijo}-0`, esperada: 2, contada: 1, valor: 50000, sin_precio: 0, motivo: 'Se dañó', faltan: [pieza1] };
  const contar = (quien, l, id = randomUUID()) => enviar(quien, ['inventarios', 'insert', id, { contado_en: AHORA, lineas: [l] }]);
  ok((await contar(s.tecnico, linea)).rechazados.length === 1 && (await contar(s.jefe, { ...linea, motivo: null })).rechazados.length === 1, 'ni el técnico ni un faltante sin motivo');
  ok((await contar(s.jefe, linea, inventario)).rechazados.length === 0, 'el jefe hace el inventario');
  const estado = async () => (await bajar(s.admin)).piezas.find((p) => p.id === pieza1).estado;
  ok(await estado() === 'desechada', 'lo que falta sale de bodega');
  const pedir = async (formato) => {
    const p = await llamar('POST', `/v1/reportes/inventario/${inventario}`, s.jefe.token, { formato });
    for (let i = 0; p.status === 202 && i < 40; i++) {
      const t = (await llamar('GET', `/v1/reportes/trabajos/${p.json.trabajo_id}`, s.jefe.token)).json;
      if (t.estado === 'listo') return Buffer.from(await (await fetch(t.url)).arrayBuffer());
      if (t.estado === 'fallido') return null;
      await espera(250);
    }
    return null;
  };
  const [pdf, excel] = [await pedir('pdf'), await pedir('xlsx')];
  const texto = excel ? Object.values(abrirXlsx(excel)).join('') : '';
  ok(pdf?.subarray(0, 4).toString() === '%PDF' && [`Clase ${sufijo}`, `Se dañó: INV-${sufijo}-0`, 'no un documento de la DIAN'].every((x) => texto.includes(x)), 'se descarga en PDF y Excel, con el motivo');
  ok((await llamar('POST', `/v1/reportes/inventario/${inventario}`, s.tecnico.token, { formato: 'pdf' })).status === 403
     && (await llamar('POST', `/v1/reportes/inventario/${inventario}`, s.otra.token, { formato: 'pdf' })).status === 404, 'no lo descargan el técnico ni otra empresa');
  ok((await enviar(s.jefe, ['inventarios', 'anular', inventario, { motivo_anulacion: 'mal contado' }])).rechazados.length === 0 && await estado() === 'en_bodega', 'al anularlo vuelve a bodega');

  const correo2 = `admin2-${sufijo}@demo.test`;
  const otro = await llamar('POST', '/v1/usuarios', s.admin.token, { nombre: 'Segundo administrador', correo: correo2, rol: 'administrador', clave: 'clave-de-prueba' });
  const dos = await entrar(correo2, 'clave-de-prueba');
  const vehiculo = (quien, n) => llamar('POST', '/v1/vehiculos', quien.token, { tipo: 'remolque', placa: `S${String(sufijo).slice(0, 5)}${n}` });
  const permiso = (quien, v) => llamar('PATCH', '/v1/empresa', quien.token, { admin_agrega_vehiculos: v });
  ok(otro.json.superusuario === false && (await permiso(dos, false)).status === 403 && (await permiso(s.jefe, false)).status === 403, 'solo el superusuario cambia el permiso');
  ok((await permiso(s.admin, 'no')).status === 400 && (await permiso(s.admin, false)).json.admin_agrega_vehiculos === false, 'el superusuario lo apaga');
  const negado = await vehiculo(dos, 'A');
  ok(negado.status === 403 && /superusuario/.test(JSON.stringify(negado.json)), 'el otro administrador ya no agrega, y se le dice por qué');
  const propio = await vehiculo(s.admin, 'B');
  ok(propio.status === 201, 'el superusuario sí');
  await llamar('PATCH', `/v1/vehiculos/${propio.json.id}`, dos.token, { activo: false });
  ok((await llamar('PATCH', `/v1/vehiculos/${propio.json.id}`, dos.token, { activo: true })).status === 403, 'tampoco reactiva uno dado de baja');
  ok((await llamar('PATCH', `/v1/usuarios/${s.admin.id}`, dos.token, { clave: 'otra-clave-123' })).status === 403
     && (await llamar('PATCH', `/v1/usuarios/${s.admin.id}`, dos.token, { activo: false })).status === 403, 'ni le cambia la cuenta al superusuario');
  await permiso(s.admin, true);
  const devuelto = await vehiculo(dos, 'C');
  ok(devuelto.status === 201, 'al encenderlo vuelve a agregar');
  await llamar('PATCH', `/v1/vehiculos/${devuelto.json.id}`, s.admin.token, { activo: false });
  await llamar('PATCH', `/v1/usuarios/${otro.json.id}`, s.admin.token, { activo: false });
}

console.log('Herramientas del administrador (CAM-19)');
ok((await llamar('PATCH', '/v1/empresa', s.jefe.token, { aprobar_desde: 100000 })).status === 403, 'el jefe no cambia el valor de aprobación');
ok((await llamar('PATCH', '/v1/empresa', admin.token, { aprobar_desde: -1 })).status === 400, 'un valor negativo no sirve');
ok((await llamar('PATCH', '/v1/empresa', admin.token, { aprobar_desde: 100000 })).json.aprobar_desde === 100000, 'el administrador sí');
const compra = randomUUID();
const papel = randomUUID();
ok((await enviar(s.jefe, ['solicitudes', 'insert', compra, { descripcion: `Compresor ${sufijo}`, valor_cop: 900000 }],
  ['documentos', 'insert', papel, { vehiculo_id: tracto.id, tipo: 'soat', numero: 'P-1', vence: '2027-03-01' }])).rechazados.length === 0, 'el jefe pide una compra y anota un SOAT');
ok((await enviar(s.admin, ['solicitudes', 'update', compra, { estado: 'aprobada' }], ['documentos', 'update', papel, { vence: '2028-03-01' }])).rechazados.length === 0,
  'el administrador aprueba y renueva');
ok((await enviar(s.tecnico, ['solicitudes', 'insert', randomUUID(), { descripcion: `Bombillos ${sufijo}` }])).rechazados.length === 0, 'el técnico pide otra');
ok((await llamar('GET', '/v1/bitacora', s.tecnico.token)).status === 403, 'el técnico no ve la bitácora');
const deTecnicos = [];
for (let p = ''; p !== null;) {
  const r = (await llamar('GET', `/v1/bitacora${p && `?pagina=${p}`}`, s.jefe.token)).json;
  deTecnicos.push(...r.datos);
  p = r.siguiente;
}
const tecnicos = (await llamar('GET', '/v1/usuarios?rol=tecnico', s.jefe.token)).json.datos.map((u) => u.nombre);
ok(deTecnicos.some((x) => x.que === `Bombillos ${sufijo}`) && deTecnicos.every((x) => tecnicos.includes(x.quien) && x.tabla !== 'usuarios'),
  'el jefe ve solo lo que cambian sus técnicos');
// RF-61: grupos. Otro jefe se lleva al técnico y el primero deja de ver lo suyo.
const jefe2 = (await llamar('POST', '/v1/usuarios', admin.token, { nombre: `Jefe dos ${sufijo}`, correo: `jefe2${sufijo}@demo.test`, rol: 'jefe_taller', clave: 'clave-de-prueba' })).json;
const s2 = await entrar(`jefe2${sufijo}@demo.test`, 'clave-de-prueba');
const vePedido = async (t) => (await llamar('GET', `/v1/bitacora?usuario=${s.tecnico.id}`, t)).json.datos.some((x) => x.que === `Bombillos ${sufijo}`);
const grupo = (jefe, tecnicos, t = admin.token) => llamar('PATCH', `/v1/usuarios/${jefe}`, t, { tecnicos });
ok(await vePedido(s2.token) && await vePedido(s.jefe.token), 'a un técnico sin grupo lo ven todos los jefes');
ok((await grupo(jefe2.id, [s.tecnico.id], s.jefe.token)).status === 403, 'el jefe no arma grupos');
ok((await grupo(jefe2.id, [s.jefe.id])).status === 400 && (await grupo(s.tecnico.id, [])).status === 400, 'un grupo es de un jefe y tiene técnicos');
ok((await grupo(jefe2.id, [s.otra.id])).status === 400, 'no entra nadie de otra empresa');
ok((await grupo(jefe2.id, [s.tecnico.id])).status === 200 && await vePedido(s2.token) && !(await vePedido(s.jefe.token)), 'con grupo, solo lo ve su jefe');
ok((await grupo(s.jefe.id, [s.tecnico.id])).status === 200 && !(await vePedido(s2.token)) && await vePedido(s.jefe.token), 'al pasar a otro grupo cambia quién lo ve');
await grupo(jefe2.id, [s.tecnico.id]);
await llamar('PATCH', `/v1/usuarios/${jefe2.id}`, admin.token, { activo: false });
ok(await vePedido(s.jefe.token), 'si el jefe se desactiva, sus técnicos quedan sin grupo');
ok((await llamar('GET', `/v1/bitacora?usuario=${s.admin.id}`, s.jefe.token)).json.datos.length === 0, 'ni pidiéndolo ve lo del administrador');
const hechos = (await llamar('GET', '/v1/bitacora', admin.token)).json;
const renovo = hechos.datos.find((x) => x.tabla === 'documentos' && x.operacion === 'UPDATE');
ok(renovo?.placa === tracto.placa && JSON.stringify(renovo.cambios) === JSON.stringify([{ campo: 'vence', antes: '2027-03-01', despues: '2028-03-01' }]),
  'la bitácora dice qué decía antes y qué dice ahora');
ok(hechos.datos.some((x) => x.que === `Compresor ${sufijo}` && x.quien), 'con quién lo hizo');
const aprobo = hechos.datos.find((x) => x.tabla === 'solicitudes' && x.operacion === 'UPDATE');
ok(aprobo.cambios.find((x) => x.campo === 'respondida_por')?.despues === aprobo.quien, 'y nombres en vez de identificadores');
ok(!JSON.stringify(hechos).includes('hash_clave') && !JSON.stringify(hechos).includes('Carga de Prueba'), 'sin contraseñas ni datos de otra empresa');
const mas = hechos.siguiente && (await llamar('GET', `/v1/bitacora?pagina=${hechos.siguiente}`, admin.token)).json;
ok(mas?.datos.length > 0 && mas.datos[0].en <= hechos.datos.at(-1).en, 'sigue en otra página');
ok((await llamar('GET', '/v1/bitacora?pagina=eA', admin.token)).status === 400, 'una página inventada responde 400');
ok((await exportar()).texto.includes(`Compresor ${sufijo}`), 'las compras salen en el Excel');
await llamar('PATCH', '/v1/empresa', admin.token, { aprobar_desde: null });

console.log(fallas === 0 ? '\nSERVIDOR OK' : `\n${fallas} prueba(s) fallaron`);
process.exit(fallas === 0 ? 0 : 1);
