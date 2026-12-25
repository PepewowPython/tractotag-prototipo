// Registro de cuentas, de empresa con NIT o personales con documento (POST /auth/registro, RF-40). Está apagado por defecto: levanta otra copia
// de la API que lo tiene encendido y comprueba también una apagada.
// Uso:  make api-registro   (requiere make db)

import { spawn } from 'node:child_process';
import { randomInt, randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';

let fallas = 0;
const ok = (cond, msg) => {
  console.log(`${cond ? '  ok ' : '  FALLA'} ${msg}`);
  if (!cond) fallas++;
};
const copia = (puerto, encendido) => spawn('node', ['dist/main.js'], { stdio: 'inherit',
  env: { ...process.env, NODE_ENV: 'test', PORT: String(puerto), REGISTRO_ABIERTO: encendido } });
async function lista(puerto) {
  for (let i = 0; i < 60; i++) {
    if (await fetch(`http://127.0.0.1:${puerto}/health`).then((r) => r.ok, () => false)) return;
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error('la API no levantó');
}
async function llamar(metodo, ruta, cuerpo, token, puerto = 3101) {
  const r = await fetch(`http://127.0.0.1:${puerto}/v1${ruta}`, { method: metodo, body: cuerpo && JSON.stringify(cuerpo),
    headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: `Bearer ${token}` } : {}) } });
  const t = await r.text();
  return { status: r.status, json: t ? JSON.parse(t) : null };
}
// El mismo cálculo de la DIAN, escrito aparte del de la API.
function conDigito(n) {
  const p = [41, 37, 29, 23, 19, 17, 13, 7, 3];
  const r = [...n].reduce((s, c, i) => s + c * p[i], 0) % 11;
  return `${n}-${r < 2 ? r : 11 - r}`;
}

const apis = [copia(3101, '1'), copia(3102, '0')];
try {
  await Promise.all([lista(3101), lista(3102)]);
  const n = String(randomInt(800000000, 899999999));
  const nit = conDigito(n);
  const correo = `admin${n}@prueba.test`;
  const datos = { empresa: 'Transportes de Prueba S.A.S.', nit, nombre: 'Pilar Prueba', correo, clave: 'clave-de-prueba-1', dispositivo_id: randomUUID() };
  const registrar = (cambios = {}, puerto) => llamar('POST', '/auth/registro', { ...datos, dispositivo_id: randomUUID(), ...cambios }, null, puerto);

  console.log('Apagado');
  ok((await registrar({}, 3102)).status === 503, 'si no está encendido no crea nada');
  ok((await llamar('GET', '/version', null, null, 3102)).json.registro_abierto === false
     && (await llamar('GET', '/version')).json.registro_abierto === true, 'la app puede saber si ofrecerlo');

  console.log('Datos');
  ok(conDigito('800197268') === '800197268-4', 'el cálculo da el dígito de un NIT público conocido (DIAN)');
  const malDigito = `${n}-${(Number(nit.at(-1)) + 1) % 10}`;
  for (const [que, c] of [['sin dígito de verificación', { nit: n }], ['con el dígito equivocado', { nit: malDigito }], ['con letras', { nit: 'ABC123456-1' }],
    ['demasiado corto', { nit: '123-1' }], ['sin NIT', { nit: undefined }], ['con un correo mal escrito', { correo: 'pilar' }],
    ['con una clave corta', { clave: 'corta' }], ['sin nombre de empresa', { empresa: ' ' }]]) {
    ok((await registrar(c)).status === 400, `rechaza ${que}`);
  }

  console.log('Registro');
  const altas = await Promise.all([registrar(), registrar()]);
  ok(altas.map((a) => a.status).sort().join() === '201,409', 'dos toques seguidos crean una sola empresa');
  const alta = altas.find((a) => a.status === 201).json;
  ok(alta.usuario.rol === 'administrador' && alta.usuario.plan === 'empresa', 'quien la registra queda de administrador, con plan de empresa');
  const conPuntos = `${n.slice(0, 3)}.${n.slice(3, 6)}.${n.slice(6)} - ${nit.at(-1)}`;
  const mismoNit = await registrar({ nit: conPuntos, correo: `otro${n}@prueba.test` });
  ok(mismoNit.status === 409 && mismoNit.json.detail.includes('NIT'), 'el mismo NIT con puntos no entra dos veces');
  ok((await llamar('POST', '/auth/login', { usuario: `otro${n}@prueba.test`, clave: datos.clave })).status === 401, 'y el intento no deja un usuario suelto');
  const n2 = conDigito(String(randomInt(700000000, 799999999)));
  ok((await registrar({ nit: n2, correo: correo.toUpperCase() })).status === 409, 'un correo que ya tiene cuenta no abre otra');
  ok((await llamar('POST', '/auth/login', { usuario: correo, clave: datos.clave })).status === 200, 'vuelve a entrar con su correo y contraseña');

  console.log('Cuenta personal, con documento');
  const cc = { tipo: 'CC', numero: `1${n}` };
  const persona = { empresa: undefined, nit: undefined, documento: cc, nombre: 'Pedro Dueño', correo: `pedro${n}@prueba.test` };
  ok((await registrar({ documento: cc })).status === 400 && (await registrar({ ...persona, documento: undefined })).status === 400, 'exige NIT o documento, no los dos ni ninguno');
  for (const [que, documento] of [['un tipo que no existe', { tipo: 'NIT', numero: '123456' }], ['letras', { tipo: 'CC', numero: 'abc' }], ['muy pocas cifras', { tipo: 'CC', numero: '12' }]]) {
    ok((await registrar({ ...persona, documento })).status === 400, `rechaza ${que}`);
  }
  const suya = await registrar(persona);
  ok(suya.status === 201 && suya.json.usuario.plan === 'individual' && suya.json.usuario.rol === 'jefe_taller', 'queda con plan individual');
  const repetida = await registrar({ ...persona, documento: { tipo: 'CC', numero: ` ${cc.numero.slice(0, 1)}.${cc.numero.slice(1)}` }, correo: `otro.pedro${n}@prueba.test` });
  ok(repetida.status === 409 && !/documento|cédula/i.test(repetida.json.detail), 'el mismo documento no abre otra, y la respuesta no dice de quién es');
  ok((await llamar('POST', '/auth/login', { usuario: persona.correo, clave: datos.clave })).status === 200, 'entra con su correo y contraseña');
  ok((await llamar('POST', '/usuarios', { nombre: 'x', telefono: '3000000096', rol: 'conductor', clave: 'clave-inicial-1' }, suya.json.token_acceso)).status === 403, 'no agrega más personas');

  console.log('La empresa nueva');
  const { json: { cambios } } = await llamar('GET', '/sync/pull?cursor=0&limite=2000', null, alta.token_acceso);
  ok(cambios.empresas.length === 1 && cambios.empresas[0].nit === nit && cambios.usuarios.length === 1, 've solo lo suyo, con el NIT guardado sin puntos');
  ok(cambios.tipos_pieza.length > 0 && cambios.plantillas_tarea.length > 0, 'empieza con un catálogo');
  const jefe = await llamar('POST', '/usuarios', { nombre: 'Ana Jefa', correo: `jefa${n}@prueba.test`, rol: 'jefe_taller', clave: 'clave-inicial-1' }, alta.token_acceso);
  ok(jefe.status === 201 && jefe.json.empresa_id === alta.usuario.empresa_id, 'agrega a su jefe de taller');
  const placa = () => `R${String(randomInt(10000, 99999))}`;
  const vs = [];
  for (let i = 0; i < 2; i++) vs.push((await llamar('POST', '/vehiculos', { tipo: 'tractocamion', placa: placa(), configuracion: '3S2', km_inicial: 1000 }, alta.token_acceso)).status);
  ok(vs.join() === '201,201', 'y registra más de un tractocamión');

  console.log('Borrar la cuenta (RF-42)');
  const entrar = async (usuario, clave) => (await llamar('POST', '/auth/login', { usuario, clave, dispositivo_id: randomUUID() }));
  const borrar = (token, cuerpo) => llamar('POST', '/auth/borrado', cuerpo, token);
  const ve = async (token) => (await llamar('GET', '/auth/borrado', null, token)).json;
  const deJefa = await entrar(`jefa${n}@prueba.test`, 'clave-inicial-1');
  const tJefa = deJefa.json.token_acceso;
  ok((await ve(tJefa)).alcance === 'persona', 'quien trabaja en una empresa solo borra sus datos');
  const deAdmin = await ve(alta.token_acceso);
  ok(deAdmin.alcance === 'cuenta' && deAdmin.personas === 2 && deAdmin.vehiculos === 2, 'el único administrador ve que se borra toda la empresa');
  ok((await llamar('GET', '/auth/borrado')).status === 401 && (await llamar('POST', '/auth/borrado', { alcance: 'persona', clave: 'x' })).status === 401, 'exige haber entrado');
  ok((await borrar(tJefa, { alcance: 'persona', clave: 'otra-clave-1' })).status === 403, 'con otra contraseña no borra');
  ok((await borrar(tJefa, { alcance: 'cuenta', clave: 'clave-inicial-1' })).status === 409, 'no puede pedir que se borre la empresa');
  ok((await borrar(tJefa, { alcance: 'persona' })).status === 400 && (await borrar(tJefa, { alcance: 'todo', clave: 'clave-inicial-1' })).status === 400, 'rechaza un pedido incompleto');
  ok((await entrar(`jefa${n}@prueba.test`, 'clave-inicial-1')).status === 200, 'y después de esos intentos sigue entrando');
  ok((await borrar(tJefa, { alcance: 'persona', clave: 'clave-inicial-1' })).status === 204, 'con la suya se borra');
  ok((await entrar(`jefa${n}@prueba.test`, 'clave-inicial-1')).status === 401
     && (await llamar('POST', '/auth/refresh', { refresh_token: deJefa.json.refresh_token })).status === 401, 'ya no entra, ni con la sesión que tenía');
  const { json: { cambios: tras } } = await llamar('GET', '/sync/pull?cursor=0&limite=2000', null, alta.token_acceso);
  const sinNombre = tras.usuarios.find((u) => u.id === jefe.json.id);
  ok(sinNombre.nombre === 'Usuario eliminado' && !sinNombre.correo && !JSON.stringify(tras).includes(`jefa${n}`), 'su nombre y su correo no le llegan a nadie');
  ok(!(await llamar('GET', '/usuarios', null, alta.token_acceso)).json.datos?.some((u) => u.id === jefe.json.id)
     && (await llamar('PATCH', `/usuarios/${jefe.json.id}`, { activo: true, correo: `x${n}@prueba.test` }, alta.token_acceso)).status === 404, 'el administrador no la ve ni la reactiva');
  const otra = { nombre: 'Otro Admin', correo: `admin2${n}@prueba.test`, rol: 'administrador', clave: 'clave-inicial-2' };
  const segundo = await llamar('POST', '/usuarios', otra, alta.token_acceso);
  ok(segundo.status === 201 && (await borrar(alta.token_acceso, { alcance: 'cuenta', clave: datos.clave })).status === 409, 'si ya hay otro administrador, no borra la empresa que vio antes');
  await llamar('PATCH', `/usuarios/${segundo.json.id}`, { activo: false }, alta.token_acceso);
  const carpeta = `${process.env.CARPETA_ARCHIVOS}/${alta.usuario.empresa_id}`;
  mkdirSync(`${carpeta}/2026/12`, { recursive: true });
  writeFileSync(`${carpeta}/2026/12/foto.jpg`, 'x');
  ok((await borrar(alta.token_acceso, { alcance: 'cuenta', clave: datos.clave })).status === 204 && !existsSync(carpeta), 'el único administrador borra la empresa, con sus archivos');
  ok((await entrar(correo, datos.clave)).status === 401 && (await llamar('GET', '/auth/borrado', null, alta.token_acceso)).status === 401, 'y ya no existe');
  ok((await registrar()).status === 201, 'el NIT y el correo quedan libres');
  ok((await ve(suya.json.token_acceso)).alcance === 'cuenta' && (await borrar(suya.json.token_acceso, { alcance: 'cuenta', clave: datos.clave })).status === 204, 'la cuenta personal se borra completa');
  ok((await registrar(persona)).status === 201, 'y su documento queda libre');
  const pagina = await fetch('http://127.0.0.1:3101/borrar-cuenta');
  ok(pagina.status === 200 && pagina.headers.get('content-security-policy')?.includes("default-src 'none'"), 'hay una página para hacerlo sin la app');
} finally {
  for (const a of apis) a.kill();
}
console.log(fallas ? `\n${fallas} FALLAS` : '\nREGISTRO OK');
process.exit(fallas ? 1 : 0);
