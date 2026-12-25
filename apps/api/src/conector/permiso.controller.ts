import { createHash } from 'node:crypto';
import { BadRequestException, Body, Controller, Get, HttpCode, HttpException, Ip, Post, Query, Res } from '@nestjs/common';
import { Publico } from '../auth/sesion';
import { esObjeto, texto } from '../comun/validar';
import { ConectorService } from './conector.service';

const PRM = '.well-known/oauth-protected-resource';
const AS = '.well-known/oauth-authorization-server';
// Van sin /v1: el estándar fija las .well-known, y /mcp es la dirección que la persona escribe en Claude.
export const RUTAS_CONECTOR = ['mcp', 'conectar', 'conectar/entrar', 'conectar/registro', 'conectar/token', PRM, `${PRM}/mcp`, AS];

const ESTILO = `body{font:1rem/1.5 system-ui,sans-serif;max-width:34rem;margin:0 auto;padding:1.5rem;color:#1b1f1d;background:#fff}
h1{font-size:1.5rem}label{display:block;margin:1rem 0 .25rem;font-weight:600}
input{width:100%;box-sizing:border-box;font:inherit;padding:.75rem;border:1px solid #6b736f;border-radius:.5rem}
button{font:inherit;font-weight:600;width:100%;min-height:3rem;margin-top:1rem;border:1px solid #1b1f1d;border-radius:.5rem;background:#1b1f1d;color:#fff}
button.otra{background:#fff;color:#1b1f1d}button:disabled{opacity:.5}#mensaje{font-weight:600}`;
const GUION = `
const $ = (id) => document.getElementById(id);
const q = Object.fromEntries(new URLSearchParams(location.search));
async function enviar(datos) {
  for (const b of document.querySelectorAll('button')) b.disabled = true;
  $('mensaje').textContent = '';
  try {
    const r = await fetch('/conectar/entrar', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ...q, ...datos }) });
    const j = await r.json();
    if (!r.ok) throw new Error(j.detail || 'No se pudo completar. Intente de nuevo.');
    $('clave').value = '';
    $('mensaje').textContent = 'Listo. Volviendo a Claude…';
    location.assign(j.volver);
  } catch (e) {
    $('mensaje').textContent = e instanceof TypeError ? 'No hay conexión con el servidor. Intente de nuevo.' : e.message;
    for (const b of document.querySelectorAll('button')) b.disabled = false;
  }
}
$('entrar').addEventListener('submit', (e) => { e.preventDefault(); enviar({ usuario: $('usuario').value.trim(), clave: $('clave').value }); });
$('cancelar').addEventListener('click', () => enviar({ cancelar: true }));
`;
const cabeza = `<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Conectar Claude con Tractotag</title><style>${ESTILO}</style></head><body>`;
const pagina = (destino: string) => `${cabeza}
<h1>Conectar Claude con Tractotag</h1>
<p>Lo pide <strong>${destino}</strong>. Si no fue usted, cierre esta página.</p>
<p>Claude podrá, en su nombre:</p>
<ul><li>Ver el nombre de su empresa, su plan y la lista de vehículos.</li><li>Registrar vehículos. Cada vehículo activo cuenta para lo que paga.</li></ul>
<p>No podrá editar ni borrar, ni ver conductores, costos o trabajos. Para quitar el permiso, quite el conector en Claude o cambie su contraseña de Tractotag.</p>
<form id="entrar">
<label for="usuario">Correo o teléfono de Tractotag</label><input id="usuario" autocomplete="username" required maxlength="200">
<label for="clave">Contraseña de Tractotag</label><input id="clave" type="password" autocomplete="current-password" required maxlength="200">
<button>Entrar y permitir</button><button id="cancelar" type="button" class="otra">Cancelar</button></form>
<p id="mensaje" role="alert"></p><noscript><p>Esta página necesita JavaScript.</p></noscript>
<script>${GUION}</script></body></html>`;
const ERROR = `${cabeza}<h1>No se puede conectar</h1><p>La solicitud no es válida o no viene de Claude. Vuelva a agregar el conector desde Claude.</p></body></html>`;
const huella = (s: string) => `'sha256-${createHash('sha256').update(s).digest('base64')}'`;
const POLITICA = `default-src 'none'; script-src ${huella(GUION)}; style-src ${huella(ESTILO)}; connect-src 'self'; form-action 'none'; base-uri 'none'; frame-ancestors 'none'`;

@Publico()
@Controller()
export class PermisoController {
  constructor(private readonly conector: ConectorService) {}

  @Get([PRM, `${PRM}/mcp`])
  recurso() {
    return { resource: this.conector.recurso, authorization_servers: [this.emisor], scopes_supported: ['flota'], bearer_methods_supported: ['header'],
      resource_name: 'Tractotag' };
  }

  @Get(AS)
  servidor() {
    return {
      issuer: this.emisor,
      authorization_endpoint: `${this.emisor}/conectar`,
      token_endpoint: `${this.emisor}/conectar/token`,
      registration_endpoint: `${this.emisor}/conectar/registro`,
      scopes_supported: ['flota', 'offline_access'],
      response_types_supported: ['code'],
      grant_types_supported: ['authorization_code', 'refresh_token'],
      token_endpoint_auth_methods_supported: ['none'],
      code_challenge_methods_supported: ['S256'],
      authorization_response_iss_parameter_supported: true,
    };
  }

  @Post('conectar/registro')
  registro(@Body() body: unknown, @Res() res: any) {
    const b = esObjeto(body) ? body : {};
    const id = this.conector.registrarCliente(b.redirect_uris);
    res.header('cache-control', 'no-store');
    if (!id) return res.status(400).send({ error: 'invalid_redirect_uri', error_description: 'Solo se admite volver a claude.ai o a este mismo computador' });
    return res.status(201).send({
      client_id: id, redirect_uris: b.redirect_uris, token_endpoint_auth_method: 'none', response_types: ['code'],
      grant_types: ['authorization_code', 'refresh_token'], ...(typeof b.client_name === 'string' ? { client_name: b.client_name.slice(0, 100) } : {}),
    });
  }

  @Get('conectar')
  async pagina(@Query() q: Record<string, unknown>, @Res() res: any) {
    res.header('content-type', 'text/html; charset=utf-8').header('content-security-policy', POLITICA).header('cache-control', 'no-store')
      .header('x-content-type-options', 'nosniff').header('referrer-policy', 'no-referrer');
    try {
      const p = await this.conector.peticion(q);
      return res.send(pagina(p.redirect_uri.startsWith('https:') ? 'Claude (claude.ai)' : 'un programa de este computador, como Claude Code'));
    } catch (e) {
      if (!(e instanceof HttpException)) throw e;
      return res.status(400).send(ERROR);
    }
  }

  @Post('conectar/entrar')
  @HttpCode(200)
  async entrar(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    const p = await this.conector.peticion(b);
    if (b.cancelar === true) return { volver: this.conector.volver(p.redirect_uri, { error: 'access_denied', state: b.state }) };
    if (typeof b.clave !== 'string' || b.clave.length === 0 || b.clave.length > 200) throw new BadRequestException('Escriba su contraseña');
    return { volver: await this.conector.permitir(p, texto(b.usuario, 'usuario'), b.clave, ip, b.state) };
  }

  @Post('conectar/token')
  async token(@Body() body: unknown, @Res() res: any) {
    res.header('cache-control', 'no-store');
    const f = body instanceof URLSearchParams ? body : new URLSearchParams();
    if (!['authorization_code', 'refresh_token'].includes(f.get('grant_type') ?? '')) return res.status(400).send({ error: 'unsupported_grant_type' });
    const t = await this.conector.canjear(f);
    return t ? res.status(200).send(t) : res.status(400).send({ error: 'invalid_grant', error_description: 'El permiso terminó. Vuelva a conectar Tractotag.' });
  }

  private get emisor() {
    return this.conector.recurso.slice(0, -'/mcp'.length);
  }
}
