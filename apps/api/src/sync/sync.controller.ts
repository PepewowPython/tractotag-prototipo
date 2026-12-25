import {
  BadRequestException, Body, Controller, ForbiddenException, Get, HttpCode, PayloadTooLargeException, Post, Query,
} from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { entero, esObjeto, uuid } from '../comun/validar';

const MAX_CAMBIOS = 500;

// /sync/push y /sync/pull según contracts/openapi.yaml. Toda la lógica está en PostgreSQL
// (tt.sync_push y tt.sync_pull, migración 20261130000003), que corre con RLS de la empresa del token.
@Controller('sync')
export class SyncController {
  constructor(private readonly db: DbService) {}

  @Post('push')
  @HttpCode(200)
  async push(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto PushRequest');
    const lote = {
      lote_id: uuid(body.lote_id, 'lote_id'),
      dispositivo_id: uuid(body.dispositivo_id, 'dispositivo_id'),
      cambios: body.cambios,
    };
    if (!Array.isArray(lote.cambios)) throw new BadRequestException('cambios debe ser una lista');
    if (lote.cambios.length > MAX_CAMBIOS) {
      throw new PayloadTooLargeException(`Máximo ${MAX_CAMBIOS} cambios por lote; dividirlo`);
    }
    if (!lote.cambios.every(esObjeto)) throw new BadRequestException('cada cambio debe ser un objeto');
    // El celular solo envía en nombre propio.
    if (sesion.dispositivoId && sesion.dispositivoId !== lote.dispositivo_id) {
      throw new ForbiddenException('dispositivo_id no coincide con el de la sesión');
    }

    return this.db.enSesion(sesion, async (c) => {
      // Con un pago atrasado se devuelve el lote entero: el celular lo guarda y lo envía cuando la cuenta esté al día.
      await this.db.exigirAlDia(c);
      const r = await c.query('SELECT tt.sync_push($1::jsonb) AS r', [JSON.stringify(lote)]);
      return r.rows[0].r;
    });
  }

  @Get('pull')
  async pull(@SesionActual() sesion: Sesion, @Query('cursor') cursor: string, @Query('limite') limite?: string) {
    const desde = entero(cursor, 'cursor', 0, Number.MAX_SAFE_INTEGER);
    const cuantos = entero(limite, 'limite', 1, 2000, 1000);
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query('SELECT tt.sync_pull($1::bigint, $2::int) AS r', [desde, cuantos]);
      return r.rows[0].r;
    });
  }
}
