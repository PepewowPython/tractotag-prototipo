-- Comprueba la flota ficticia de db/semillas como la ve la app (rol tt_app, con Row Level Security).
-- Uso: después de migrar y cargar las semillas,  psql -v ON_ERROR_STOP=1 -f db/pruebas-semillas.sql

SET ROLE tt_app;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false);

DO $$
DECLARE n int; rojos int; amarillos int;
BEGIN
  SELECT count(*) INTO n FROM tt.vehiculos;
  IF n <> 4 THEN RAISE EXCEPTION 'SEMILLAS: Transportes Demo debería ver 4 vehículos, ve %', n; END IF;

  SELECT count(*) INTO n FROM tt.posiciones;
  IF n <> 160 THEN RAISE EXCEPTION 'SEMILLAS: se esperaban 160 posiciones (2×51 + 2×29), hay %', n; END IF;

  SELECT km_actual INTO n FROM tt.vehiculos WHERE placa = 'TDM101';
  IF n <> 412300 THEN RAISE EXCEPTION 'SEMILLAS: TDM101 debería ir en 412300 km, va en %', n; END IF;

  SELECT count(*) FILTER (WHERE estado = 'rojo'), count(*) FILTER (WHERE estado = 'amarillo')
    INTO rojos, amarillos
  FROM tt.estado_posiciones e JOIN tt.vehiculos v ON v.id = e.vehiculo_id WHERE v.placa = 'TDM101';
  IF rojos <> 1 OR amarillos <> 2 THEN
    RAISE EXCEPTION 'SEMILLAS: TDM101 debería tener 1 rojo y 2 amarillos, tiene % y %', rojos, amarillos;
  END IF;
END $$;

SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000002', false);
DO $$ BEGIN
  IF (SELECT count(*) FROM tt.vehiculos) <> 1 THEN RAISE EXCEPTION 'SEMILLAS: Carga de Prueba debería ver 1 vehículo'; END IF;
  IF EXISTS (SELECT 1 FROM tt.vehiculos WHERE placa LIKE 'TDM%') THEN RAISE EXCEPTION 'SEMILLAS: se ven vehículos de otra empresa'; END IF;
END $$;

RESET ROLE;
SELECT 'SEMILLAS OK' AS resultado;
