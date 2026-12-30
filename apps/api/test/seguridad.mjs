// Pruebas de seguridad (pentest) de la API. Verifican que una empresa NO pueda ver ni tocar datos de otra,
// que no haya fuerza bruta ni inyección SQL, y que los roles y los tokens se respeten.
// Cada caso es un ATAQUE: "ok" significa que la defensa aguantó. Un "FALLA" es un hueco real.
//
// Se corre contra una pila desechable con las dos empresas ficticias de las semillas:
//   A = Transportes Demo S.A.S. (jefe@demo.tractotag.test)   — la víctima
//   B = Carga de Prueba Ltda.   (jefe@prueba.tractotag.test) — la atacante
// Uso:  API_URL=http://127.0.0.1:3001 node apps/api/test/seguridad.mjs

import { createHmac } from 'node:crypto';

const API = process.env.API_URL || 'http://127.0.0.1:3001';
const CLAVE = 'tractotag-dev';
let fallas = 0;
let total = 0;

function ok(cond, nombre, detalle = '') {
  total++;
  if (cond) console.log(`  ok     ${nombre}`);
  else {
    fallas++;
    console.log(`  FALLA  ${nombre}${detalle ? `  → ${detalle}` : ''}`);
  }
}

async function pedir(metodo, ruta, { token, cuerpo, raw, tipo } = {}) {
  const headers = {};
  if (token) headers.authorization = `Bearer ${token}`;
  if (cuerpo !== undefined) headers['content-type'] = tipo || 'application/json';
  const r = await fetch(`${API}${ruta}`, {
    method: metodo,
    headers,
    body: cuerpo !== undefined ? (raw ? cuerpo : JSON.stringify(cuerpo)) : undefined,
  });
  let json = null;
  try { json = await r.json(); } catch { /* sin cuerpo */ }
  return { status: r.status, json };
}

async function entrar(usuario) {
  const r = await pedir('POST', '/v1/auth/login', { cuerpo: { usuario, clave: CLAVE } });
  if (r.status !== 200) throw new Error(`No pude entrar como ${usuario}: ${r.status} ${JSON.stringify(r.json)}`);
  return r.json;
}

// Saca los ids de una empresa leyendo su propia sincronización (lo que esa empresa sí puede ver).
// Recorre todas las páginas y conserva el estado más reciente de cada fila.
async function inventario(token) {
  const porTabla = {};
  for (let cursor = 0, mas = true; mas;) {
    const { status, json } = await pedir('GET', `/v1/sync/pull?cursor=${cursor}&limite=2000`, { token });
    if (status !== 200) throw new Error(`pull respondió ${status}: ${JSON.stringify(json)}`);
    for (const [tabla, filas] of Object.entries(json.cambios || {})) {
      const mapa = porTabla[tabla] ??= new Map();
      for (const f of filas) mapa.set(f.id, f);
    }
    cursor = json.siguiente_cursor;
    mas = json.hay_mas;
  }
  const c = Object.fromEntries(Object.entries(porTabla).map(([tabla, mapa]) => [tabla, [...mapa.values()]]));
  return {
    cambios: c,
    vehiculo: (c.vehiculos || [])[0],
    vehiculos: c.vehiculos || [],
    tecnico: (c.usuarios || []).find((u) => u.rol === 'tecnico'),
    tarea: (c.tareas_programadas || [])[0],
    placas: (c.vehiculos || []).map((v) => v.placa),
  };
}

function jwtFalso(payload, { alg = 'none', secreto } = {}) {
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const cabecera = b64({ alg, typ: 'JWT' });
  const cuerpo = b64(payload);
  if (alg === 'none') return `${cabecera}.${cuerpo}.`;
  const firma = createHmac('sha256', secreto).update(`${cabecera}.${cuerpo}`).digest('base64url');
  return `${cabecera}.${cuerpo}.${firma}`;
}

async function main() {
  console.log(`Pentest contra ${API}`);
  const A = await entrar('jefe@demo.tractotag.test'); // víctima
  const B = await entrar('jefe@prueba.tractotag.test'); // atacante
  const adminA = await entrar('admin@demo.tractotag.test');
  const conductorA = await entrar('3000000001');
  const invA = await inventario(A.token_acceso);
  const invB = await inventario(B.token_acceso);
  const tokB = B.token_acceso;

  // ───────────────────────── 1. Aislamiento entre empresas ─────────────────────────
  console.log('\n1. Una empresa no ve ni toca datos de otra (IDOR / RLS)');
  const vA = invA.vehiculo;             // vehículo de la empresa A
  ok(invA.placas.includes('TDM101'), 'preparación: A tiene sus vehículos', JSON.stringify(invA.placas));

  // B intenta LEER un vehículo de A por su id.
  {
    const r = await pedir('GET', `/v1/vehiculos/${vA.id}`, { token: tokB });
    ok(r.status === 404, 'B no puede LEER un vehículo de A por id', `status ${r.status}`);
  }
  // B intenta EDITAR la placa de un vehículo de A.
  {
    const r = await pedir('PATCH', `/v1/vehiculos/${vA.id}`, { token: tokB, cuerpo: { marca: 'HACKEADO' } });
    const despues = await pedir('GET', `/v1/vehiculos/${vA.id}`, { token: A.token_acceso });
    ok(r.status === 404 && despues.json.marca !== 'HACKEADO',
      'B no puede EDITAR un vehículo de A', `status ${r.status}, marca quedó ${despues.json.marca}`);
  }
  // B intenta registrar kilometraje a un vehículo de A.
  {
    const r = await pedir('POST', `/v1/vehiculos/${vA.id}/km`, { token: tokB, cuerpo: { km: 9_999_999 } });
    ok(r.status === 404, 'B no puede registrar km en un vehículo de A', `status ${r.status}`);
  }
  // B intenta asignar una tarea de A a un técnico de A.
  if (invA.tarea && invA.tecnico) {
    const r = await pedir('POST', `/v1/tareas/${invA.tarea.id}/asignar`, { token: tokB, cuerpo: { usuario_id: invA.tecnico.id } });
    ok(r.status >= 400, 'B no puede asignar una tarea de A', `status ${r.status}`);
  }
  // B pide la URL de una foto de A (si hay fotos sembradas).
  {
    const fotoA = (invA.cambios.fotos || [])[0];
    if (fotoA) {
      const r = await pedir('GET', `/v1/fotos/${fotoA.id}/url`, { token: tokB });
      ok(r.status === 404, 'B no puede pedir la URL de una foto de A', `status ${r.status}`);
    } else {
      console.log('  --     (sin fotos sembradas; no se prueba el acceso a fotos ajenas)');
    }
  }
  // Al sincronizar, B solo ve lo suyo: nada de A.
  {
    const crudo = JSON.stringify(invB.cambios);
    const sinTDM = !crudo.includes('TDM101') && !crudo.includes('TDM102') && !crudo.includes('R90001');
    ok(sinTDM && invB.vehiculos.length === 1 && invB.vehiculos[0].placa === 'TPR201',
      'B al sincronizar solo ve su propio vehículo', `ve ${JSON.stringify(invB.placas)}`);
  }
  // B empuja (sync/push) un cambio sobre un vehículo de A.
  {
    const lote = {
      lote_id: '00000000-0000-7000-8000-0000000000b1',
      dispositivo_id: '00000000-0000-7000-8000-0000000000b2',
      cambios: [{ tabla: 'vehiculos', op: 'update', id: vA.id, datos: { marca: 'INYECTADO', empresa_id: A.usuario.empresa_id } }],
    };
    const r = await pedir('POST', '/v1/sync/push', { token: tokB, cuerpo: lote });
    const despues = await pedir('GET', `/v1/vehiculos/${vA.id}`, { token: A.token_acceso });
    ok(despues.json.marca !== 'INYECTADO', 'B no puede alterar un vehículo de A por sync/push',
      `status ${r.status}, marca quedó ${despues.json.marca}`);
  }

  // ───────────────────────── 2. Autenticación y tokens ─────────────────────────
  console.log('\n2. Autenticación y manipulación de tokens');
  ok((await pedir('GET', '/v1/vehiculos')).status === 401, 'sin token no se entra');
  ok((await pedir('GET', '/v1/vehiculos', { token: 'basura.basura.basura' })).status === 401, 'un token con basura se rechaza');
  // Token forjado con alg:none, con la empresa de A.
  {
    const falso = jwtFalso({ sub: A.usuario.id, emp: A.usuario.empresa_id, rol: 'administrador', typ: 'acceso' });
    ok((await pedir('GET', '/v1/vehiculos', { token: falso })).status === 401, 'un token alg:none se rechaza');
  }
  // Token firmado con un secreto adivinado.
  {
    const falso = jwtFalso({ sub: A.usuario.id, emp: A.usuario.empresa_id, rol: 'administrador', typ: 'acceso' },
      { alg: 'HS256', secreto: 'secret' });
    ok((await pedir('GET', '/v1/vehiculos', { token: falso })).status === 401, 'un token firmado con un secreto débil se rechaza');
  }
  // Confusión de tipo: refresh usado como token de acceso, y acceso usado como refresh.
  ok((await pedir('GET', '/v1/vehiculos', { token: B.refresh_token })).status === 401, 'un refresh token no sirve como token de acceso');
  ok((await pedir('POST', '/v1/auth/refresh', { cuerpo: { refresh_token: B.token_acceso } })).status === 401, 'un token de acceso no sirve para renovar');
  // Firma alterada.
  {
    const partes = B.token_acceso.split('.');
    const roto = `${partes[0]}.${partes[1]}.${partes[2].slice(0, -2)}XX`;
    ok((await pedir('GET', '/v1/vehiculos', { token: roto })).status === 401, 'un token con la firma alterada se rechaza');
  }

  // ───────────────────────── 3. Fuerza bruta ─────────────────────────
  console.log('\n3. Fuerza bruta en el inicio de sesión');
  {
    let bloqueado = 0;
    for (let i = 0; i < 14; i++) {
      const r = await pedir('POST', '/v1/auth/login', { cuerpo: { usuario: 'victima@fuerza.test', clave: `malo-${i}` } });
      if (r.status === 429) bloqueado++;
    }
    ok(bloqueado > 0, 'tras varios intentos fallidos la cuenta se bloquea 15 min (429)', `429 vistos: ${bloqueado}`);
  }

  // ───────────────────────── 4. Inyección SQL ─────────────────────────
  console.log('\n4. Inyección SQL');
  // En el usuario del login.
  for (const ataque of ["' OR '1'='1", "admin@demo.tractotag.test'--", "'; DROP TABLE tt.usuarios;--"]) {
    const r = await pedir('POST', '/v1/auth/login', { cuerpo: { usuario: ataque, clave: 'x' } });
    ok(r.status === 401 || r.status === 429, `el login no cae con  ${ataque.slice(0, 24)}`, `status ${r.status}`);
  }
  // La base sigue viva después de los intentos de DROP.
  ok((await pedir('GET', '/v1/vehiculos', { token: A.token_acceso })).status === 200, 'la tabla de usuarios sigue intacta tras los intentos de DROP');
  // En parámetros numéricos (cursor, límite de sync).
  for (const mal of ['1 OR 1=1', '1;SELECT 1', 'abc', '-5']) {
    const r = await pedir('GET', `/v1/sync/pull?cursor=${encodeURIComponent(mal)}&limite=10`, { token: tokB });
    ok(r.status === 400, `sync/pull rechaza un cursor inválido  ${mal}`, `status ${r.status}`);
  }
  // En la paginación de vehículos (es un cursor de placa, no debe romper ni filtrar).
  {
    const r = await pedir('GET', `/v1/vehiculos?pagina=${encodeURIComponent("' OR 1=1--")}`, { token: tokB });
    const crudo = JSON.stringify(r.json);
    ok(r.status < 500 && !crudo.includes('TDM101'), 'la paginación de vehículos no filtra datos ni rompe', `status ${r.status}`);
  }

  // ───────────────────────── 5. Permisos por rol ─────────────────────────
  console.log('\n5. Permisos por rol (escalada)');
  const cond = conductorA.token_acceso;
  ok((await pedir('POST', '/v1/vehiculos', { token: cond, cuerpo: { tipo: 'tractocamion', placa: 'ZZZ999' } })).status === 403, 'un conductor no registra vehículos');
  ok((await pedir('PATCH', `/v1/vehiculos/${vA.id}`, { token: cond, cuerpo: { marca: 'x' } })).status === 403, 'un conductor no edita la flota');
  if (invA.tarea) ok((await pedir('POST', `/v1/tareas/${invA.tarea.id}/asignar`, { token: cond, cuerpo: { usuario_id: invA.tecnico?.id } })).status === 403, 'un conductor no asigna tareas');
  ok((await pedir('GET', '/v1/usuarios', { token: cond })).status === 403, 'un conductor no lista los usuarios');
  ok((await pedir('POST', '/v1/catalogo/tipos-pieza', { token: cond, cuerpo: { codigo: 'X', nombre: 'x', sistema: 'motor', tipo_posicion: 'MOT' } })).status === 403, 'un conductor no toca el catálogo');
  // El jefe de taller (no administrador) tampoco crea usuarios ni toca el catálogo de empresa.
  ok((await pedir('POST', '/v1/usuarios', { token: A.token_acceso, cuerpo: { nombre: 'x', telefono: '3000009999', rol: 'tecnico', clave: 'clave-inicial-1' } })).status === 403, 'un jefe de empresa no crea usuarios (solo el administrador)');
  ok((await pedir('POST', '/v1/catalogo/tipos-pieza', { token: A.token_acceso, cuerpo: { codigo: 'X', nombre: 'x', sistema: 'motor', tipo_posicion: 'MOT' } })).status === 403, 'un jefe de empresa no edita el catálogo (solo el administrador)');

  // ───────────────────────── 6. Campos no permitidos y validación ─────────────────────────
  console.log('\n6. Asignación masiva y validación de entradas');
  // Intentar mover un vehículo de empresa o reescribir su id/km por el cuerpo.
  for (const campo of ['empresa_id', 'id', 'km_actual']) {
    const r = await pedir('PATCH', `/v1/vehiculos/${invA.vehiculo.id}`, { token: A.token_acceso, cuerpo: { [campo]: '00000000-0000-7000-8000-000000000002' } });
    ok(r.status === 400, `no se puede cambiar  ${campo}  por el cuerpo`, `status ${r.status}`);
  }
  // Un administrador de A no puede mover un vehículo a otra empresa aunque lo intente por un campo válido inexistente.
  // Kilometraje negativo o gigante.
  ok((await pedir('POST', `/v1/vehiculos/${invA.vehiculo.id}/km`, { token: adminA.token_acceso, cuerpo: { km: -1 } })).status === 400, 'no acepta kilometraje negativo');
  ok((await pedir('POST', `/v1/vehiculos/${invA.vehiculo.id}/km`, { token: adminA.token_acceso, cuerpo: { km: 9e18 } })).status === 400, 'no acepta kilometraje fuera de rango');
  // El cuerpo no es un objeto.
  ok((await pedir('POST', '/v1/vehiculos', { token: adminA.token_acceso, cuerpo: '[]', raw: true })).status === 400, 'rechaza un cuerpo que no es objeto');

  // ───────────────────────── 7. Fuga de información en errores ─────────────────────────
  const formulario = await pedir('POST', '/v1/auth/login', { cuerpo: `usuario=jefe%40demo.tractotag.test&clave=${CLAVE}`, raw: true, tipo: 'application/x-www-form-urlencoded' });
  ok(formulario.status === 415, 'solo se acepta JSON: un formulario web responde 415', `dio ${formulario.status}`);

  console.log('\n7. Los errores no filtran detalles internos');
  {
    const r = await pedir('GET', `/v1/vehiculos/no-es-un-uuid`, { token: A.token_acceso });
    const crudo = JSON.stringify(r.json || {});
    const limpio = !/(select|from tt\.|postgres|stack|at Object|node_modules|syntax error)/i.test(crudo);
    ok(limpio, 'un id inválido no filtra SQL ni rastros internos', crudo.slice(0, 80));
  }

  // ───────────────────────── 8. Archivos: las URL firmadas son obligatorias ─────────────────────────
  console.log('\n8. Archivos (fotos y reportes) solo con URL firmada por el servidor');
  const rutaA = `${A.usuario.empresa_id}/2026/12/00000000-0000-7000-8000-00000000f001.jpg`;
  // Sin firma.
  ok((await pedir('GET', `/v1/archivos/${rutaA}`)).status === 403, 'bajar un archivo sin firma se rechaza');
  // Con firma inventada.
  ok((await pedir('GET', `/v1/archivos/${rutaA}?vence=9999999999&usuario=x&max=0&firma=inventada`)).status === 403, 'una firma inventada se rechaza');
  // Travesía de rutas.
  ok((await pedir('GET', `/v1/archivos/${encodeURIComponent('../../etc/passwd')}?vence=9999999999&usuario=x&max=0&firma=x`)).status === 403, 'una ruta con ../ se rechaza');
  // Subir una foto con firma inventada (cuerpo JPEG válido, para que se llegue a comprobar la firma).
  {
    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0]).toString('binary');
    const r = await pedir('PUT', `/v1/archivos/${rutaA}?vence=9999999999&usuario=x&max=10&firma=inventada`, { cuerpo: jpeg, raw: true, tipo: 'image/jpeg' });
    ok(r.status === 403, 'subir un archivo con firma inventada se rechaza', `status ${r.status}`);
  }
  // Robustez: un cuerpo con un tipo de medio no soportado da 4xx, no 500 (ruta pública, sin token).
  {
    const r = await pedir('PUT', `/v1/archivos/${rutaA}?vence=1&usuario=x&max=1&firma=x`, { cuerpo: 'x=1', raw: true, tipo: 'application/x-www-form-urlencoded' });
    ok(r.status >= 400 && r.status < 500, 'un cuerpo con tipo de medio no soportado da 4xx, no 500', `status ${r.status}`);
  }

  console.log(`\n${fallas === 0 ? 'SEGURIDAD OK' : 'HAY HALLAZGOS'} — ${total - fallas}/${total} defensas aguantaron`);
  process.exit(fallas === 0 ? 0 : 1);
}

main().catch((e) => { console.error('Error corriendo el pentest:', e); process.exit(2); });
