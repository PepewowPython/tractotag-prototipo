import { BadRequestException, Controller, Get, Query } from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { POR_PAGINA, leerCursor, opcional, paginar } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { uuid } from '../comun/validar';
import { DbService } from '../db/db.service';

// Lo que cambia por debajo sin que nadie lo haya decidido, o que no dice nada a una persona.
const OCULTOS = `ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'acceso_seq', 'km_actual', 'horas_actual',
  'segundos_registro', 'origen_id', 'politica_version', 'acepto_politica', 'terminos_version', 'acepto_terminos', 'borrado_en']`;

// RF-60: quién cambió qué. El administrador ve a todos; el jefe de taller, solo lo que hacen los técnicos de su grupo, o los que no tienen grupo (RN-23). Solo lo que hizo una persona: lo que calcula la base no lleva usuario o no cambia nada visible.
@Controller('bitacora')
export class BitacoraController {
  constructor(private readonly db: DbService) {}

  @Get()
  async listar(@SesionActual() sesion: Sesion, @Query('usuario') usuario?: string, @Query('vehiculo') vehiculo?: string, @Query('pagina') pagina?: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const jefe = sesion.rol === 'administrador' ? null : sesion.usuarioId;
    const cursor = leerCursor(pagina);
    if (cursor !== null && !/^\d{1,18}$/.test(cursor)) throw new BadRequestException('pagina no es válida');
    const [u, v] = [opcional(usuario, (x) => uuid(x, 'usuario')), opcional(vehiculo, (x) => uuid(x, 'vehiculo'))];
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `WITH b AS (
           SELECT b.id, b.en, b.usuario_id, b.tabla, b.operacion, coalesce(b.despues, '{}') AS d, coalesce(b.antes, '{}') AS a
           FROM tt.bitacora b
           WHERE b.usuario_id IS NOT NULL AND ($1::bigint IS NULL OR b.id < $1::bigint) AND ($2::uuid IS NULL OR b.usuario_id = $2::uuid)
             AND b.operacion IN ('INSERT', 'UPDATE') AND b.tabla NOT IN ('posiciones', 'dispositivos', 'fotos')
             AND ($3::uuid IS NULL OR b.despues->>'vehiculo_id' = $3::text OR b.tabla = 'vehiculos' AND b.fila_id = $3::uuid)
             AND ($4::uuid IS NULL OR b.tabla <> 'usuarios' AND EXISTS (SELECT 1 FROM tt.usuarios t
                  WHERE t.id = b.usuario_id AND t.rol = 'tecnico' AND coalesce(t.jefe_id, $4::uuid) = $4::uuid))
             AND (b.operacion = 'INSERT' OR EXISTS (SELECT 1 FROM jsonb_each(b.despues) x
                  WHERE x.value IS DISTINCT FROM b.antes->x.key AND x.key <> ALL (${OCULTOS})))
           ORDER BY b.id DESC LIMIT ${POR_PAGINA / 4 + 1}
         )
         SELECT b.id::text AS cursor, b.en, b.tabla, b.operacion, u.nombre AS quien, v.placa,
                coalesce(b.d->>'nombre', b.d->>'descripcion', b.d->>'codigo', b.d->>'placa', b.d->>'referencia', pt.nombre, tp.nombre) AS que,
                CASE WHEN b.operacion = 'UPDATE' THEN (
                  SELECT jsonb_agg(jsonb_build_object('campo', x.key, 'antes', b.a->>x.key, 'despues', x.value #>> '{}') ORDER BY x.key)
                  FROM jsonb_each(b.d) x WHERE x.value IS DISTINCT FROM b.a->x.key AND x.key <> ALL (${OCULTOS})) ELSE '[]' END AS cambios
         FROM b LEFT JOIN tt.usuarios u ON u.id = b.usuario_id
         LEFT JOIN tt.vehiculos v ON v.id = (b.d->>'vehiculo_id')::uuid
         LEFT JOIN tt.plantillas_tarea pt ON b.tabla = 'tareas_programadas' AND pt.id = (b.d->>'plantilla_id')::uuid
         LEFT JOIN tt.tipos_pieza tp ON b.tabla = 'piezas' AND tp.id = (b.d->>'tipo_pieza_id')::uuid
         ORDER BY b.id DESC`,
        [cursor, u, v, jefe],
      );
      const { datos, siguiente } = paginar(r.rows, 'cursor', POR_PAGINA / 4);
      // Un id no le dice nada a nadie: se cambia por el nombre de la persona o la placa.
      const ids = [...new Set(datos.flatMap((f) => f.cambios.flatMap((x: any) => [x.antes, x.despues])).filter((x) => /^[0-9a-f]{8}-[0-9a-f-]{27}$/.test(x ?? '')))];
      const nombres = new Map((ids.length === 0 ? [] : (await c.query(
        `SELECT id::text, nombre FROM tt.usuarios WHERE id = ANY ($1::uuid[])
         UNION ALL SELECT id::text, placa FROM tt.vehiculos WHERE id = ANY ($1::uuid[])
         UNION ALL SELECT id::text, nombre FROM tt.proveedores WHERE id = ANY ($1::uuid[])`, [ids])).rows).map((x) => [x.id, x.nombre]));
      const decir = (x: string | null) => (x !== null && ids.includes(x) ? nombres.get(x) ?? null : x);
      return {
        datos: datos.map(({ cursor: _, ...f }) => ({ ...f, cambios: f.cambios.map((x: any) => ({ campo: x.campo, antes: decir(x.antes), despues: decir(x.despues) })) })),
        siguiente,
      };
    });
  }
}
