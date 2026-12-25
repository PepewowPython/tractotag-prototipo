-- Problemas de sincronización que quedaron en el servidor, por empresa y semana (desde el lunes, hora de Colombia).
--
-- Uso:  make piloto   (o psql -f, con un usuario que vea todas las empresas: la API solo ve la suya por RLS)
--
-- rechazados: cambios que no cumplieron una regla. No se guardaron; el motivo de cada uno está en lotes_sync.resultado.
-- instalaciones_por_revisar: dos piezas en una posición, o una pieza en dos. lecturas_por_revisar: kilometraje u horas menores al vigente.
-- cambios_superados: ediciones que perdieron contra otra más reciente (RNF-02). Es lo esperado, no un error.
--
-- No aparece aquí lo que el servidor no alcanzó a recibir ni un lote que falló entero: ver docs/plan-del-piloto.md.
SELECT e.nombre AS empresa, date_trunc('week', x.en AT TIME ZONE 'America/Bogota')::date AS semana,
       sum(x.lotes) AS lotes,
       sum(x.cambios) AS cambios,
       sum(x.rechazados) AS rechazados,
       sum(x.instalaciones) AS instalaciones_por_revisar,
       sum(x.lecturas) AS lecturas_por_revisar,
       sum(x.superados) AS cambios_superados
FROM (SELECT empresa_id, recibido_en AS en, 1 AS lotes, cambios, rechazados, 0 AS instalaciones, 0 AS lecturas, 0 AS superados
      FROM tt.lotes_sync
      UNION ALL SELECT empresa_id, creado_en, 0, 0, 0, 1, 0, 0 FROM tt.instalaciones WHERE por_revisar
      UNION ALL SELECT empresa_id, creado_en, 0, 0, 0, 0, 1, 0 FROM tt.lecturas_km WHERE por_revisar
      UNION ALL SELECT empresa_id, en, 0, 0, 0, 0, 0, 1 FROM tt.bitacora WHERE operacion = 'DESCARTADO') x
JOIN tt.empresas e ON e.id = x.empresa_id
GROUP BY e.id, e.nombre, semana
ORDER BY e.nombre, semana;
