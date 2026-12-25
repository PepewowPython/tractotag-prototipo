import { ArgumentsHost, Catch, ExceptionFilter, HttpException, Logger } from '@nestjs/common';

// Respuestas de error con el formato del contrato (RFC 9457, application/problem+json).
// Los errores que lanza PostgreSQL con códigos TTxxx (migración 20261130000003) se traducen a HTTP.
const CODIGOS_PG: Record<string, number> = {
  TT400: 400, TT401: 401, TT402: 402, TT403: 403, TT409: 409, TT410: 410, TT413: 413,
  '22P02': 400, // texto que no es un UUID, número, etc.
  '40P01': 503, // bloqueo mutuo: la app reintenta (push es idempotente)
  '40001': 503,
};

const TITULOS: Record<number, string> = {
  400: 'Solicitud inválida', 401: 'No autorizado', 402: 'Pago pendiente', 403: 'Prohibido', 404: 'No encontrado',
  409: 'Conflicto', 410: 'Hace falta una carga inicial', 413: 'Solicitud demasiado grande', 415: 'Tipo de medio no soportado', 429: 'Demasiadas solicitudes', 500: 'Error interno',
  503: 'Reintentar',
};

@Catch()
export class ErroresFilter implements ExceptionFilter {
  private readonly log = new Logger('Errores');

  catch(error: any, host: ArgumentsHost) {
    const res = host.switchToHttp().getResponse();
    let status = 500;
    let detail: string | undefined;

    if (error instanceof HttpException) {
      status = error.getStatus();
      const r = error.getResponse();
      detail = typeof r === 'string' ? r : Array.isArray((r as any).message) ? (r as any).message.join('; ') : (r as any).message;
    } else if (typeof error?.code === 'string' && CODIGOS_PG[error.code]) {
      status = CODIGOS_PG[error.code];
      detail = error.message;
    } else if (typeof error?.statusCode === 'number' && error.statusCode >= 400 && error.statusCode < 500) {
      // Errores propios de Fastify (tipo de medio no soportado, Content-Length que no cuadra, cuerpo
      // demasiado grande): llevan su propio código 4xx y un mensaje genérico, no un 500.
      status = error.statusCode;
      detail = error.message;
    } else {
      this.log.error(error?.stack ?? String(error));
      detail = undefined; // no filtrar detalles internos
    }

    res
      .status(status)
      .header('content-type', 'application/problem+json')
      .send({ type: 'about:blank', title: TITULOS[status] ?? 'Error', status, detail });
  }
}
