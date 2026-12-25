import { Controller, Get, Inject } from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { CONFIG, Config } from '../config';
import { DbService } from '../db/db.service';

// RF-44: cómo va la cuenta. Los pagos los anota el dueño del proyecto (db/pago.sql); aquí solo se consultan.
@Controller('cuenta')
export class CuentaController {
  constructor(private readonly db: DbService, @Inject(CONFIG) private readonly config: Config) {}

  @Get()
  async ver(@SesionActual() sesion: Sesion) {
    if (!this.config.cobros) return { cobra: false };
    return this.db.enSesion(sesion, async (c) => {
      const e = (await c.query('SELECT * FROM tt.estado_cuenta()')).rows[0];
      const plan = (await c.query('SELECT plan FROM tt.empresas WHERE id = $1', [sesion.empresaId])).rows[0].plan;
      const basico = { cobra: true, estado: e.estado, pagar_hasta: e.pagar_hasta };
      // Al resto del equipo le basta saber si puede registrar.
      if (sesion.rol !== 'administrador' && plan !== 'individual') return basico;
      const cobros = await c.query('SELECT mes, valor, lineas FROM tt.cobros WHERE valor > 0 ORDER BY mes DESC LIMIT 12');
      const pagos = await c.query('SELECT recibido_el, valor, medio, referencia FROM tt.pagos ORDER BY recibido_el DESC, anotado_en DESC LIMIT 12');
      return {
        ...basico, prueba_hasta: e.prueba_hasta, primer_cobro: e.primer_cobro, debe: e.debe, ano_hasta: e.ano_hasta,
        cobros: cobros.rows, pagos: pagos.rows,
      };
    });
  }
}
