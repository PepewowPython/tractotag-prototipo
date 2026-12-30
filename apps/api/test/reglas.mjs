// Reglas de kilometraje y de rechazos contra la API corriendo (RF-03 en línea, RN-08 en el mismo lote).
// Sin dependencias: solo Node 20+.  Uso:  API_URL=http://127.0.0.1:3000 node test/reglas.mjs
// Requiere la base con las semillas ficticias (make db).

import { randomUUID } from 'node:crypto';

const API = (process.env.API_URL ?? 'http://127.0.0.1:3000').replace(/\/$/, '');
const CLAVE = process.env.CLAVE_DEV ?? 'tractotag-dev';
const EMPRESA_A = '00000000-0000-7000-8000-000000000001';
const TECNICO_A = '00000000-0000-7000-8000-000000000102';
const TRACTO_A = '00000000-0000-7000-8000-000000001001';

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
  return { token: r.json.token_acceso, dispositivo };
}

const tecnico = await login('tecnico@demo.tractotag.test');

console.log('Kilometraje en línea (RF-03)');
const menor = await llamar('POST', `/v1/vehiculos/${TRACTO_A}/km`, { token: tecnico.token, cuerpo: { km: 1 } });
ok(menor.status === 409, 'un km menor al vigente se rechaza en línea (409)');
ok(JSON.stringify(menor.json).includes('vigente'), 'el rechazo explica el kilometraje vigente');
const sube = await llamar('POST', `/v1/vehiculos/${TRACTO_A}/km`, { token: tecnico.token, cuerpo: { km: 999999 } });
ok(sube.status === 200 && sube.json.km_actual === 999999, 'un km mayor se acepta y queda como vigente');
const inexistente = await llamar('POST', `/v1/vehiculos/${randomUUID()}/km`, { token: tecnico.token, cuerpo: { km: 1000000 } });
ok(inexistente.status === 404, 'un vehículo inexistente responde 404');

console.log('Horas de motor en línea (RF-13)');
const conHoras = await llamar('POST', `/v1/vehiculos/${TRACTO_A}/km`, { token: tecnico.token, cuerpo: { km: 999999, horas: 5000 } });
ok(conHoras.status === 200 && conHoras.json.horas_actual === 5000, 'la lectura acepta las horas de motor');
const menosHoras = await llamar('POST', `/v1/vehiculos/${TRACTO_A}/km`, { token: tecnico.token, cuerpo: { km: 999999, horas: 4999 } });
ok(menosHoras.status === 409, 'unas horas menores a las vigentes se rechazan en línea (409)');
const sinHoras = await llamar('POST', `/v1/vehiculos/${TRACTO_A}/km`, { token: tecnico.token, cuerpo: { km: 999999 } });
ok(sinHoras.status === 200 && sinHoras.json.horas_actual === 5000, 'una lectura sin horas conserva las vigentes');

console.log('Rechazo con foto y observación en el mismo lote (RN-08)');
const push = (cambios) => llamar('POST', '/v1/sync/push', {
  token: tecnico.token,
  cuerpo: { lote_id: randomUUID(), dispositivo_id: tecnico.dispositivo, cambios },
});
const ahora = new Date().toISOString();
const intervencion = (id, observaciones) => ({
  tabla: 'intervenciones', operacion: 'insert', id, hecho_en: ahora,
  datos: {
    vehiculo_id: TRACTO_A, tipo: 'inspeccion', km: 999999, realizado_en: ahora,
    realizado_por: TECNICO_A, resultado: 'rechazado', ...(observaciones ? { observaciones } : {}),
  },
});
const foto = (intervencionId) => ({
  tabla: 'fotos', operacion: 'insert', id: randomUUID(), hecho_en: ahora,
  datos: { intervencion_id: intervencionId, ruta: `${EMPRESA_A}/2026/12/${randomUUID()}.jpg`, bytes: 1000, tomada_en: ahora },
});
const regla08 = (r) => (r.json.rechazados ?? []).filter((x) => x.regla === 'RN-08').length;

const idCon = randomUUID();
const conFoto = await push([intervencion(idCon, 'Fuga de aceite (dato ficticio)'), foto(idCon)]);
ok(conFoto.json.aplicados === 2 && regla08(conFoto) === 0, 'rechazado con observación y foto en el mismo lote se aplica');

const idSinFoto = randomUUID();
const sinFoto = await push([intervencion(idSinFoto, 'Fuga de aceite (dato ficticio)')]);
ok(regla08(sinFoto) === 1, 'rechazado sin foto en el lote se rechaza con RN-08');

const idSinObs = randomUUID();
const sinObs = await push([intervencion(idSinObs), foto(idSinObs)]);
ok(regla08(sinObs) === 1, 'rechazado sin observación se rechaza con RN-08');

const idOtroLote = randomUUID();
const primero = await push([intervencion(idOtroLote, 'Fuga de aceite (dato ficticio)')]);
const despues = await push([foto(idOtroLote)]);
ok(regla08(primero) === 1 && despues.json.aplicados === 0,
   'una foto en un lote posterior no salva la intervención rechazada');

console.log('Tiempo de registro (RNF-03)');
const conTiempo = (segundos) => {
  const c = intervencion(randomUUID());
  return { ...c, datos: { ...c.datos, resultado: 'aprobado', segundos_registro: segundos } };
};
const medida = conTiempo(95);
const tiempo = await push([medida, conTiempo(-1)]);
ok(tiempo.json.aplicados === 1 && tiempo.json.rechazados.length === 1, 'acepta los segundos que tardó el registro, y no un tiempo negativo');
const intervenciones = [];
for (let cursor = 0, mas = true; mas;) {
  const r = (await llamar('GET', `/v1/sync/pull?cursor=${cursor}&limite=2000`, { token: tecnico.token })).json;
  intervenciones.push(...(r.cambios?.intervenciones ?? []));
  cursor = r.siguiente_cursor;
  mas = r.hay_mas;
}
ok(intervenciones.find((x) => x.id === medida.id)?.segundos_registro === 95, 'el tiempo baja en la descarga');

console.log(fallas === 0 ? '\nREGLAS OK' : `\n${fallas} prueba(s) fallaron`);
process.exit(fallas === 0 ? 0 : 1);
