// Prueba de tareas de mantenimiento contra la API corriendo (RF-16 asignar, RF-19 panel).
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/mantenimiento.mjs
// Requiere la base con las semillas ficticias (make db).

import { randomUUID } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const JEFE_A = '00000000-0000-7000-8000-000000000101';
const TECNICO_A = '00000000-0000-7000-8000-000000000102';
const TAREA_A = '00000000-0000-7000-8000-000000005001';
const TAREA_B = '00000000-0000-7000-8000-000000005002';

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
const jefeOtra = await login('jefe@prueba.tractotag.test');

console.log('Panel de vencimientos (RF-19)');
const panel = await llamar('GET', '/v1/tareas/vencimientos', { token: jefe });
ok(panel.status === 200 && Array.isArray(panel.json), 'el jefe ve el panel');
ok(panel.json.some((t) => t.id === TAREA_A), 'el panel incluye las tareas de la flota de la empresa');
ok(panel.json.every((t) => ['rojo', 'amarillo', 'verde'].includes(t.color)), 'cada tarea tiene color');
const soloRojas = await llamar('GET', '/v1/tareas/vencimientos?estado=rojo', { token: jefe });
ok(soloRojas.json.every((t) => t.color === 'rojo'), 'el filtro estado=rojo solo devuelve rojas');
const tecnicoPanel = await llamar('GET', '/v1/tareas/vencimientos', { token: tecnico });
ok(tecnicoPanel.status === 403, 'el técnico no ve el panel (403)');
const estadoInvalido = await llamar('GET', '/v1/tareas/vencimientos?estado=azul', { token: jefe });
ok(estadoInvalido.status === 400, 'un estado inválido se rechaza (400)');

console.log('Asignación de tareas (RF-16)');
const asignar = await llamar('POST', `/v1/tareas/${TAREA_A}/asignar`, { token: jefe, cuerpo: { usuario_id: TECNICO_A } });
ok(asignar.status === 200 && asignar.json.asignada_a === TECNICO_A && asignar.json.estado === 'asignada',
   'el jefe asigna una tarea a un técnico');
const aTecnico = await llamar('POST', `/v1/tareas/${TAREA_B}/asignar`, { token: tecnico, cuerpo: { usuario_id: TECNICO_A } });
ok(aTecnico.status === 403, 'el técnico no puede asignar tareas (403)');
const aJefe = await llamar('POST', `/v1/tareas/${TAREA_B}/asignar`, { token: jefe, cuerpo: { usuario_id: JEFE_A } });
ok(aJefe.status === 400, 'no se asigna a quien no es técnico (400)');
const ajena = await llamar('POST', `/v1/tareas/${TAREA_B}/asignar`, { token: jefeOtra, cuerpo: { usuario_id: TECNICO_A } });
ok(ajena.status === 404, 'el jefe de otra empresa no ve ni asigna la tarea (404)');
const inexistente = await llamar('POST', `/v1/tareas/${randomUUID()}/asignar`, { token: jefe, cuerpo: { usuario_id: TECNICO_A } });
ok(inexistente.status === 404, 'una tarea inexistente responde 404');

console.log(fallas === 0 ? '\nMANTENIMIENTO OK' : `\n${fallas} prueba(s) fallaron`);
process.exit(fallas === 0 ? 0 : 1);
