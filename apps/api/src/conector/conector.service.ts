import { createHash, timingSafeEqual } from 'node:crypto';
import { BadRequestException, Inject, Injectable, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { AuthService } from '../auth/auth.service';
import { ContenidoToken, Sesion } from '../auth/sesion';
import { CONFIG, Config } from '../config';

// Permiso para el Claude del usuario (RF-45, ADR 027): OAuth 2.1 con PKCE. No guarda clientes ni códigos: van firmados. Lo único
// que queda en la base es la sesión, junto a las de la app (tt.refresh_tokens).

export interface Peticion {
  client_id: string;
  redirect_uri: string;
  code_challenge: string;
}
type Extra = { cli: string; ru?: string; cc?: string };

const CLAUDE = 'https://claude.ai/api/mcp/auth_callback';
const huella = (s: string) => createHash('sha256').update(s).digest('base64url');

// Un programa de este computador (Claude Code) espera en un puerto distinto cada vez: se compara sin el puerto.
function local(uri: string): string | null {
  const m = /^http:\/\/(localhost|127\.0\.0\.1)(?::\d{1,5})?(\/[A-Za-z0-9/_-]*)$/.exec(uri);
  return m && `${m[1]}${m[2]}`;
}
const admitida = (uri: unknown): uri is string => typeof uri === 'string' && uri.length <= 300 && (uri === CLAUDE || local(uri) !== null);

@Injectable()
export class ConectorService {
  readonly recurso: string;

  constructor(private readonly jwt: JwtService, private readonly auth: AuthService, @Inject(CONFIG) private readonly config: Config) {
    this.recurso = `${config.urlPublica}/mcp`;
  }

  registrarCliente(redirecciones: unknown) {
    if (!Array.isArray(redirecciones) || redirecciones.length === 0 || redirecciones.length > 5 || !redirecciones.every(admitida)) return null;
    return this.jwt.sign({ typ: 'cliente', ru: redirecciones });
  }

  // Comprueba quién pide el permiso y a dónde se vuelve. Sin esto no se muestra la página ni se redirige a nadie.
  async peticion(q: Record<string, unknown>): Promise<Peticion> {
    const { client_id, redirect_uri, code_challenge } = q;
    if (typeof client_id !== 'string' || !admitida(redirect_uri)) throw new BadRequestException('El programa que pide el permiso no es conocido');
    let c: { typ?: string; ru?: string[] };
    try {
      c = await this.jwt.verifyAsync(client_id);
    } catch {
      throw new BadRequestException('El programa que pide el permiso no es conocido');
    }
    const igual = (r: string) => r === redirect_uri || (local(r) !== null && local(r) === local(redirect_uri));
    if (c.typ !== 'cliente' || !c.ru?.some(igual)) throw new BadRequestException('El programa que pide el permiso no es conocido');
    if (q.response_type !== 'code' || q.code_challenge_method !== 'S256' || typeof code_challenge !== 'string' || !/^[\w-]{43}$/.test(code_challenge)
      || (q.resource !== undefined && q.resource !== this.recurso)) {
      throw new BadRequestException('La solicitud de permiso está incompleta. Vuelva a conectar desde Claude.');
    }
    return { client_id, redirect_uri, code_challenge };
  }

  async permitir(p: Peticion, usuario: string, clave: string, ip: string, state: unknown): Promise<string> {
    const { sesion, id } = await this.auth.abrirConector(usuario, clave, ip);
    const extra: Extra = { cli: huella(p.client_id), ru: p.redirect_uri, cc: p.code_challenge };
    const codigo = this.jwt.sign({ ...this.base(sesion), typ: 'conector-codigo', jti: id, ...extra }, { expiresIn: 120 });
    return this.volver(p.redirect_uri, { code: codigo, state });
  }

  volver(uri: string, datos: Record<string, unknown>): string {
    const u = new URL(uri);
    for (const [k, v] of Object.entries({ ...datos, iss: this.config.urlPublica })) if (typeof v === 'string') u.searchParams.set(k, v);
    return u.toString();
  }

  // null: no sirve. El código se usa una vez; si llega otra vez, se cierra la sesión que había abierto.
  async canjear(f: URLSearchParams) {
    const cliente = f.get('client_id') ?? '';
    const resource = f.get('resource');
    if (resource !== null && resource !== this.recurso) return null;
    if (f.get('grant_type') === 'authorization_code') {
      const c = await this.leer(f.get('code'), 'conector-codigo', cliente);
      if (!c || c.ru !== f.get('redirect_uri')) return null;
      const dado = Buffer.from(huella(f.get('code_verifier') ?? ''));
      const esperado = Buffer.from(c.cc ?? '');
      if (dado.length !== esperado.length || !timingSafeEqual(dado, esperado)) return null;
      return this.emitir(c, 0);
    }
    const c = await this.leer(f.get('refresh_token'), 'conector-refresh', cliente);
    return c && this.emitir(c, this.config.graciaRefreshSegundos);
  }

  async sesion(token: string | undefined): Promise<Sesion | null> {
    if (!token) return null;
    try {
      const c = await this.jwt.verifyAsync<ContenidoToken>(token, { audience: this.recurso });
      return c.typ === 'conector' ? { usuarioId: c.sub, empresaId: c.emp, rol: c.rol, dispositivoId: null } : null;
    } catch {
      return null;
    }
  }

  private async leer(token: string | null, typ: ContenidoToken['typ'], cliente: string): Promise<(ContenidoToken & Extra) | null> {
    try {
      const c = await this.jwt.verifyAsync<ContenidoToken & Extra>(token ?? '');
      return c.typ === typ && c.jti && c.cli === huella(cliente) ? c : null;
    } catch {
      return null;
    }
  }

  private async emitir(c: ContenidoToken & Extra, gracia: number) {
    let r;
    try {
      r = await this.auth.rotar(c, gracia);
    } catch (e) {
      if (e instanceof UnauthorizedException) return null;
      throw e;
    }
    const base = this.base(r.sesion);
    const segundos = this.config.minutosToken * 60;
    return {
      access_token: this.jwt.sign({ ...base, typ: 'conector' }, { expiresIn: segundos, audience: this.recurso }),
      token_type: 'Bearer',
      expires_in: segundos,
      refresh_token: this.jwt.sign({ ...base, typ: 'conector-refresh', jti: r.refresh, cli: c.cli }, { expiresIn: this.config.diasRefresh * 86400 }),
      scope: 'flota',
    };
  }

  private base(s: Sesion) {
    return { sub: s.usuarioId, emp: s.empresaId, rol: s.rol, dis: null };
  }
}
