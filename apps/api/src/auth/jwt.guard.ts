import { CanActivate, ExecutionContext, Injectable, UnauthorizedException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { ContenidoToken, ES_PUBLICO } from './sesion';

// Guardia global: toda ruta exige un token de acceso válido, salvo las marcadas con @Publico().
@Injectable()
export class JwtGuard implements CanActivate {
  constructor(private readonly jwt: JwtService, private readonly reflector: Reflector) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    if (this.reflector.getAllAndOverride<boolean>(ES_PUBLICO, [ctx.getHandler(), ctx.getClass()])) return true;

    const req = ctx.switchToHttp().getRequest();
    const [tipo, token] = String(req.headers.authorization ?? '').split(' ');
    if (tipo !== 'Bearer' || !token) throw new UnauthorizedException('Falta el token de acceso');

    let c: ContenidoToken;
    try {
      c = await this.jwt.verifyAsync<ContenidoToken>(token);
    } catch {
      throw new UnauthorizedException('Token inválido o vencido');
    }
    if (c.typ !== 'acceso') throw new UnauthorizedException('Se esperaba un token de acceso');

    req.sesion = { usuarioId: c.sub, empresaId: c.emp, rol: c.rol, dispositivoId: c.dis };
    return true;
  }
}
