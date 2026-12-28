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

  -- Los códigos de correo solo pasan por sus funciones (RF-46).
  BEGIN
    PERFORM 1 FROM tt.codigos_correo;
    RAISE EXCEPTION 'PERMISOS: tt_app pudo leer los códigos de correo';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF tt.pedir_codigo('a', 'registro', '{NULL}', '{uno}') <> 0 THEN RAISE EXCEPTION 'CORREO: no aceptó el primer pedido'; END IF;
  IF tt.pedir_codigo('a', 'registro', '{NULL}', '{dos}') NOT BETWEEN 1 AND 60 THEN RAISE EXCEPTION 'CORREO: dejó pedir dos seguidos'; END IF;
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('a', 'clave', 'uno')) OR EXISTS (SELECT 1 FROM tt.probar_codigo('b', 'registro', 'uno')) THEN
    RAISE EXCEPTION 'CORREO: un código sirvió para otro motivo u otro correo';
  END IF;
  IF NOT tt.gastar_codigo((SELECT id FROM tt.probar_codigo('a', 'registro', 'uno'))) THEN RAISE EXCEPTION 'CORREO: el código no sirvió'; END IF;
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('a', 'registro', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió dos veces'; END IF;
  PERFORM tt.pedir_codigo('c', 'registro', '{NULL}', '{uno}');
  PERFORM tt.probar_codigo('c', 'registro', 'mal') FROM generate_series(1, 5);
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('c', 'registro', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió después de 5 fallos'; END IF;
  PERFORM tt.pedir_codigo('d', 'registro', '{NULL}', '{NULL}');
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('d', 'registro', NULL)) THEN RAISE EXCEPTION 'CORREO: sirvió uno vacío'; END IF;

  -- La bitácora no se edita.
  BEGIN
    UPDATE tt.bitacora SET operacion = 'x';
    RAISE EXCEPTION 'PERMISOS: tt_app pudo editar la bitácora';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

RESET ROLE;

-- Vencimiento y límites de los códigos: mover la hora solo lo puede el dueño de la base.
DO $$
DECLARE atras interval;
BEGIN
  PERFORM tt.pedir_codigo('v', 'clave', '{NULL}', '{uno}');
  UPDATE tt.codigos_correo SET creado_en = now() - interval '14 minutes' WHERE correo = 'v';
  IF NOT EXISTS (SELECT 1 FROM tt.probar_codigo('v', 'clave', 'uno')) THEN RAISE EXCEPTION 'CORREO: venció antes de tiempo'; END IF;
  UPDATE tt.codigos_correo SET creado_en = now() - interval '16 minutes' WHERE correo = 'v';
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('v', 'clave', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió vencido'; END IF;
  -- Con 4 más en la hora ya son 5.
  FOREACH atras IN ARRAY ARRAY['12 minutes', '9 minutes', '6 minutes', '3 minutes']::interval[] LOOP
    IF tt.pedir_codigo('v', 'clave', '{NULL}', '{x}') <> 0 THEN RAISE EXCEPTION 'CORREO: frenó antes de 5'; END IF;
    UPDATE tt.codigos_correo SET creado_en = now() - atras WHERE correo = 'v' AND creado_en = now();
  END LOOP;
  IF tt.pedir_codigo('v', 'clave', '{NULL}', '{x}') NOT BETWEEN 2600 AND 2641 THEN RAISE EXCEPTION 'CORREO: dejó pasar 5 por hora'; END IF;
  INSERT INTO tt.codigos_correo (pedido, correo, motivo, creado_en)
  SELECT tt.uuid_v7(), 'w', 'clave', now() - make_interval(hours => 2 * n) FROM generate_series(1, 10) n;
  IF tt.pedir_codigo('w', 'clave', '{NULL}', '{x}') < 3000 THEN RAISE EXCEPTION 'CORREO: dejó pasar 10 al día'; END IF;
  UPDATE tt.codigos_correo SET creado_en = now() - interval '25 hours' WHERE correo = 'w';
  PERFORM tt.pedir_codigo('otro', 'clave', '{NULL}', '{x}');
  IF EXISTS (SELECT 1 FROM tt.codigos_correo WHERE correo = 'w') THEN RAISE EXCEPTION 'CORREO: no se borraron solos'; END IF;
END $$;

SELECT 'PERMISOS OK' AS resultado;
