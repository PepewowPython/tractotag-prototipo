import { BadRequestException, Body, Controller, ForbiddenException, HttpCode, Param, Put } from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { opcional } from '../comun/crud';
import { esObjeto, texto, uuid } from '../comun/validar';
import { DbService } from '../db/db.service';

// El celular ya quedó registrado al iniciar sesión; aquí informa su versión y su token de avisos.
@Controller('dispositivos')
export class DispositivosController {
  constructor(private readonly db: DbService) {}

  @Put(':id')
  @HttpCode(204)
  async registrar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    const dispositivoId = uuid(id, 'id');
    if (sesion.dispositivoId !== dispositivoId) throw new ForbiddenException('Solo puede actualizar el celular de esta sesión');
    const b = esObjeto(body) ? body : {};
    const plataforma = opcional(b.plataforma, (x) => texto(x, 'plataforma', 10));
    if (plataforma && !['android', 'ios'].includes(plataforma)) throw new BadRequestException('plataforma debe ser android o ios');
    await this.db.escribir(sesion, (c) => c.query(
      `UPDATE tt.dispositivos SET token_push = coalesce($2, token_push), plataforma = coalesce($3, plataforma),
              version_app = coalesce($4, version_app), ultimo_contacto = now() WHERE id = $1`,
      [dispositivoId, opcional(b.token_push, (x) => texto(x, 'token_push', 4096)), plataforma,
       opcional(b.version_app, (x) => texto(x, 'version_app', 40))],
    ));
  }
}
