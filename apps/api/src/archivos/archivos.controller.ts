import { BadRequestException, Body, ConflictException, Controller, Get, HttpCode, NotFoundException, Param, Put, Query, Res } from '@nestjs/common';
import { Publico, Sesion } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { AlmacenService } from './almacen.service';

const TIPOS: Record<string, string> = {
  jpg: 'image/jpeg',
  pdf: 'application/pdf',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

// Destino de las URL firmadas. No pide token de acceso: la firma ya dice quién, qué archivo y hasta cuándo.
@Controller('archivos')
export class ArchivosController {
  constructor(private readonly almacen: AlmacenService, private readonly db: DbService) {}

  @Publico()
  @Put('*')
  @HttpCode(204)
  async subir(@Param('*') ruta: string, @Query() q: Record<string, string>, @Body() datos: unknown) {
    const max = Number(q.max);
    this.almacen.comprobar({ metodo: 'PUT', ruta, vence: Number(q.vence), usuario: String(q.usuario), max }, String(q.firma));
    if (!Buffer.isBuffer(datos)) throw new BadRequestException('Envíe la foto como image/jpeg');
    if (datos.length > max) throw new BadRequestException(`La foto pesa más de lo anunciado (${max} bytes)`);
    if (!(datos[0] === 0xff && datos[1] === 0xd8 && datos[2] === 0xff)) throw new BadRequestException('El archivo no es una foto JPEG');

    const [empresaId, carpeta] = ruta.split('/');
    const fotoId = ruta.split('/').pop()!.replace('.jpg', '');
    const sesion: Sesion = { usuarioId: String(q.usuario), empresaId, rol: 'conductor', dispositivoId: null };
    // Las del mecánico externo (CAM-30) van en su propia tabla: no se sincronizan.
    const tabla = carpeta === 'externos' ? 'tt.fotos_externas' : 'tt.fotos';
    await this.db.escribir(sesion, async (c) => {
      const f = (await c.query(`SELECT subida FROM ${tabla} WHERE id = $1 AND ruta = $2 FOR UPDATE`, [fotoId, ruta])).rows[0];
      if (!f) throw new NotFoundException('La foto no existe');
      // Una foto es evidencia: no se reemplaza.
      if (f.subida) throw new ConflictException('Esta foto ya se subió');
      await this.almacen.guardar(ruta, datos);
      await c.query(`UPDATE ${tabla} SET subida = true, bytes = $2 WHERE id = $1`, [fotoId, datos.length]);
    });
  }

  @Publico()
  @Get('*')
  async bajar(@Param('*') ruta: string, @Query() q: Record<string, string>, @Res() res: any) {
    this.almacen.comprobar({ metodo: 'GET', ruta, vence: Number(q.vence), usuario: String(q.usuario), max: Number(q.max) }, String(q.firma));
    const datos = await this.almacen.leer(ruta);
    if (!datos) throw new NotFoundException('El archivo no existe');
    res.header('content-type', TIPOS[ruta.split('.').pop()!])
      .header('cache-control', 'private, max-age=600')
      .header('x-content-type-options', 'nosniff')
      .send(datos);
  }
}
