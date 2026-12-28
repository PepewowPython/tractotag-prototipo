import { createHash } from 'node:crypto';
import { Controller, Get, Res } from '@nestjs/common';
import { Publico } from './sesion';

// Google Play pide poder borrar la cuenta sin tener la app (RF-42). Usa las mismas rutas que ella.
const ESTILO = `
body{font:16px/1.5 system-ui,sans-serif;color:#1b1f1d;margin:0 auto;max-width:34rem;padding:2rem 1.25rem}
label{display:block;font-weight:600;margin:1rem 0 .25rem}
input{box-sizing:border-box;width:100%;font:inherit;padding:.75rem;border:1px solid #6b736f;border-radius:.5rem}
button{font:inherit;font-weight:600;min-height:48px;padding:0 1.25rem;margin:1.25rem .5rem 0 0;border:1px solid #1b1f1d;border-radius:.5rem;background:#1b1f1d;color:#fff}
button.otra{background:#fff;color:#1b1f1d}
button:disabled{opacity:.5}
#mensaje{font-weight:600}
`;
const GUION = `
const $ = (id) => document.getElementById(id);
let token, alcance;
async function pedir(metodo, ruta, cuerpo) {
  let r;
  try {
    r = await fetch('/v1' + ruta, { method: metodo, body: cuerpo && JSON.stringify(cuerpo),
      headers: { ...(cuerpo ? { 'content-type': 'application/json' } : {}), ...(token ? { authorization: 'Bearer ' + token } : {}) } });
  } catch { throw new Error('No hay conexión con el servidor. Intente de nuevo.'); }
  const t = await r.text();
  const j = t ? JSON.parse(t) : null;
  if (!r.ok) throw new Error(j?.detail ?? 'No se pudo completar. Intente de nuevo.');
  return j;
}
function mostrar(paso) { for (const id of ['entrar', 'confirmar', 'listo']) $(id).hidden = id !== paso; }
async function hacer(boton, fn) {
  boton.disabled = true; $('mensaje').textContent = '';
  try { await fn(); } catch (e) { $('mensaje').textContent = e.message; }
  boton.disabled = false;
}
async function revisar() {
  const q = await pedir('GET', '/auth/borrado');
  alcance = q.alcance;
  $('que').textContent = alcance === 'persona'
    ? 'En ' + q.empresa + ' se borran su nombre, su contacto y su contraseña. Los trabajos que registró quedan en el historial de los vehículos, sin su nombre.'
    : 'Se borra la cuenta completa de ' + q.empresa + ', con todo el historial y las fotos. Vehículos: ' + q.vehiculos + '. Personas: ' + q.personas + '.'
      + (q.plan === 'empresa' ? ' Usted es el único administrador. Si no quiere borrar la empresa, nombre antes a otro desde la app.' : '');
  mostrar('confirmar');
}
$('entrar').addEventListener('submit', (e) => { e.preventDefault(); hacer($('seguir'), async () => {
  token = undefined;
  token = (await pedir('POST', '/auth/login', { usuario: $('usuario').value.trim(), clave: $('clave').value })).token_acceso;
  await revisar();
}); });
$('borrar').addEventListener('click', () => hacer($('borrar'), async () => {
  try { await pedir('POST', '/auth/borrado', { alcance, clave: $('clave').value }); }
  catch (e) { await revisar().catch(() => {}); throw e; }
  $('clave').value = ''; mostrar('listo');
}));
$('cancelar').addEventListener('click', () => hacer($('cancelar'), async () => {
  await pedir('POST', '/auth/logout').catch(() => {}); token = undefined; $('clave').value = ''; mostrar('entrar');
}));
`;
const PAGINA = `<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Borrar mi cuenta de Tractotag</title><style>${ESTILO}</style></head><body>
<h1>Borrar mi cuenta de Tractotag</h1>
<p>También puede hacerlo en la app: <strong>Perfil, Borrar mi cuenta</strong>. Si se registró con Google, hágalo desde la app.</p>
<form id="entrar"><p>Entre para ver qué se borraría. Todavía no se borra nada.</p>
<label for="usuario">Correo o teléfono</label><input id="usuario" autocomplete="username" required maxlength="200">
<label for="clave">Contraseña</label><input id="clave" type="password" autocomplete="current-password" required maxlength="200">
<button id="seguir">Continuar</button></form>
<section id="confirmar" hidden><h2>Qué se borra</h2><p id="que"></p><p><strong>Es inmediato y no se puede deshacer.</strong></p>
<button id="borrar" type="button">Borrar para siempre</button><button id="cancelar" type="button" class="otra">Cancelar</button></section>
<section id="listo" hidden><h2>Su cuenta se borró</h2><p>Si tiene la app en el celular, desinstálela para quitar la copia que guarda.</p></section>
<p id="mensaje" role="alert"></p>
<p>Qué datos se guardan y cuánto se conservan: <a href="/privacidad">política de datos</a>.</p>
<noscript><p>Esta página necesita JavaScript.</p></noscript>
<script>${GUION}</script></body></html>`;
const huella = (s: string) => `'sha256-${createHash('sha256').update(s).digest('base64')}'`;
const POLITICA = `default-src 'none'; script-src ${huella(GUION)}; style-src ${huella(ESTILO)}; connect-src 'self'; form-action 'none'; base-uri 'none'; frame-ancestors 'none'`;

@Controller('borrar-cuenta')
export class PaginaBorrarController {
  @Publico()
  @Get()
  pagina(@Res() res: any) {
    res.header('content-type', 'text/html; charset=utf-8').header('content-security-policy', POLITICA)
      .header('x-content-type-options', 'nosniff').header('referrer-policy', 'no-referrer').send(PAGINA);
  }
}
