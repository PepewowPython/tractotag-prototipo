import { Body, ConflictException, Controller, ForbiddenException, Get, HttpCode, NotFoundException, Param, Post } from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { exigirRol } from '../comun/roles';
import { entero, esObjeto, uuid } from '../comun/validar';
import { DbService } from '../db/db.service';
import { AlmacenService } from './almacen.service';

const MAX_BYTES = 1024 * 1024;

// Fotos (RF-12). Primero se sincroniza la fila de tt.fotos (junto con su intervención o novedad, RN-08) y
// después se sube el archivo, cuando haya buena señal. El servidor marca `subida` al recibirlo.
@Controller('fotos')
export class FotosController {
  constructor(private readonly db: DbService, private readonly almacen: AlmacenService) {}

  @Post('subida')
  @HttpCode(200)
  async subida(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['conductor', 'tecnico', 'jefe_taller', 'administrador']);
    const b = esObjeto(body) ? body : {};
    const fotoId = uuid(b.foto_id, 'foto_id');
    const bytes = entero(b.bytes, 'bytes', 1, MAX_BYTES);
    const ruta = await this.db.escribir(sesion, async (c) => {
      const f = (await c.query(
        `SELECT f.subida, coalesce(i.realizado_por, n.reportado_por) AS autor,
                f.empresa_id || '/' || to_char(f.creado_en AT TIME ZONE 'UTC', 'YYYY/MM') || '/' || f.id || '.jpg' AS ruta
         FROM tt.fotos f LEFT JOIN tt.intervenciones i ON i.id = f.intervencion_id
         LEFT JOIN tt.novedades n ON n.id = f.novedad_id WHERE f.id = $1`,
        [fotoId],
      )).rows[0];
      if (!f) throw new NotFoundException('Sincronice primero el registro de la foto y vuelva a pedir la URL');
      // Solo el jefe y el administrador suben fotos de registros de otros.
      if (!['jefe_taller', 'administrador'].includes(sesion.rol) && f.autor !== sesion.usuarioId) {
        throw new ForbiddenException('Solo puede subir fotos de sus propios registros');
      }
      if (f.subida) throw new ConflictException('Esta foto ya se subió');
      // La ruta que escribió el celular no se usa: la decide el servidor.
      await c.query('UPDATE tt.fotos SET ruta = $2 WHERE id = $1 AND ruta <> $2', [fotoId, f.ruta]);
      return f.ruta as string;
    });
    return { ...this.almacen.url('PUT', ruta, sesion.usuarioId, bytes), metodo: 'PUT', ruta };
  }

  @Get(':id/url')
  async ver(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['conductor', 'tecnico', 'jefe_taller', 'administrador']);
    const fotoId = uuid(id, 'id');
    const f = await this.db.enSesion(sesion, async (c) => (await c.query(
      `SELECT f.ruta, f.subida FROM tt.fotos f
       LEFT JOIN tt.intervenciones i ON i.id = f.intervencion_id LEFT JOIN tt.novedades n ON n.id = f.novedad_id
       WHERE f.id = $1 AND ($2::uuid IS NULL
         OR coalesce(i.vehiculo_id, n.vehiculo_id) IN (SELECT tt.vehiculos_de_conductor($2::uuid)))`,
      // Toda la flota solo para quien la ve completa; los demás, la de sus vehículos.
      [fotoId, ['tecnico', 'jefe_taller', 'administrador'].includes(sesion.rol) ? null : sesion.usuarioId],
    )).rows[0]);
    if (!f) throw new NotFoundException('La foto no existe');
    if (!f.subida) throw new NotFoundException('La foto todavía no se ha subido desde el celular');
    return this.almacen.url('GET', f.ruta, sesion.usuarioId);
  }
}
