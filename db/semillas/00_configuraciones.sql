-- Catálogo global de configuraciones de ejes. Va en todos los ambientes, no solo en desarrollo.
-- Uso:  psql -v ON_ERROR_STOP=1 -v plantilla_3s2="$(cat plantillas/3s2.json)" -f db/semillas/00_configuraciones.sql

INSERT INTO tt.configuraciones (codigo, nombre, version, plantilla)
VALUES ('3S2', 'Tractocamión de 3 ejes con semirremolque de 2 ejes',
        (:'plantilla_3s2'::jsonb ->> 'version')::int, :'plantilla_3s2'::jsonb)
ON CONFLICT (codigo) DO UPDATE
  SET nombre = EXCLUDED.nombre, version = EXCLUDED.version, plantilla = EXCLUDED.plantilla,
      actualizado_en = now();

-- Los vehículos que ya existen toman las posiciones que la plantilla haya ganado. En los que están al día no cambia nada.
DO $$ BEGIN PERFORM tt.ajustar_posiciones(id) FROM tt.vehiculos WHERE configuracion IS NOT NULL; END $$;
