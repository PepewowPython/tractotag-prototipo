import { BadRequestException, Controller, Get, NotFoundException, Param, Query } from '@nestjs/common';
import { Rol, Sesion, SesionActual } from '../auth/sesion';
import { POR_PAGINA, fecha, leerCursor, opcional, paginar } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { texto, uuid } from '../comun/validar';
import { DbService } from '../db/db.service';

const VER: Rol[] = ['tecnico', 'jefe_taller', 'administrador'];
const INTERVENCION = `i.id, i.vehiculo_id, i.posicion_id, i.tarea_id, i.tipo, i.pieza_sale_id, i.pieza_entra_id, i.km,
  i.realizado_en, i.realizado_por, i.resultado, i.mediciones, i.observaciones, i.anulado_por, i.motivo_anulacion`;

// Consultas en línea del historial completo (RF-09) y de las plantillas de ejes.
@Controller()
export class HistorialController {
  constructor(private readonly db: DbService) {}

  // Del más reciente al más antiguo. desde y hasta son días completos en la hora de la empresa.
  @Get('vehiculos/:id/historial')
  async vehiculo(
    @SesionActual() sesion: Sesion, @Param('id') id: string,
    @Query('desde') desde?: string, @Query('hasta') hasta?: string, @Query('pagina') pagina?: string,
  ) {
    exigirRol(sesion, VER);
    const vehiculoId = uuid(id, 'id');
    const [d, h] = [opcional(desde, (x) => fecha(x, 'desde')), opcional(hasta, (x) => fecha(x, 'hasta'))];
    const [cuando, ultimo] = leerCursor(pagina)?.split('|') ?? [null, null];
    if (cuando !== null && (!ultimo || Number.isNaN(Date.parse(cuando)))) throw new BadRequestException('pagina no es válida');
    return this.db.enSesion(sesion, async (c) => {
      if ((await c.query('SELECT 1 FROM tt.vehiculos WHERE id = $1', [vehiculoId])).rowCount === 0) {
        throw new NotFoundException('El vehículo no existe en su empresa');
      }
      const r = await c.query(
        `SELECT ${INTERVENCION}, to_char(i.realizado_en AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || i.id AS cursor
         FROM tt.intervenciones i JOIN tt.empresas e ON e.id = i.empresa_id
         WHERE i.vehiculo_id = $1
           AND ($2::date IS NULL OR i.realizado_en >= $2::date::timestamp AT TIME ZONE e.zona_horaria)
           AND ($3::date IS NULL OR i.realizado_en < ($3::date + 1)::timestamp AT TIME ZONE e.zona_horaria)
           AND ($4::timestamptz IS NULL OR (i.realizado_en, i.id) < ($4::timestamptz, $5::uuid))
         ORDER BY i.realizado_en DESC, i.id DESC LIMIT ${POR_PAGINA + 1}`,
        [vehiculoId, d, h, cuando, ultimo === null ? null : uuid(ultimo, 'pagina')],
      );
      const { datos, siguiente } = paginar(r.rows, 'cursor');
      return { datos: datos.map(({ cursor, ...i }) => i), siguiente };
    });
  }

  @Get('piezas/:id/historial')
  async pieza(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, VER);
    const piezaId = uuid(id, 'id');
    return this.db.enSesion(sesion, async (c) => {
      const pieza = (await c.query(
        `SELECT id, tipo_pieza_id, codigo, marca, referencia, proveedor_id, lote, costo_cop, fecha_compra, estado
         FROM tt.piezas WHERE id = $1`, [piezaId])).rows[0];
      if (!pieza) throw new NotFoundException('La pieza no existe en su empresa');
      // La que sigue instalada suma hasta el kilometraje actual del vehículo.
      const ins = await c.query(
        `SELECT i.id, i.pieza_id, i.posicion_id, p.codigo AS posicion, v.id AS vehiculo_id, v.placa, i.desde, i.km_desde,
                i.hasta, i.km_hasta, i.motivo_retiro, i.por_revisar,
                greatest(coalesce(i.km_hasta, v.km_actual) - i.km_desde, 0) AS km
         FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id JOIN tt.vehiculos v ON v.id = p.vehiculo_id
         WHERE i.pieza_id = $1 ORDER BY i.desde DESC, i.id DESC`, [piezaId]);
      // Un trabajo es de la pieza si la puso, la sacó o se hizo en su posición mientras estuvo instalada.
      const inter = await c.query(
        `SELECT ${INTERVENCION} FROM tt.intervenciones i
         WHERE i.pieza_sale_id = $1 OR i.pieza_entra_id = $1 OR (i.tipo <> 'cambio_pieza' AND EXISTS (
           SELECT 1 FROM tt.instalaciones x WHERE x.pieza_id = $1 AND NOT x.por_revisar AND x.posicion_id = i.posicion_id
             AND i.realizado_en >= x.desde AND (x.hasta IS NULL OR i.realizado_en < x.hasta)))
         ORDER BY i.realizado_en DESC, i.id DESC`, [piezaId]);
      return {
        pieza, instalaciones: ins.rows, intervenciones: inter.rows,
        km_recorridos: ins.rows.reduce((s, x) => s + (x.por_revisar ? 0 : x.km), 0),
      };
    });
  }

  @Get('configuraciones/:codigo')
  async configuracion(@SesionActual() sesion: Sesion, @Param('codigo') codigo: string) {
    const r = await this.db.enSesion(sesion, (c) =>
      c.query('SELECT plantilla FROM tt.configuraciones WHERE codigo = $1', [texto(codigo, 'codigo', 20)]));
    if (r.rowCount === 0) throw new NotFoundException('No hay plantilla para esa configuración');
    return r.rows[0].plantilla;
  }
}
