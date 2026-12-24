-- Catálogo global de configuraciones de ejes. Va en todos los ambientes, no solo en desarrollo. Una por archivo de plantillas/.
-- Uso:  for f in plantillas/*.json; do psql -v ON_ERROR_STOP=1 -v plantilla="$(cat $f)" -f db/semillas/00_configuraciones.sql; done

INSERT INTO tt.configuraciones (codigo, nombre, version, plantilla)
SELECT p->>'codigo', p->>'nombre', (p->>'version')::int, p FROM (SELECT :'plantilla'::jsonb AS p) x
ON CONFLICT (codigo) DO UPDATE
  SET nombre = EXCLUDED.nombre, version = EXCLUDED.version, plantilla = EXCLUDED.plantilla,
      actualizado_en = now();

-- Los vehículos que ya existen toman las posiciones que su plantilla haya ganado. En los que están al día no cambia nada.
SELECT count(tt.ajustar_posiciones(id)::text) AS vehiculos_revisados
FROM tt.vehiculos WHERE configuracion = :'plantilla'::jsonb->>'codigo';
