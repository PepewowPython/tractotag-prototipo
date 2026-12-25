-- Cuánto se demora registrar, por empresa (RNF-03: máximo 2 minutos). Es el tiempo entre abrir el formulario y guardarlo.
-- La fila 'intervenciones' es la del criterio del piloto: cambios de pieza, tareas e inspecciones. 'novedades' va aparte.
--
-- Uso:  make piloto   (o psql -f, con un usuario que vea todas las empresas: la API solo ve la suya por RLS)
--
-- sin_medir: lo que no llegó con tiempo, como lo guardado con una versión anterior de la app.
-- El promedio incluye los formularios que quedaron abiertos mientras se hacía otra cosa; si se aleja mucho de la mediana, es por eso.
SELECT e.nombre AS empresa, x.registro,
       count(x.s) AS medidos,
       count(*) - count(x.s) AS sin_medir,
       round(avg(x.s)) AS promedio_segundos,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY x.s)) AS mediana_segundos,
       count(*) FILTER (WHERE x.s > 120) AS pasan_de_2_min,
       round(100.0 * count(*) FILTER (WHERE x.s <= 120) / nullif(count(x.s), 0)) AS pct_en_2_min
FROM (SELECT empresa_id, 'intervenciones' AS registro, segundos_registro AS s FROM tt.intervenciones
      UNION ALL
      SELECT empresa_id, 'novedades', segundos_registro FROM tt.novedades) x
JOIN tt.empresas e ON e.id = x.empresa_id
GROUP BY e.id, e.nombre, x.registro
ORDER BY e.nombre, x.registro;
