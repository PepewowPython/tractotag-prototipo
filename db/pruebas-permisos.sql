-- Pruebas de los permisos que da la migración 20261129000002_rol_aplicacion.
-- Corre en su propia base recién migrada con dbmate: db/pruebas.sql concede permisos de más a
-- tt_app para probar los triggers, así que no pueden compartir base.
-- Uso:  psql -v ON_ERROR_STOP=1 -v plantilla="$(cat plantillas/3s2.json)" -f db/pruebas-permisos.sql

SET search_path = tt, public;

INSERT INTO configuraciones (codigo, nombre, plantilla)
VALUES ('3S2', 'Tractocamión de 3 ejes con semirremolque de 2 ejes', :'plantilla'::jsonb);
INSERT INTO empresas (id, nombre) VALUES ('00000000-0000-7000-8000-000000000009', 'Permisos S.A.S.');
INSERT INTO usuarios (id, empresa_id, nombre, correo, rol) VALUES
  ('00000000-0000-7000-8000-0000000000a9', '00000000-0000-7000-8000-000000000009', 'Jefe', 'jefe@permisos.co', 'jefe_taller');
INSERT INTO vehiculos (id, empresa_id, tipo, placa, configuracion, km_actual) VALUES
  ('00000000-0000-7000-8000-0000000000c9', '00000000-0000-7000-8000-000000000009', 'tractocamion', 'PER001', '3S2', 1000);

SET ROLE tt_app;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000009', false);
SELECT set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a9', false);

DO $$
DECLARE iid uuid := '00000000-0000-7000-8000-0000000001a9';
BEGIN
  -- La app puede crear las posiciones y registrar hechos con solo los permisos de la migración.
  IF tt.instanciar_posiciones('00000000-0000-7000-8000-0000000000c9') <> 77 THEN
    RAISE EXCEPTION 'PERMISOS: el tracto 3S2 debería tener 77 posiciones';
  END IF;
  INSERT INTO tt.intervenciones (id, empresa_id, vehiculo_id, tipo, km, realizado_en, realizado_por, resultado)
  VALUES (iid, '00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9',
          'inspeccion', 1000, now(), '00000000-0000-7000-8000-0000000000a9', 'aprobado');
  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, leido_en)
  VALUES ('00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9', 1200, now());
  IF (SELECT km_actual FROM tt.vehiculos WHERE id = '00000000-0000-7000-8000-0000000000c9') <> 1200 THEN
    RAISE EXCEPTION 'PERMISOS: la lectura de km no actualizó el vehículo';
  END IF;
  IF (SELECT count(*) FROM tt.bitacora) = 0 THEN
    RAISE EXCEPTION 'PERMISOS: la bitácora no se llenó';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM tt.estado_posiciones) THEN
    RAISE EXCEPTION 'PERMISOS: tt_app no ve el estado de las posiciones';
  END IF;

  -- Sin DELETE sobre hechos, ni siquiera llega al trigger.
  BEGIN
    DELETE FROM tt.intervenciones WHERE id = iid;
    RAISE EXCEPTION 'PERMISOS: tt_app pudo borrar una intervención';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- El catálogo global de configuraciones es de solo lectura.
  BEGIN
    UPDATE tt.configuraciones SET nombre = 'x' WHERE codigo = '3S2';
    RAISE EXCEPTION 'PERMISOS: tt_app pudo modificar configuraciones';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Lo que se cobra lo anota la base, y la app solo lo lee (RF-43).
  IF (SELECT count(*) FROM tt.periodos_vehiculo WHERE hasta IS NULL) <> 1 THEN RAISE EXCEPTION 'PERMISOS: el vehículo no quedó contado'; END IF;
  UPDATE tt.vehiculos SET activo = false WHERE id = '00000000-0000-7000-8000-0000000000c9';
  UPDATE tt.vehiculos SET activo = true WHERE id = '00000000-0000-7000-8000-0000000000c9';
  IF (SELECT count(*) FROM tt.periodos_vehiculo) <> 2 THEN RAISE EXCEPTION 'PERMISOS: la app no pudo dar de baja y reactivar'; END IF;
  BEGIN
    UPDATE tt.periodos_vehiculo SET hasta = now();
    RAISE EXCEPTION 'PERMISOS: tt_app cambió lo que se cobra';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO tt.periodos_vehiculo (empresa_id, vehiculo_id, desde) VALUES ('00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9', now());
    RAISE EXCEPTION 'PERMISOS: tt_app agregó un período';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- La bitácora no se edita.
  BEGIN
    UPDATE tt.bitacora SET operacion = 'x';
    RAISE EXCEPTION 'PERMISOS: tt_app pudo editar la bitácora';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

RESET ROLE;

SELECT 'PERMISOS OK' AS resultado;
