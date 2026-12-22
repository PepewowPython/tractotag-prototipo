import { createPublicKey, JsonWebKey, KeyObject, verify } from 'node:crypto';
import { ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';

type LlaveGoogle = JsonWebKey & { kid?: string };

const parte = (s: string): any => JSON.parse(Buffer.from(s, 'base64url').toString('utf8'));

// Comprueba el token de identidad que Google le da a la app: https://developers.google.com/identity/gsi/web/guides/verify-google-id-token
export class VerificadorGoogle {
  private llaves = new Map<string, KeyObject>();
  private vencen = 0;
  private pedidas = 0;

  constructor(private readonly cliente: string, private readonly url: string) {}

  /** Correo y nombre, solo si Google responde por ellos. */
  async identidad(token: string): Promise<{ correo: string; nombre: string }> {
    const invalido = new UnauthorizedException('Google no confirmó su identidad. Intente de nuevo.');
    const partes = token.split('.');
    if (partes.length !== 3) throw invalido;
    let cabeza: any;
    let c: any;
    try {
      [cabeza, c] = [parte(partes[0]), parte(partes[1])];
    } catch {
      throw invalido;
    }
    // El algoritmo es fijo: no se le cree al token.
    if (cabeza?.alg !== 'RS256' || typeof cabeza.kid !== 'string') throw invalido;
    const llave = await this.llave(cabeza.kid);
    if (!llave || !verify('RSA-SHA256', Buffer.from(`${partes[0]}.${partes[1]}`), llave, Buffer.from(partes[2], 'base64url'))) throw invalido;
    const ahora = Date.now() / 1000;
    if (c.aud !== this.cliente || !['accounts.google.com', 'https://accounts.google.com'].includes(c.iss)) throw invalido;
    if (typeof c.exp !== 'number' || c.exp < ahora - 30 || (typeof c.iat === 'number' && c.iat > ahora + 300)) throw invalido;
    if (typeof c.email !== 'string' || c.email_verified !== true) throw invalido;
    const dominio = c.email.toLowerCase().split('@').at(-1);
    // De otros correos Google solo sabe que alguna vez se verificaron: hoy pueden ser de otra persona.
    if (dominio !== 'gmail.com' && !(typeof c.hd === 'string' && c.hd.toLowerCase() === dominio)) {
      throw new UnauthorizedException('Use una cuenta de Gmail o de Google Workspace, o entre con su contraseña.');
    }
    const nombre = typeof c.name === 'string' && c.name.trim() ? c.name.trim().slice(0, 120) : c.email.split('@')[0];
    return { correo: c.email.toLowerCase(), nombre };
  }

  private async llave(kid: string): Promise<KeyObject | undefined> {
    const ahora = Date.now();
    // Una llave desconocida obliga a mirar otra vez, pero como mucho una vez por minuto.
    if ((this.vencen <= ahora || !this.llaves.has(kid)) && this.pedidas <= ahora - 60_000) {
      try {
        const r = await fetch(this.url, { signal: AbortSignal.timeout(5000) });
        if (!r.ok) throw new Error(String(r.status));
        const { keys } = (await r.json()) as { keys: LlaveGoogle[] };
        this.llaves = new Map(keys.filter((k) => k.kid && k.kty === 'RSA').map((k) => [k.kid!, createPublicKey({ key: k, format: 'jwk' })]));
        const dura = Number(/max-age=(\d+)/.exec(r.headers.get('cache-control') ?? '')?.[1] ?? 3600);
        this.vencen = ahora + dura * 1000;
        this.pedidas = ahora;
      } catch {
        if (this.vencen <= ahora) throw new ServiceUnavailableException('No se pudo consultar a Google. Entre con su contraseña o intente en un momento.');
      }
    }
    return this.llaves.get(kid);
  }
}
