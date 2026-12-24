// CRUD de flota, piezas y catálogo (RF-01, RF-07, RF-08) contra la API corriendo.
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/crud.mjs
// Requiere la base con las semillas ficticias (make db). Crea datos de prueba con sufijo aleatorio.

import { randomUUID, randomInt } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const sufijo = String(randomInt(100000, 999999));

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};

async function llamar(metodo, ruta, { token, cuerpo } = {}) {
  const r = await fetch(`${API}${ruta}`, {
    method: metodo,
    headers: {
      ...(cuerpo ? { 'content-type': 'application/json' } : {}),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await r.text();
  return { status: r.status, json: texto ? JSON.parse(texto) : null };
}

async function login(usuario) {
  const r = await llamar('POST', '/v1/auth/login', { cuerpo: { usuario, clave: CLAVE, dispositivo_id: randomUUID() } });
  if (r.status !== 200) throw new Error(`login de ${usuario} respondió ${r.status}`);
  return r.json.token_acceso;
}

const jefe = await login('jefe@demo.tractotag.test');
const tecnico = await login('tecnico@demo.tractotag.test');
const admin = await login('admin@demo.tractotag.test');
const conductor = await login('3000000001');

console.log('Flota (RF-01)');
const lista = await llamar('GET', '/v1/vehiculos', { token: tecnico });
ok(lista.status === 200 && Array.isArray(lista.json.datos) && lista.json.datos.length > 0, 'el técnico ve la flota');
ok((await llamar('GET', '/v1/vehiculos', { token: conductor })).status === 403, 'el conductor no ve la flota (403)');
const placa = `T${sufijo}`;
const nuevo = await llamar('POST', '/v1/vehiculos', { token: jefe,
  cuerpo: { tipo: 'tractocamion', placa, marca: 'Freightliner', anio: 2020, configuracion: '3S2', km_inicial: 1000 } });
ok(nuevo.status === 201 && nuevo.json.placa === placa && nuevo.json.km_actual === 1000,
   'el jefe registra un vehículo con configuración y km inicial (201)');
const vid = nuevo.json.id;
ok((await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'remolque', placa } })).status === 409,
   'una placa repetida responde 409');
ok((await llamar('POST', '/v1/vehiculos', { token: tecnico, cuerpo: { tipo: 'remolque', placa: `R${sufijo}` } })).status === 403,
   'el técnico no registra vehículos (403)');
ok((await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'lancha', placa: `B${sufijo}` } })).status === 400,
   'un tipo de vehículo inválido responde 400');
const edit = await llamar('PATCH', `/v1/vehiculos/${vid}`, { token: jefe, cuerpo: { marca: 'Kenworth' } });
ok(edit.status === 200 && edit.json.marca === 'Kenworth', 'el jefe corrige la marca');
ok((await llamar('PATCH', `/v1/vehiculos/${vid}`, { token: jefe, cuerpo: { km_actual: 1 } })).status === 400,
   'el kilometraje no se edita con PATCH (400)');
const ficha = (await llamar('GET', `/v1/vehiculos/${vid}`, { token: tecnico })).json;
ok(ficha.placa === placa && ficha.km_actual === 1000, 'el técnico ve la ficha');
ok(ficha.posiciones?.length > 0 && ficha.posiciones.every((p) => p.estado === 'verde' && p.pieza_instalada === null),
   'la ficha trae las posiciones con su estado');
ok((await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'remolque', placa: 'A B-?' } })).status === 400,
   'una placa con formato inválido responde 400');
const idPropio = randomUUID();
const conId = await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { id: idPropio, tipo: 'remolque', placa: `R${sufijo}` } });
ok(conId.status === 201 && conId.json.id === idPropio, 'respeta el id que genera el cliente');
await llamar('PATCH', `/v1/vehiculos/${idPropio}`, { token: jefe, cuerpo: { activo: false } });
const enLista = async (q) => (await llamar('GET', `/v1/vehiculos${q}`, { token: jefe })).json.datos.some((v) => v.id === idPropio);
ok(!(await enLista('')) && (await enLista('?activo=false')), 'un vehículo dado de baja sale solo con activo=false');
ok((await llamar('GET', `/v1/vehiculos/${randomUUID()}`, { token: tecnico })).status === 404, 'un vehículo inexistente responde 404');

console.log('Catálogo (RF-07)');
const codTipo = `T${sufijo}`;
const tipo = await llamar('POST', '/v1/catalogo/tipos-pieza', { token: admin,
  cuerpo: { codigo: codTipo, nombre: 'Prueba CRUD', sistema: 'ruedas', tipo_posicion: 'LLA', vida_util_km: 200000 } });
ok(tipo.status === 201, 'el administrador crea un tipo de pieza (201)');
ok((await llamar('POST', '/v1/catalogo/tipos-pieza', { token: jefe, cuerpo: { codigo: `J${sufijo}`, nombre: 'x', sistema: 'x' } })).status === 403,
   'el jefe no configura el catálogo (403)');
ok((await llamar('POST', '/v1/catalogo/plantillas', { token: admin,
  cuerpo: { codigo: `SIN${sufijo}`, nombre: 'Sin intervalo', sistema: 'ruedas' } })).status === 400,
   'una plantilla sin intervalo ni disparador responde 400');
const plantilla = await llamar('POST', '/v1/catalogo/plantillas', { token: admin,
  cuerpo: { codigo: `CAM${sufijo}`, nombre: 'Cambio de prueba', sistema: 'motor', intervalo_km: 50000, aviso_pct: 10 } });
ok(plantilla.status === 201 && plantilla.json.aviso_pct === 10, 'el administrador crea una plantilla con intervalo (201)');
ok((await llamar('PATCH', `/v1/catalogo/plantillas/${plantilla.json?.id ?? randomUUID()}`, { token: jefe, cuerpo: { aviso_pct: 5 } })).status === 403,
   'el jefe no cambia intervalos (403)');
const editPl = await llamar('PATCH', `/v1/catalogo/plantillas/${plantilla.json.id}`, { token: admin, cuerpo: { intervalo_km: 60000 } });
ok(editPl.status === 200 && editPl.json.intervalo_km === 60000, 'el administrador cambia el intervalo');

console.log('Piezas (RF-08)');
const codigo = `PZ-${sufijo}`;
const pieza = await llamar('POST', '/v1/piezas', { token: jefe,
  cuerpo: { tipo_pieza_id: tipo.json.id, codigo, marca: 'Michelin', lote: 'L1', costo_cop: 850000, fecha_compra: '2026-12-01' } });
ok(pieza.status === 201 && pieza.json.estado === 'en_bodega'
   && pieza.json.costo_cop === 850000 && pieza.json.fecha_compra === '2026-12-01', 'el jefe registra una pieza en bodega (201)');
ok((await llamar('POST', '/v1/piezas', { token: jefe, cuerpo: { tipo_pieza_id: tipo.json.id, codigo } })).status === 409,
   'un código repetido responde 409');
ok((await llamar('POST', '/v1/piezas', { token: tecnico, cuerpo: { tipo_pieza_id: tipo.json.id, codigo: `X${sufijo}` } })).status === 403,
   'el técnico no registra piezas (403)');
const busca = await llamar('GET', `/v1/piezas?codigo=${encodeURIComponent(`PZ-${sufijo}`)}`, { token: tecnico });
ok(busca.status === 200 && busca.json.datos.some((p) => p.id === pieza.json.id), 'se busca la pieza por código');
ok((await llamar('GET', '/v1/piezas?codigo=a&codigo=b', { token: tecnico })).status === 400, 'un código repetido en la búsqueda responde 400, no 500');
ok((await llamar('GET', `/v1/piezas/${pieza.json.id}`, { token: tecnico })).json.codigo === codigo, 'el técnico ve la ficha de la pieza');
ok((await llamar('PATCH', `/v1/piezas/${pieza.json.id}`, { token: jefe, cuerpo: { estado: 'instalada' } })).status === 400,
   'el estado no se cambia con PATCH (lo cambian las instalaciones)');
ok((await llamar('PATCH', `/v1/piezas/${pieza.json.id}`, { token: jefe, cuerpo: { costo_cop: -1 } })).status === 400,
   'un costo negativo responde 400');
ok((await llamar('POST', '/v1/piezas', { token: jefe, cuerpo: { tipo_pieza_id: tipo.json.id, proveedor_id: randomUUID() } })).status === 400,
   'un proveedor que no existe responde 400');
const cambio = await llamar('PATCH', `/v1/piezas/${pieza.json.id}`, { token: jefe, cuerpo: { lote: 'L2' } });
ok(cambio.status === 200 && cambio.json.lote === 'L2', 'el jefe corrige el lote');

ok((await llamar('PATCH', `/v1/piezas/${pieza.json.id}`, { token: jefe, cuerpo: { fecha_compra: '2026-02-31' } })).status === 400,
   'una fecha que no existe responde 400');

console.log('Suspensión y combustible (RF-27)');
const conAire = await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'tractocamion', placa: `A${sufijo.slice(0, 5)}`,
  configuracion: '3S2', km_inicial: 1000, suspension: 'neumatica', combustible: 'gas' } });
const codigos = async () => (await llamar('GET', `/v1/vehiculos/${conAire.json.id}`, { token: jefe })).json.posiciones.map((p) => p.codigo);
let cods = await codigos();
ok(conAire.status === 201 && cods.length === 69 && cods.includes('T2-I-BOL') && cods.includes('T-MOT-CHI') && !cods.includes('T2-I-BAL'),
   'un tracto neumático a gas nace con bolsas de aire y bujías, sin ballestas atrás');
await llamar('PATCH', `/v1/vehiculos/${conAire.json.id}`, { token: jefe, cuerpo: { combustible: 'diesel' } });
cods = await codigos();
ok(cods.includes('T-MOT-INY') && !cods.includes('T-MOT-CHI'), 'al pasar a diésel cambia bujías por inyectores');
ok((await llamar('PATCH', `/v1/vehiculos/${conAire.json.id}`, { token: jefe, cuerpo: { suspension: 'magica' } })).status === 400, 'una suspensión que no existe responde 400');

console.log('Camiones y buses (RF-37)');
const bus = await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'bus', placa: `B${sufijo.slice(0, 5)}`, configuracion: 'B3',
  km_inicial: 1000, suspension: 'neumatica' } });
const delBus = (await llamar('GET', `/v1/vehiculos/${bus.json.id}`, { token: jefe })).json;
ok(bus.status === 201 && delBus.posiciones.some((p) => p.codigo === 'T-PUE') && delBus.posiciones.filter((p) => p.tipo === 'LLA').length === 8,
   'un bus de 3 ejes nace con 8 llantas y puertas');
ok((await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'camion', placa: `C${sufijo.slice(0, 5)}`, configuracion: 'B2' } })).status >= 400,
   'un camión no se registra con ejes de bus');
ok((await llamar('POST', '/v1/vehiculos', { token: jefe, cuerpo: { tipo: 'lancha', placa: `L${sufijo.slice(0, 5)}` } })).status === 400, 'un tipo que no existe responde 400');
ok((await llamar('POST', `/v1/vehiculos/${bus.json.id}/km`, { token: jefe, cuerpo: { km: 1100, horas: 30 } })).status === 200, 'un bus registra horas de motor');

console.log('Versión de la app y datos de desgaste (RF-29, RF-30)');
const version = await llamar('GET', '/v1/version');
ok(version.status === 200 && Number.isInteger(version.json.minima) && Number.isInteger(version.json.ultima), 'la versión se consulta sin sesión');
ok((await llamar('PATCH', '/v1/empresa', { token: jefe, cuerpo: { comparte_desgaste: true } })).status === 403, 'el jefe no decide si se comparten los datos');
ok((await llamar('PATCH', '/v1/empresa', { token: admin, cuerpo: { nombre: 'Otra' } })).status === 400, 'por ahí no se cambia el nombre de la empresa');
ok((await llamar('PATCH', '/v1/empresa', { token: admin, cuerpo: { comparte_desgaste: true } })).json?.comparte_desgaste === true, 'el administrador acepta');
ok((await llamar('PATCH', '/v1/empresa', { token: admin, cuerpo: { comparte_desgaste: false } })).json?.comparte_desgaste === false, 'y lo retira');

console.log('Paginación');
const { token: _t, d: disp } = await (async () => {
  const d = randomUUID();
  const r = await llamar('POST', '/v1/auth/login', { cuerpo: { usuario: 'jefe@demo.tractotag.test', clave: CLAVE, dispositivo_id: d } });
  return { token: r.json.token_acceso, d };
})();
const muchas = Array.from({ length: 201 }, (_, i) => ({ tabla: 'piezas', operacion: 'insert', id: randomUUID(),
  hecho_en: new Date().toISOString(), datos: { tipo_pieza_id: tipo.json.id, codigo: `PAG-${sufijo}-${i}` } }));
await llamar('POST', '/v1/sync/push', { token: _t, cuerpo: { lote_id: randomUUID(), dispositivo_id: disp, cambios: muchas } });
const pag1 = (await llamar('GET', `/v1/piezas?codigo=PAG-${sufijo}`, { token: jefe })).json;
const pag2 = (await llamar('GET', `/v1/piezas?codigo=PAG-${sufijo}&pagina=${pag1.siguiente}`, { token: jefe })).json;
const vistas = new Set([...pag1.datos, ...pag2.datos].map((p) => p.id));
ok(pag1.datos.length === 200 && pag2.datos.length === 1 && vistas.size === 201 && pag2.siguiente === null,
   '201 piezas llegan completas en dos páginas');

console.log('Escrituras y sincronización a la vez');
const juntas = await Promise.all(Array.from({ length: 60 }, (_, i) => (i % 2
  ? llamar('GET', '/v1/sync/pull?cursor=0', { token: tecnico })
  : llamar('PATCH', `/v1/vehiculos/${vid}`, { token: jefe, cuerpo: { modelo: `M${i}` } }))));
ok(juntas.every((r) => r.status === 200), '30 ediciones y 30 descargas simultáneas terminan sin bloqueo mutuo');

console.log(fallas === 0 ? '\nCRUD OK' : `\n${fallas} prueba(s) fallaron`);
process.exit(fallas === 0 ? 0 : 1);
