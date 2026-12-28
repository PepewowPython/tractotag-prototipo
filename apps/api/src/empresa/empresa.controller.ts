import { BadRequestException, Body, Controller, Get, Inject, Patch, UnprocessableEntityException } from '@nestjs/common';
import { Publico, Sesion, SesionActual } from '../auth/sesion';
import { camposPermitidos } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { esObjeto } from '../comun/validar';
import { CONFIG, Config } from '../config';
import { DbService } from '../db/db.service';

@Controller()
export class EmpresaController {
  constructor(private readonly db: DbService, @Inject(CONFIG) private readonly config: Config) {}

  // RF-30: la app pregunta si hay una versión más nueva, y si puede ofrecer el registro (RF-40) y los códigos por correo (RF-46). Público, para poder avisar también a quien no puede entrar.
  @Publico()
  @Get('version')
  version() {
    return { ...this.config.app, registro_abierto: this.config.registroAbierto, correo: this.config.correo !== null };
  }

  // RF-29: el administrador decide si el desgaste de sus repuestos entra en los promedios. Se puede retirar cuando quiera.
  @Patch('empresa')
  async editar(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['administrador']);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, ['comparte_desgaste']);
    const comparte = body.comparte_desgaste;
    if (typeof comparte !== 'boolean') throw new BadRequestException('comparte_desgaste debe ser true o false');
    return this.db.escribir(sesion, async (c) => {
      const r = await c.query(
        `UPDATE tt.empresas SET comparte_desgaste = $2, comparte_desgaste_en = now(), comparte_desgaste_por = $3
         WHERE id = $1 AND plan = 'empresa' RETURNING comparte_desgaste, comparte_desgaste_en`,
        [sesion.empresaId, comparte, sesion.usuarioId],
      );
      // En un plan individual el camión es de una persona: su desgaste podría identificarla.
      if (r.rowCount === 0) throw new UnprocessableEntityException('El plan individual no comparte datos de desgaste');
      return r.rows[0];
    });
  }
}
