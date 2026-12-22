-- migrate:up
-- S0 fase 1: el aviso amarillo también aplica a las tareas que vencen por km después de un disparador.
-- El requinteo (RN-07) no tiene intervalo_km: vence a km_tras_disparo del cambio. Antes, el aviso
-- solo usaba intervalo_km, así que el requinteo nunca se ponía amarillo (RN-06).
CREATE OR REPLACE VIEW tt.estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND coalesce(p.intervalo_km, p.km_tras_disparo) IS NOT NULL
                   AND v.km_actual >= t.vence_km - coalesce(p.intervalo_km, p.km_tras_disparo) * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))) AS proxima
  FROM tt.tareas_programadas t
  JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM tt.intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM tt.posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;

-- migrate:down
CREATE OR REPLACE VIEW tt.estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND p.intervalo_km IS NOT NULL
                   AND v.km_actual >= t.vence_km - p.intervalo_km * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))) AS proxima
  FROM tt.tareas_programadas t
  JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM tt.intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM tt.posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;
