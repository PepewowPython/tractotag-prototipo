import { createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';

export type Rol = 'conductor' | 'tecnico' | 'jefe_taller' | 'administrador';

// Lo que sabemos de quien llama, sacado del token de acceso ya verificado.
export interface Sesion {
  usuarioId: string;
  empresaId: string;
  rol: Rol;
  dispositivoId: string | null;
}

// Contenido de los JWT. typ separa el token de acceso del de renovación.
export interface ContenidoToken {
  sub: string;
  emp: string;
  rol: Rol;
  dis: string | null;
  typ: 'acceso' | 'refresh' | 'conector' | 'conector-refresh' | 'conector-codigo'; // los de conector son del Claude del usuario (ADR 027)
  jti?: string; // solo en el de renovación: su fila en tt.refresh_tokens
}

export const ES_PUBLICO = 'tt:publico';
export const Publico = () => SetMetadata(ES_PUBLICO, true);

export const SesionActual = createParamDecorator((_: unknown, ctx: ExecutionContext): Sesion => {
  return ctx.switchToHttp().getRequest().sesion;
});
