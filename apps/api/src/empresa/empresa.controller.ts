import { BadRequestException, Body, Controller, Get, HttpCode, Inject, Patch, Post, UnprocessableEntityException } from '@nestjs/common';
import { Publico, Sesion, SesionActual } from '../auth/sesion';
import { camposPermitidos } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { esObjeto } from '../comun/validar';
import { exportar, rutaExportacion } from './exportacion';
import { CONFIG, Config } from '../config';
import { AlmacenService } from '../archivos/almacen.service';
import { DbService } from '../db/db.service';

@Controller()
export class EmpresaController {
  constructor(private readonly db: DbService, @Inject(CONFIG) private readonly config: Config, private readonly almacen: AlmacenService) {}

  // RF-30: la app pregunta si hay una versión más nueva, y si puede ofrecer el registro (RF-40) y los códigos por correo (RF-46). Público, para poder avisar también a quien no puede entrar.
  @Publico()
  @Get('version')
  version() {
    return { ...this.config.app, registro_abierto: this.config.registroAbierto, correo: this.config.correo !== null };
  }

  // Todo lo que la empresa ha registrado, en un Excel (CAM-18). Se puede con un pago atrasado. Cada descarga reemplaza la anterior.
  @Post('empresa/exportacion')
  @HttpCode(200)
  async exportacion(@SesionActual() sesion: Sesion) {
    if (sesion.rol !== 'administrador' && !(await this.esIndividual(sesion))) exigirRol(sesion, ['administrador']);
    const ruta = rutaExportacion(sesion.empresaId);
    await this.almacen.guardar(ruta, await this.db.enSesion(sesion, exportar));
    return this.almacen.url('GET', ruta, sesion.usuarioId);
  }

  private async esIndividual(sesion: Sesion): Promise<boolean> {
    return (await this.db.enSesion(sesion, (c) => c.query(`SELECT 1 FROM tt.empresas WHERE id = $1 AND plan = 'individual'`, [sesion.empresaId]))).rowCount === 1;
  }

  // RF-29: el administrador decide si el desgaste de sus repuestos entra en los promedios. Se puede retirar cuando quiera.
  @Patch('empresa')
  async editar(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['administrador']);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, ['comparte_desgaste', 'aprobar_desde', 'admin_agrega_vehiculos']);
    if (Object.keys(body).length !== 1) throw new BadRequestException('Cambie una cosa a la vez');
    // RF-64: lo decide solo el superusuario. Lo comprueba la base (RN-25), que responde 403 a los demás.
    if ('admin_agrega_vehiculos' in body) {
      if (typeof body.admin_agrega_vehiculos !== 'boolean') throw new BadRequestException('admin_agrega_vehiculos debe ser true o false');
      return this.db.escribir(sesion, async (c) =>
        (await c.query('UPDATE tt.empresas SET admin_agrega_vehiculos = $2 WHERE id = $1 RETURNING admin_agrega_vehiculos',
          [sesion.empresaId, body.admin_agrega_vehiculos])).rows[0]);
    }
    // RF-57: las compras de menos de este valor se aprueban solas. null: todas esperan.
    if ('aprobar_desde' in body) {
      const valor = body.aprobar_desde;
      if (valor !== null && !(Number.isInteger(valor) && (valor as number) > 0 && (valor as number) <= 2_000_000_000)) {
        throw new BadRequestException('aprobar_desde debe ser un valor en pesos, o null');
      }
      return this.db.escribir(sesion, async (c) =>
        (await c.query('UPDATE tt.empresas SET aprobar_desde = $2 WHERE id = $1 RETURNING aprobar_desde', [sesion.empresaId, valor])).rows[0]);
    }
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
