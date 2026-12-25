// Prueba gratis, pagos y cuenta limitada (RF-44). Está apagado por defecto: levanta otra copia de la API que lo tiene encendido y
// comprueba también una apagada. Mueve fechas y anota pagos con el usuario dueño de la base, como lo hace el dueño del proyecto.
// Uso:  make api-cobros   (requiere make db)

import { spawn } from 'node:child_process';
import { randomInt, randomUUID } from 'node:crypto';
import pg from 'pg';

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};
const copia = (puerto, cobros) => spawn('node', ['dist/main.js'], { stdio: 'inherit',
  env: { ...process.env, NODE_ENV: 'test', PORT: String(puerto), REGISTRO_ABIERTO: '1', COBROS: cobros } });
async function lista(puerto) {
  for (let i = 0; i < 60; i++) {
    if (await fetch(`http://127.0.0.1:${puerto}/health`).then((r) => r.ok, () => false)) return;
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error('la API no levantó');
}
async function llamar(metodo, ruta, cuerpo, token, puerto = 3103) {
  const r = await fetch(`http://127.0.0.1:${puerto}/v1${ruta}`, { method: metodo, body: cuerpo && JSON.stringify(cuerpo),
    headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) } });
  const t = await r.text();
  return { status: r.status, json: t ? JSON.parse(t) : null };
}

const apis = [copia(3103, '1'), copia(3104, '0')];
const dueno = new pg.Client({ connectionString: process.env.DUENO_URL });
try {
  await Promise.all([lista(3103), lista(3104), dueno.connect()]);
  const n = String(randomInt(100000000, 999999999));
  const p = [41, 37, 29, 23, 19, 17, 13, 7, 3];
  const r = [...n].reduce((s, c, i) => s + c * p[i], 0) % 11;
  const nit = `${n}-${r < 2 ? r : 11 - r}`;
  const clave = 'clave-de-prueba-1';
  const celular = randomUUID();
  const alta = (await llamar('POST', '/auth/registro', { empresa: 'Cobros de Prueba', nit, nombre: 'Pilar', correo: `cobros${n}@prueba.test`, clave, dispositivo_id: celular })).json;
  const admin = alta.token_acceso;
  const jefa = (await llamar('POST', '/usuarios', { nombre: 'Ana', correo: `ana${n}@prueba.test`, rol: 'jefe_taller', clave }, admin)).json;
  const celularJefa = randomUUID();
  const tJefa = (await llamar('POST', '/auth/login', { usuario: `ana${n}@prueba.test`, clave, dispositivo_id: celularJefa })).json.token_acceso;
  const placa = () => `K${randomInt(10000, 99999)}`;
  const v = (await llamar('POST', '/vehiculos', { tipo: 'tractocamion', placa: placa(), configuracion: '3S2', km_inicial: 1000 }, admin)).json;
  const cuenta = async (token = admin) => (await llamar('GET', '/cuenta', null, token)).json;
  const lote = randomUUID();
  const km = { lote_id: lote, dispositivo_id: celularJefa, cambios: [{ tabla: 'lecturas_km', operacion: 'insert', id: randomUUID(),
    hecho_en: new Date().toISOString(), datos: { vehiculo_id: v.id, km: 1200, leido_en: new Date().toISOString() } }] };

  console.log('Prueba gratis');
  const nueva = await cuenta();
  ok(nueva.estado === 'prueba' && nueva.debe === 0 && nueva.primer_cobro > nueva.prueba_hasta, 'una cuenta nueva empieza en prueba y sabe cuándo paga');
  ok((await llamar('GET', '/cuenta')).status === 401, 'exige haber entrado');

  console.log('Con un pago atrasado');
  // Tres meses de uso: el cobro del mes pasado ya pasó de su día 10.
  await dueno.query(`UPDATE tt.suscripciones SET prueba_hasta = (date_trunc('month', now()) - interval '3 months')::date WHERE empresa_id = $1`, [alta.usuario.empresa_id]);
  await dueno.query(`UPDATE tt.periodos_vehiculo SET desde = now() - interval '120 days' WHERE empresa_id = $1`, [alta.usuario.empresa_id]);
  const debe = await cuenta();
  ok(debe.estado === 'limitada' && debe.debe > 0 && debe.cobros.length === 3 && debe.cobros[0].lineas[0].valor === 60000, 'el administrador ve cuánto debe y por qué');
  const deJefa = await cuenta(tJefa);
  ok(deJefa.estado === 'limitada' && !('debe' in deJefa) && !('pagos' in deJefa), 'el resto del equipo solo ve que está limitada');
  const envio = await llamar('POST', '/sync/push', km, tJefa);
  ok(envio.status === 402 && envio.json.detail.includes('pago pendiente'), 'no recibe registros nuevos, y dice por qué');
  for (const [que, metodo, ruta, cuerpo] of [['vehículos', 'POST', '/vehiculos', { tipo: 'tractocamion', placa: placa(), configuracion: '3S2', km_inicial: 1 }],
    ['usuarios', 'POST', '/usuarios', { nombre: 'x', telefono: '3000000097', rol: 'conductor', clave }], ['cambios al vehículo', 'PATCH', `/vehiculos/${v.id}`, { marca: 'x' }]]) {
    ok((await llamar(metodo, ruta, cuerpo, admin)).status === 402, `tampoco ${que}`);
  }
  ok((await llamar('GET', '/sync/pull?cursor=0&limite=2000', null, tJefa)).json.cambios.vehiculos.length === 1
     && (await llamar('GET', '/vehiculos', null, admin)).status === 200, 'sigue viendo todo');
  ok((await llamar('POST', `/reportes/vehiculo/${v.id}`, { formato: 'pdf' }, admin)).status === 202, 'y descarga sus reportes');
  ok((await llamar('POST', '/auth/login', { usuario: `cobros${n}@prueba.test`, clave })).status === 200, 'puede volver a entrar');
  ok((await llamar('PATCH', '/empresa', { comparte_desgaste: false }, admin)).status === 200, 'retirar el permiso de sus datos');
  ok((await llamar('GET', '/cuenta', null, admin, 3104)).json.cobra === false && (await llamar('PATCH', `/vehiculos/${v.id}`, { marca: 'x' }, admin, 3104)).status === 200,
     'con los cobros apagados no se limita a nadie');

  console.log('Al pagar');
  const pagar = (valor, ref) => dueno.query(`SELECT tt.anotar_pago($1, $2, 'pse', $3, current_date) AS r`, [nit, valor, ref]).then((x) => x.rows[0].r, (e) => e.code);
  await pagar(debe.debe, `R${n}`);
  ok(await pagar(debe.debe, `R${n}`) === '23505', 'el mismo pago no se anota dos veces');
  const aldia = await cuenta();
  ok(aldia.estado === 'al_dia' && aldia.debe === 0 && aldia.pagos[0].referencia === `R${n}`, 'queda al día y ve su pago');
  const otraVez = await llamar('POST', '/sync/push', km, tJefa);
  ok(otraVez.status === 200 && otraVez.json.aplicados === 1, 'y el mismo lote que esperaba en el celular entra completo');

  await dueno.query('DELETE FROM tt.pagos WHERE empresa_id = $1', [alta.usuario.empresa_id]);
  ok((await cuenta()).estado === 'limitada' && (await llamar('PATCH', `/usuarios/${jefa.id}`, { activo: false }, admin)).status === 200, 'limitada, puede desactivar a alguien');
  ok((await llamar('POST', '/auth/borrado', { alcance: 'cuenta', clave }, admin)).status === 204, 'y borrar la cuenta');
  ok((await dueno.query('SELECT 1 FROM tt.cobros WHERE empresa_id = $1', [alta.usuario.empresa_id])).rowCount === 0, 'sin dejar sus cobros');
} finally {
  for (const a of apis) a.kill();
  await dueno.end();
}
console.log(fallas ? `\n${fallas} FALLAS` : '\nCOBROS OK');
process.exit(fallas ? 1 : 0);
