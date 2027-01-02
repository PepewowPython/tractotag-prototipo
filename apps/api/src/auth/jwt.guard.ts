import { CanActivate, ExecutionContext, ForbiddenException, Injectable, UnauthorizedException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { ContenidoToken, ES_PUBLICO, PARA_EXTERNO, ROLES_DE_LA_EMPRESA } from './sesion';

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
    // Lista de roles permitidos: el externo solo usa las rutas de su trabajo, y un rol desconocido no entra.
    const externo = c.rol === 'externo' && this.reflector.getAllAndOverride<boolean>(PARA_EXTERNO, [ctx.getHandler(), ctx.getClass()]);
    if (!ROLES_DE_LA_EMPRESA.includes(c.rol) && !externo) throw new ForbiddenException('Su cuenta no puede usar esta parte de Tractotag');

    req.sesion = { usuarioId: c.sub, empresaId: c.emp, rol: c.rol, dispositivoId: c.dis };
    return true;
  }
}
