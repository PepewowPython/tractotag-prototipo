// Permisos por rol en /sync y efectos de los hechos (RF-10, RF-11, RF-22, RN-05) contra la API corriendo.
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/roles.mjs
// Requiere la base con las semillas ficticias (make db). Crea su propio vehículo en cada corrida.

import { randomUUID, randomInt } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const sufijo = String(randomInt(100000, 999999));
const AHORA = new Date().toISOString();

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
  const dispositivo = randomUUID();
  const r = await llamar('POST', '/v1/auth/login', { cuerpo: { usuario, clave: CLAVE, dispositivo_id: dispositivo } });
  if (r.status !== 200) throw new Error(`login de ${usuario} respondió ${r.status}`);
  return { token: r.json.token_acceso, dispositivo, id: r.json.usuario.id };
}

async function enviar(sesion, ...cambios) {
  const r = await llamar('POST', '/v1/sync/push', { token: sesion.token, cuerpo: {
    lote_id: randomUUID(), dispositivo_id: sesion.dispositivo,
    cambios: cambios.map(([tabla, operacion, id, datos]) => ({ tabla, operacion, id, datos, hecho_en: AHORA })),
  } });
  if (r.status !== 200) throw new Error(`push respondió ${r.status}: ${JSON.stringify(r.json)}`);
  return r.json;
}

async function bajar(sesion) {
  const todo = {};
  for (let cursor = 0, mas = true; mas;) {
    const r = (await llamar('GET', `/v1/sync/pull?cursor=${cursor}&limite=2000`, { token: sesion.token })).json;
    for (const [tabla, filas] of Object.entries(r.cambios)) (todo[tabla] ??= []).push(...filas);
    cursor = r.siguiente_cursor;
    mas = r.hay_mas;
  }
  return todo;
}

const pasa = (r, n, msg) => ok(r.aplicados === n && r.rechazados.length === 0, `${msg}${r.rechazados.length ? ` (${r.rechazados[0].motivo})` : ''}`);
const rechaza = (r, texto, msg) => ok(r.aplicados === 0 && (r.rechazados[0]?.motivo ?? '').includes(texto), `${msg} (${r.rechazados[0]?.motivo ?? 'se aplicó'})`);

const conductor = await login('3000000001');
const tecnico = await login('tecnico@demo.tractotag.test');
const jefe = await login('jefe@demo.tractotag.test');
const admin = await login('admin@demo.tractotag.test');

// Datos propios de la corrida
const vehiculo = randomUUID();
await llamar('POST', '/v1/vehiculos', { token: jefe.token,
  cuerpo: { id: vehiculo, tipo: 'tractocamion', placa: `S${sufijo}`, configuracion: '3S2', km_inicial: 1000 } });
let d = await bajar(jefe);
const tipoLlanta = d.tipos_pieza.find((t) => t.codigo === 'LLA').id;
const [pos, pos2, , pos4] = d.posiciones.filter((p) => p.vehiculo_id === vehiculo && p.tipo === 'LLA').map((p) => p.id);
const aceite = d.plantillas_tarea.find((p) => p.codigo === 'T-ACE-MOT');
const otroVehiculo = d.vehiculos.find((v) => v.id !== vehiculo).id;
const [llanta1, llanta2, llanta3] = [randomUUID(), randomUUID(), randomUUID()];
const trabajo = (datos = {}) => ({ vehiculo_id: vehiculo, tipo: 'tarea', km: 1000, realizado_en: AHORA, realizado_por: tecnico.id, ...datos });

console.log('Conductor');
rechaza(await enviar(conductor, ['vehiculos', 'insert', randomUUID(), { tipo: 'remolque', placa: 'X99999' }]), 'solo jefe', 'no crea vehículos');
rechaza(await enviar(conductor, ['piezas', 'insert', randomUUID(), { tipo_pieza_id: tipoLlanta }]), 'solo jefe', 'no crea piezas');
rechaza(await enviar(conductor, ['intervenciones', 'insert', randomUUID(), trabajo({ realizado_por: conductor.id })]), 'solo técnico', 'no registra trabajos');
const lectura = randomUUID();
pasa(await enviar(conductor, ['lecturas_km', 'insert', lectura, { vehiculo_id: vehiculo, km: 1000, leido_en: AHORA }]), 1, 'registra kilometraje');
const novedad = randomUUID();
const reporte = { vehiculo_id: vehiculo, descripcion: 'Ruido (prueba)', reportado_en: AHORA };
rechaza(await enviar(conductor, ['novedades', 'insert', randomUUID(), { ...reporte, reportado_por: jefe.id }]), 'reportado_por', 'no reporta a nombre de otro');
pasa(await enviar(conductor, ['novedades', 'insert', novedad, { ...reporte, reportado_por: conductor.id }],
  ['fotos', 'insert', randomUUID(), { novedad_id: novedad, ruta: 'prueba.jpg', tomada_en: AHORA }]), 2, 'reporta una novedad con foto');

rechaza(await enviar(conductor, ['novedades', 'update', novedad, { estado: 'cerrada' }]), 'solo técnico', 'el conductor no cierra novedades');
rechaza(await enviar(tecnico, ['novedades', 'update', novedad, { descripcion: 'otra cosa' }]), 'RN-09', 'nadie cambia lo que reportó el conductor');
pasa(await enviar(tecnico, ['novedades', 'update', novedad, { estado: 'cerrada' }]), 1, 'el taller marca la novedad como atendida');

console.log('Técnico, jefe y administrador');
rechaza(await enviar(tecnico, ['piezas', 'insert', randomUUID(), { tipo_pieza_id: tipoLlanta }]), 'junto con su instalación', 'el técnico no registra piezas sueltas');
rechaza(await enviar(tecnico, ['intervenciones', 'insert', randomUUID(), trabajo({ realizado_por: jefe.id })]), 'realizado_por', 'el técnico no registra a nombre de otro');
rechaza(await enviar(tecnico, ['lecturas_km', 'anular', lectura, { motivo_anulacion: 'x' }]), 'tus propios', 'el técnico no anula registros ajenos');
const plantilla = { nombre: 'Prueba', sistema: 'motor', intervalo_km: 10 };
const plantillaJefe = randomUUID();
const plantillaAdmin = randomUUID();
rechaza(await enviar(jefe, ['plantillas_tarea', 'insert', plantillaJefe, { ...plantilla, codigo: `J${sufijo}` }]), 'solo administrador', 'el jefe no cambia el catálogo');
pasa(await enviar(admin, ['plantillas_tarea', 'insert', plantillaAdmin, { ...plantilla, codigo: `A${sufijo}` }]), 1, 'el administrador sí');
ok((await bajar(jefe)).tareas_programadas.filter((t) => t.vehiculo_id === vehiculo && t.plantilla_id === plantillaAdmin && t.vence_km === 1010).length === 1, 'y la tarea nueva se programa en los vehículos que ya existen (RF-07)');
rechaza(await enviar(admin, ['intervenciones', 'insert', randomUUID(), trabajo({ realizado_por: admin.id })]), 'solo técnico', 'el administrador no registra trabajos');
rechaza(await enviar(admin, ['tareas_programadas', 'insert', randomUUID(),
  { vehiculo_id: vehiculo, plantilla_id: aceite.id, vence_km: 9, asignada_a: tecnico.id }]), 'solo el jefe', 'el administrador no asigna tareas');
pasa(await enviar(jefe, ...[llanta1, llanta2, llanta3].map((id) => ['piezas', 'insert', id, { tipo_pieza_id: tipoLlanta, costo_cop: 900000 }])), 3, 'el jefe registra piezas');

console.log('Lista de precios (RF-50)');
const precio = randomUUID();
const fila = { tipo_pieza_id: tipoLlanta, marca: 'Marca Prueba', referencia: `P-${sufijo}`, precio_cop: 1500000 };
for (const [quien, nombre] of [[conductor, 'el conductor'], [tecnico, 'el técnico']]) {
  rechaza(await enviar(quien, ['precios_repuesto', 'insert', randomUUID(), fila]), 'solo jefe', `${nombre} no cambia la lista`);
}
pasa(await enviar(jefe, ['precios_repuesto', 'insert', precio, fila]), 1, 'el jefe agrega un precio');
pasa(await enviar(admin, ['precios_repuesto', 'update', precio, { precio_cop: 1450000 }]), 1, 'y el administrador lo corrige');
ok(!(await enviar(jefe, ['precios_repuesto', 'insert', randomUUID(), { ...fila, precio_cop: 0 }])).aplicados, 'un precio de cero no entra');
ok((await bajar(tecnico)).precios_repuesto.find((x) => x.id === precio).precio_cop === 1450000, 'el técnico recibe la lista');

console.log('Cambio de pieza (RF-10)');
const [inst1, inst2, cambio] = [randomUUID(), randomUUID(), randomUUID()];
pasa(await enviar(tecnico, ['instalaciones', 'insert', inst1, { pieza_id: llanta1, posicion_id: pos, desde: AHORA, km_desde: 1000 }]), 1, 'el técnico instala una llanta');
const estadoPieza = async (id) => (await bajar(tecnico)).piezas.find((p) => p.id === id).estado;
ok((await estadoPieza(llanta1)) === 'instalada', 'la pieza queda instalada');
pasa(await enviar(tecnico,
  ['instalaciones', 'cerrar', inst1, { hasta: AHORA, km_hasta: 1000, motivo_retiro: 'desgaste' }],
  ['instalaciones', 'insert', inst2, { pieza_id: llanta2, posicion_id: pos, desde: AHORA, km_desde: 1000 }],
  ['intervenciones', 'insert', cambio, trabajo({ tipo: 'cambio_pieza', posicion_id: pos, pieza_sale_id: llanta1, pieza_entra_id: llanta2 })]), 3, 'cambia una llanta por otra');
ok((await estadoPieza(llanta1)) === 'retirada' && (await estadoPieza(llanta2)) === 'instalada', 'la que sale queda retirada y la que entra, instalada');
const conflicto = await enviar(tecnico, ['instalaciones', 'insert', randomUUID(), { pieza_id: llanta3, posicion_id: pos, desde: AHORA, km_desde: 1000 }]);
ok(conflicto.conflictos.length === 1 && (await estadoPieza(llanta3)) === 'en_bodega', 'una instalación por revisar no cambia el estado de la pieza');
pasa(await enviar(tecnico, ['instalaciones', 'cerrar', inst2, { hasta: AHORA, km_hasta: 1000 }],
  ['instalaciones', 'insert', randomUUID(), { pieza_id: llanta2, posicion_id: pos2, desde: AHORA, km_desde: 1000 }]), 2, 'mueve la llanta a otra posición');
ok((await estadoPieza(llanta2)) === 'instalada', 'la pieza movida sigue instalada (RF-09)');

const [nueva, instNueva] = [randomUUID(), randomUUID()];
pasa(await enviar(tecnico, ['piezas', 'insert', nueva, { tipo_pieza_id: tipoLlanta, codigo: `N${sufijo}` }],
  ['instalaciones', 'insert', instNueva, { pieza_id: nueva, posicion_id: pos4, desde: AHORA, km_desde: 1000 }]), 2, 'el técnico registra una pieza al instalarla (HU-09)');
ok((await estadoPieza(nueva)) === 'instalada', 'y queda instalada');
const otra = await enviar(tecnico, ['piezas', 'insert', randomUUID(), { tipo_pieza_id: tipoLlanta }],
  ['instalaciones', 'cerrar', instNueva, { hasta: AHORA, km_hasta: 1000 }]);
ok(otra.aplicados === 1 && otra.rechazados.length === 1, 'no basta con que el lote traiga otra instalación');

console.log('Lo que descarga el conductor');
await llamar('PATCH', `/v1/vehiculos/${vehiculo}`, { token: jefe.token, cuerpo: { conductor_id: conductor.id } });
d = await bajar(conductor);
ok(d.piezas.length > 0 && d.piezas.every((p) => !('costo_cop' in p) && !('proveedor_id' in p)), 'piezas sin costo ni proveedor');
ok(!d.proveedores && !d.precios_repuesto && d.usuarios.every((u) => !('correo' in u) && !('telefono' in u)), 'sin proveedores, lista de precios ni contactos');
ok((await bajar(tecnico)).piezas.some((p) => p.costo_cop === 900000), 'el técnico sí recibe la pieza completa');

console.log('Cierre de tareas (RF-11, RN-05)');
const tareas = async (filtro) => (await bajar(tecnico)).tareas_programadas.filter((t) => t.vehiculo_id === vehiculo && filtro(t));
const requinteo = (await tareas((t) => t.origen_id === cambio))[0];
const asignar = (quien) => ['tareas_programadas', 'update', requinteo.id, { asignada_a: quien }];
rechaza(await enviar(jefe, asignar(conductor.id)), 'técnicos activos', 'no se asigna a un conductor');
rechaza(await enviar(tecnico, asignar(tecnico.id)), 'solo jefe', 'el técnico no asigna');
pasa(await enviar(jefe, asignar(tecnico.id)), 1, 'el jefe asigna por la sincronización (RF-16)');
ok((await tareas((t) => t.id === requinteo.id))[0].estado === 'asignada', 'y la tarea queda asignada');
pasa(await enviar(tecnico, ['intervenciones', 'insert', randomUUID(), trabajo({ tarea_id: requinteo.id, posicion_id: pos })]), 1, 'registra el requinteo');
rechaza(await enviar(jefe, asignar(null)), 'ya está cerrada', 'una asignación que llega tarde no reabre la tarea');
ok((await tareas((t) => t.plantilla_id === requinteo.plantilla_id)).map((t) => t.estado).join() === 'cerrada', 'el requinteo se cierra y no se repite');

// La que se programó sola al registrar el vehículo (RF-13) no cuenta aquí.
const inicial = (await tareas((t) => t.plantilla_id === aceite.id))[0].id;
const tarea = randomUUID();
await enviar(jefe, ['tareas_programadas', 'insert', tarea, { vehiculo_id: vehiculo, plantilla_id: aceite.id, vence_km: 1000 }]);
rechaza(await enviar(tecnico, ['intervenciones', 'insert', randomUUID(), trabajo({ tarea_id: tarea, vehiculo_id: otroVehiculo })]), 'otro vehículo', 'no cierra una tarea de otro vehículo');
const foto = (id) => ['fotos', 'insert', randomUUID(), { intervencion_id: id, ruta: 'prueba.jpg', tomada_en: AHORA }];
const malo = randomUUID();
pasa(await enviar(tecnico, ['intervenciones', 'insert', malo, trabajo({ tarea_id: tarea, resultado: 'rechazado', observaciones: 'x' })], foto(malo)), 2, 'registra un trabajo rechazado');
const aceites = () => tareas((t) => t.plantilla_id === aceite.id && t.id !== inicial);
ok((await aceites()).map((t) => t.estado).join() === 'pendiente', 'un trabajo rechazado no cierra la tarea');
const [hecho, repetido] = [randomUUID(), randomUUID()];
await enviar(tecnico, ['intervenciones', 'insert', hecho, trabajo({ tarea_id: tarea, km: 1200 })]);
let lista = await aceites();
const siguiente = lista.find((t) => t.origen_id === hecho);
// El día depende de la zona horaria de la base: Bogotá con Docker Compose, UTC en otros ambientes. De noche no son el mismo.
const fechas = ['UTC', 'America/Bogota'].map((timeZone) => new Date(AHORA).toLocaleDateString('en-CA', { timeZone }))
  .map((dia) => new Date(Date.parse(dia) + aceite.intervalo_dias * 86400000).toISOString().slice(0, 10));
ok(lista.length === 2 && lista.find((t) => t.id === tarea).estado === 'cerrada' && siguiente?.vence_km === 1200 + aceite.intervalo_km
   && fechas.includes(siguiente.vence_fecha), 'cierra la tarea y programa la siguiente desde el km y la fecha reales');
pasa(await enviar(tecnico, ['intervenciones', 'insert', repetido, trabajo({ tarea_id: tarea, km: 1250 })]), 1, 'un segundo registro de la misma tarea se acepta');
ok((await aceites()).length === 2, 'pero no programa otra siguiente');
await enviar(tecnico, ['intervenciones', 'anular', hecho, { motivo_anulacion: 'duplicado' }]);
lista = await aceites();
ok(lista.find((t) => t.id === tarea).estado === 'cerrada' && lista.find((t) => t.id === siguiente.id).estado === 'pendiente',
   'anular uno de los dos deja todo como está');

const tarea2 = randomUUID();
await enviar(jefe, ['tareas_programadas', 'insert', tarea2, { vehiculo_id: vehiculo, plantilla_id: aceite.id, vence_km: 1000 }]);
const equivocado = randomUUID();
await enviar(tecnico, ['intervenciones', 'insert', equivocado, trabajo({ tarea_id: tarea2 })]);
pasa(await enviar(tecnico, ['intervenciones', 'anular', equivocado, { motivo_anulacion: 'vehículo equivocado' }]), 1, 'el técnico anula su propio registro');
lista = await aceites();
ok(lista.find((t) => t.id === tarea2).estado === 'pendiente' && lista.find((t) => t.origen_id === equivocado).estado === 'cancelada',
   'al anular, la tarea se reabre y la siguiente se cancela');

console.log(fallas === 0 ? '\nROLES OK' : `\n${fallas} prueba(s) fallaron`);
process.exit(fallas === 0 ? 0 : 1);
