import {
  BadRequestException, Body, Controller, Get, HttpCode, NotFoundException, Param, Post, Query,
} from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { exigirRol } from '../comun/roles';
import { esObjeto, uuid } from '../comun/validar';

// Tareas de mantenimiento según contracts/openapi.yaml (RF-16 y RF-19). La empresa la fija RLS con la sesión.
@Controller('tareas')
export class TareasController {
  constructor(private readonly db: DbService) {}

  // RF-19: panel de tareas vencidas o próximas. El color sigue la regla RN-06 (rojo: vencida;
  // amarillo: dentro del umbral de aviso; verde: en los demás casos).
  @Get('vencimientos')
  async vencimientos(
    @SesionActual() sesion: Sesion,
    @Query('estado') estado = 'todos',
    @Query('vehiculo_id') vehiculoId?: string,
    @Query('sistema') sistema?: string,
  ) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    if (!['rojo', 'amarillo', 'todos'].includes(estado)) {
      throw new BadRequestException('estado debe ser rojo, amarillo o todos');
    }
    const vehiculo = vehiculoId === undefined ? null : uuid(vehiculoId, 'vehiculo_id');
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `SELECT * FROM (
           SELECT t.id, t.vehiculo_id, v.placa, t.posicion_id, pos.codigo AS posicion, t.plantilla_id,
                  p.nombre AS plantilla, p.sistema, t.vence_km, t.vence_fecha, t.vence_horas, t.estado, t.asignada_a,
                  CASE
                    WHEN (t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
                      OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)
                      OR (t.vence_horas IS NOT NULL AND v.horas_actual >= t.vence_horas) THEN 'rojo'
                    WHEN (t.vence_km IS NOT NULL AND coalesce(p.intervalo_km, p.km_tras_disparo) IS NOT NULL
                          AND v.km_actual >= t.vence_km - coalesce(p.intervalo_km, p.km_tras_disparo) * p.aviso_pct / 100)
                      OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                          AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))
                      OR (t.vence_horas IS NOT NULL AND p.intervalo_horas IS NOT NULL
                          AND v.horas_actual >= t.vence_horas - p.intervalo_horas * p.aviso_pct / 100) THEN 'amarillo'
                    ELSE 'verde'
                  END AS color,
                  t.vence_km - v.km_actual AS km_restantes,
                  t.vence_fecha - current_date AS dias_restantes,
                  t.vence_horas - v.horas_actual AS horas_restantes
           FROM tt.tareas_programadas t
           JOIN tt.vehiculos v ON v.id = t.vehiculo_id
           JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
           LEFT JOIN tt.posiciones pos ON pos.id = t.posicion_id
           WHERE t.estado IN ('pendiente', 'asignada') AND ($1::uuid IS NULL OR t.vehiculo_id = $1::uuid)
             AND ($3::text IS NULL OR p.sistema = $3::text)
         ) x
         WHERE $2::text = 'todos' OR x.color = $2::text
         ORDER BY CASE x.color WHEN 'rojo' THEN 0 WHEN 'amarillo' THEN 1 ELSE 2 END, x.placa, x.id`,
        [vehiculo, estado, sistema || null],
      );
      return r.rows;
    });
  }

  // RF-16: el jefe de taller asigna una tarea a un técnico. El técnico la ve al sincronizar.
  @Post(':id/asignar')
  @HttpCode(200)
  async asignar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller']);
    const tareaId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con usuario_id');
    const tecnicoId = uuid(body.usuario_id, 'usuario_id');

    return this.db.registrar(sesion, async (c) => {
      const t = await c.query('SELECT rol FROM tt.usuarios WHERE id = $1', [tecnicoId]);
      if (t.rowCount === 0) throw new NotFoundException('El técnico no existe en su empresa');
      if (t.rows[0].rol !== 'tecnico') throw new BadRequestException('Solo se asignan tareas a usuarios con rol técnico');

      const r = await c.query(
        `UPDATE tt.tareas_programadas SET asignada_a = $2, estado = 'asignada', actualizado_en = now()
         WHERE id = $1 AND estado IN ('pendiente', 'asignada')
         RETURNING id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas, estado, asignada_a`,
        [tareaId, tecnicoId],
      );
      if (r.rowCount === 0) throw new NotFoundException('La tarea no existe o ya está cerrada');
      return r.rows[0];
    });
  }
}
