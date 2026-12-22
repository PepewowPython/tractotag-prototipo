import { BadRequestException, Body, Controller, Get, HttpCode, NotFoundException, Param, Post } from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { AlmacenService } from '../archivos/almacen.service';
import { fecha, opcional } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { esObjeto, uuid } from '../comun/validar';
import { DbService } from '../db/db.service';
import { ReportesService, rutaReporte } from './reportes.service';

// Historial de un vehículo en PDF o Excel (RF-21). Solo jefe y administrador.
@Controller('reportes')
export class ReportesController {
  constructor(
    private readonly db: DbService, private readonly reportes: ReportesService, private readonly almacen: AlmacenService,
  ) {}

  @Post('vehiculo/:id')
  @HttpCode(202)
  async pedir(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const vehiculoId = uuid(id, 'id');
    const b = esObjeto(body) ? body : {};
    if (b.formato !== 'pdf' && b.formato !== 'xlsx') throw new BadRequestException('formato debe ser pdf o xlsx');
    const [desde, hasta] = [opcional(b.desde, (x) => fecha(x, 'desde')), opcional(b.hasta, (x) => fecha(x, 'hasta'))];
    if (desde && hasta && desde > hasta) throw new BadRequestException('desde no puede ser posterior a hasta');
    const trabajo = await this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `INSERT INTO tt.reportes (empresa_id, vehiculo_id, formato, desde, hasta, incluir_fotos, pedido_por)
         SELECT empresa_id, id, $2, $3, $4, $5, $6 FROM tt.vehiculos WHERE id = $1 RETURNING id`,
        [vehiculoId, b.formato, desde, hasta, b.incluir_fotos === true, sesion.usuarioId],
      );
      if (r.rowCount === 0) throw new NotFoundException('El vehículo no existe en su empresa');
      return r.rows[0].id as string;
    });
    this.reportes.encolar(sesion, trabajo);
    return { trabajo_id: trabajo };
  }

  @Get('trabajos/:id')
  async estado(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const r = await this.db.enSesion(sesion, async (c) => {
      // La cola vive en memoria: si el servidor se reinició a mitad de camino, el trabajo no va a terminar.
      await c.query(
        `UPDATE tt.reportes SET estado = 'fallido', terminado_en = now()
         WHERE id = $1 AND estado IN ('en_cola', 'procesando') AND creado_en < now() - interval '10 minutes'`, [uuid(id, 'id')]);
      return (await c.query('SELECT id, empresa_id, formato, estado FROM tt.reportes WHERE id = $1', [id])).rows[0];
    });
    if (!r) throw new NotFoundException('El reporte no existe');
    return { estado: r.estado, url: r.estado === 'listo' ? this.almacen.url('GET', rutaReporte(r), sesion.usuarioId).url : null };
  }
}
