-- Pruebas del esquema de Tractotag.
-- Uso:  psql -v plantilla="$(cat plantillas/3s2.json)" -v ON_ERROR_STOP=1 -f db/pruebas.sql
-- Se ejecuta sobre una base recién creada con db/schema.sql. Cada bloque falla si una regla no se cumple.

SET search_path = tt, public;

-- Rol de la aplicación: sin privilegios de superusuario, así que Row Level Security sí aplica.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'tt_app') THEN CREATE ROLE tt_app; END IF;
END $$;
GRANT USAGE ON SCHEMA tt TO tt_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA tt TO tt_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA tt TO tt_app;

INSERT INTO configuraciones (codigo, nombre, plantilla)
VALUES ('3S2', 'Tractocamión de 3 ejes con semirremolque de 2 ejes', :'plantilla'::jsonb);

-- Dos empresas con su flota (como superusuario, para preparar datos)
INSERT INTO empresas (id, nombre) VALUES
  ('00000000-0000-7000-8000-000000000001', 'Transportes Uno'),
  ('00000000-0000-7000-8000-000000000002', 'Transportes Dos');
INSERT INTO usuarios (id, empresa_id, nombre, correo, rol) VALUES
  ('00000000-0000-7000-8000-0000000000a1', '00000000-0000-7000-8000-000000000001', 'Jefe Uno', 'jefe@uno.co', 'jefe_taller'),
  ('00000000-0000-7000-8000-0000000000b1', '00000000-0000-7000-8000-000000000002', 'Jefe Dos', 'jefe@dos.co', 'jefe_taller');
INSERT INTO vehiculos (id, empresa_id, tipo, placa, configuracion) VALUES
  ('00000000-0000-7000-8000-0000000000c1', '00000000-0000-7000-8000-000000000001', 'tractocamion', 'TTA001', '3S2'),
  ('00000000-0000-7000-8000-0000000000c2', '00000000-0000-7000-8000-000000000001', 'remolque',     'R11111', '3S2'),
  ('00000000-0000-7000-8000-0000000000d1', '00000000-0000-7000-8000-000000000002', 'tractocamion', 'TTB002', '3S2');

DO $$
DECLARE n_t int; n_r int;
BEGIN
  n_t := tt.instanciar_posiciones('00000000-0000-7000-8000-0000000000c1');
  n_r := tt.instanciar_posiciones('00000000-0000-7000-8000-0000000000c2');
  PERFORM tt.instanciar_posiciones('00000000-0000-7000-8000-0000000000d1');
  RAISE NOTICE 'Posiciones: tracto %, remolque %', n_t, n_r;
  IF n_t + n_r <> 114 THEN RAISE EXCEPTION 'Se esperaban 114 posiciones en el 3S2, hay %', n_t + n_r; END IF;
  IF (SELECT count(*) FROM tt.posiciones WHERE tipo IN ('GRA', 'BUJ', 'PAS') AND padre_id IS NOT NULL AND vehiculo_id = '00000000-0000-7000-8000-0000000000c1') <> 18 THEN
    RAISE EXCEPTION 'Las 6 ballestas del tracto deberían tener 3 hijos cada una';
  END IF;
END $$;

INSERT INTO tipos_pieza (id, empresa_id, codigo, nombre, sistema, tipo_posicion) VALUES
  ('00000000-0000-7000-8000-0000000000e1', '00000000-0000-7000-8000-000000000001', 'LLA', 'Llanta', 'ruedas', 'LLA');
INSERT INTO plantillas_tarea (id, empresa_id, codigo, nombre, sistema, tipo_posicion, disparador, km_tras_disparo, intervalo_km, aviso_pct) VALUES
  ('00000000-0000-7000-8000-0000000000f1', '00000000-0000-7000-8000-000000000001', 'REQ-TUE', 'Requinteo de tuercas', 'ruedas', 'LLA', 'cambio:LLA', 100, NULL, 20);

-- Desde aquí, como la aplicación
SET ROLE tt_app;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false);
SELECT set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a1', false);

-- 1. Aislamiento: la empresa Uno no ve vehículos de la Dos
DO $$ BEGIN
  IF (SELECT count(*) FROM tt.vehiculos) <> 2 THEN RAISE EXCEPTION 'RLS: se ven vehículos de otra empresa'; END IF;
  BEGIN
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES ('00000000-0000-7000-8000-000000000002', 'tractocamion', 'HACK01');
    RAISE EXCEPTION 'RLS: se pudo insertar en otra empresa';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

-- 2. Kilometraje: el vigente es el mayor; una lectura menor queda por revisar (RN-03)
INSERT INTO lecturas_km (empresa_id, vehiculo_id, km, leido_en) VALUES
  ('00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000c1', 152000, now()),
  ('00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000c1', 151500, now());
DO $$ BEGIN
  IF (SELECT km_actual FROM tt.vehiculos WHERE placa = 'TTA001') <> 152000 THEN RAISE EXCEPTION 'km_actual incorrecto'; END IF;
  IF NOT (SELECT por_revisar FROM tt.lecturas_km WHERE km = 151500) THEN RAISE EXCEPTION 'lectura menor no marcada'; END IF;
END $$;

-- 3. Una pieza por posición (RN-01)
INSERT INTO piezas (id, empresa_id, tipo_pieza_id, codigo, estado) VALUES
  ('00000000-0000-7000-8000-000000000101', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000e1', 'LL-001', 'instalada'),
  ('00000000-0000-7000-8000-000000000102', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000e1', 'LL-002', 'en_bodega');
INSERT INTO instalaciones (empresa_id, pieza_id, posicion_id, desde, km_desde)
SELECT empresa_id, '00000000-0000-7000-8000-000000000101', id, now(), 152000
FROM posiciones WHERE codigo = 'T2-I-LLA-EXT' AND vehiculo_id = '00000000-0000-7000-8000-0000000000c1';
DO $$ BEGIN
  BEGIN
    INSERT INTO tt.instalaciones (empresa_id, pieza_id, posicion_id, desde, km_desde)
    SELECT empresa_id, '00000000-0000-7000-8000-000000000102', id, now(), 152000
    FROM tt.posiciones WHERE codigo = 'T2-I-LLA-EXT' AND vehiculo_id = '00000000-0000-7000-8000-0000000000c1';
    RAISE EXCEPTION 'RN-01: se instalaron dos piezas en la misma posición';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
END $$;

-- 4. Los hechos no se borran (RN-09)
INSERT INTO intervenciones (id, empresa_id, vehiculo_id, posicion_id, tipo, pieza_entra_id, km, realizado_en, realizado_por)
SELECT '00000000-0000-7000-8000-000000000201', empresa_id, vehiculo_id, id, 'cambio_pieza',
       '00000000-0000-7000-8000-000000000101', 152000, now(), '00000000-0000-7000-8000-0000000000a1'
FROM posiciones WHERE codigo = 'T2-I-LLA-EXT' AND vehiculo_id = '00000000-0000-7000-8000-0000000000c1';
DO $$ BEGIN
  BEGIN
    DELETE FROM tt.intervenciones WHERE id = '00000000-0000-7000-8000-000000000201';
    RAISE EXCEPTION 'RN-09: se pudo borrar una intervención';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE 'RN-09%' THEN RAISE; END IF;
  END;
END $$;

-- 5. Estado de posición: requinteo vencido → rojo; recién creado con aviso → amarillo (RN-06)
-- El requinteo lo crea el cambio de llanta del paso 4 (RN-07, ver el bloque siguiente).
DO $$ BEGIN
  -- RN-07: un cambio de llanta crea el requinteo a 100 km, desde el kilometraje del cambio (RN-05)
  IF NOT EXISTS (SELECT 1 FROM tt.tareas_programadas
                 WHERE origen_id = '00000000-0000-7000-8000-000000000201'
                   AND plantilla_id = '00000000-0000-7000-8000-0000000000f1' AND vence_km = 152100) THEN
    RAISE EXCEPTION 'RN-07: el cambio de llanta no creó el requinteo a 152100 km';
  END IF;
END $$;
DO $$ BEGIN
  IF (SELECT estado FROM tt.estado_posiciones WHERE codigo = 'T2-I-LLA-EXT') <> 'verde' THEN
    RAISE EXCEPTION 'Con 100 km por delante y aviso de 20 km debería estar verde';
  END IF;
END $$;
INSERT INTO lecturas_km (empresa_id, vehiculo_id, km, leido_en)
VALUES ('00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000c1', 152085, now());
DO $$ BEGIN
  IF (SELECT estado FROM tt.estado_posiciones WHERE codigo = 'T2-I-LLA-EXT') <> 'amarillo' THEN
    RAISE EXCEPTION 'A 15 km del vencimiento debería estar amarillo';
  END IF;
END $$;
INSERT INTO lecturas_km (empresa_id, vehiculo_id, km, leido_en)
VALUES ('00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-0000000000c1', 152140, now());
DO $$ BEGIN
  IF (SELECT estado FROM tt.estado_posiciones WHERE codigo = 'T2-I-LLA-EXT') <> 'rojo' THEN
    RAISE EXCEPTION 'Pasado el vencimiento debería estar rojo';
  END IF;
END $$;

-- 6. Sincronización: toda actualización avanza seq; la bitácora guarda el cambio
DO $$
DECLARE antes bigint; despues bigint;
BEGIN
  SELECT seq INTO antes FROM tt.vehiculos WHERE placa = 'TTA001';
  UPDATE tt.vehiculos SET marca = 'Kenworth' WHERE placa = 'TTA001';
  SELECT seq INTO despues FROM tt.vehiculos WHERE placa = 'TTA001';
  IF despues <= antes THEN RAISE EXCEPTION 'seq no avanzó'; END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.bitacora WHERE tabla = 'vehiculos' AND operacion = 'UPDATE') THEN
    RAISE EXCEPTION 'bitácora vacía';
  END IF;
END $$;

-- 7. UUIDv7: versión correcta y ordenable
DO $$
DECLARE a uuid := tt.uuid_v7(); b uuid;
BEGIN
  PERFORM pg_sleep(0.002);
  b := tt.uuid_v7();
  IF substr(a::text, 15, 1) <> '7' THEN RAISE EXCEPTION 'no es versión 7: %', a; END IF;
  IF NOT a < b THEN RAISE EXCEPTION 'UUIDv7 no ordena por tiempo'; END IF;
END $$;

-- 8. Vencimiento por horas de motor (RF-13, RN-04)
INSERT INTO tt.plantillas_tarea (id, empresa_id, codigo, nombre, sistema, intervalo_horas, aviso_pct)
VALUES ('00000000-0000-7000-8000-0000000000f8', '00000000-0000-7000-8000-000000000001', 'P-HORAS', 'Tarea por horas', 'motor', 250, 10);
DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-000000000001'; veh uuid := '00000000-0000-7000-8000-0000000000c1';
  pl uuid := '00000000-0000-7000-8000-0000000000f8'; km_ int; tarea uuid; lectura uuid := tt.uuid_v7(); revisar boolean;
BEGIN
  SELECT km_actual INTO km_ FROM tt.vehiculos WHERE id = veh;
  PERFORM tt.programar_iniciales(veh);
  IF EXISTS (SELECT 1 FROM tt.tareas_programadas WHERE plantilla_id = pl) THEN
    RAISE EXCEPTION 'Horas: se programó una tarea por horas en un vehículo sin lectura de horas';
  END IF;
  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, leido_en) VALUES (emp, veh, km_, 5000, now());
  SELECT id INTO tarea FROM tt.tareas_programadas WHERE plantilla_id = pl AND vehiculo_id = veh AND vence_horas = 5250;
  IF tarea IS NULL THEN RAISE EXCEPTION 'Horas: la primera lectura no programó la tarea a las 5250'; END IF;

  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, leido_en) VALUES (emp, veh, km_, now());
  IF (SELECT horas_actual FROM tt.vehiculos WHERE id = veh) <> 5000 THEN RAISE EXCEPTION 'Horas: una lectura sin horas las borró'; END IF;
  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, leido_en) VALUES (emp, veh, km_, 4000, now()) RETURNING por_revisar INTO revisar;
  IF NOT revisar OR (SELECT horas_actual FROM tt.vehiculos WHERE id = veh) <> 5000 THEN
    RAISE EXCEPTION 'Horas: una lectura menor debía quedar por revisar';
  END IF;

  INSERT INTO tt.lecturas_km (id, empresa_id, vehiculo_id, km, horas, leido_en) VALUES (lectura, emp, veh, km_, 9000, now());
  UPDATE tt.lecturas_km SET anulado_por = (SELECT id FROM tt.usuarios LIMIT 1), motivo_anulacion = 'error' WHERE id = lectura;
  IF (SELECT horas_actual FROM tt.vehiculos WHERE id = veh) <> 5000 THEN RAISE EXCEPTION 'Horas: anular no devolvió las 5000'; END IF;

  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, leido_en) VALUES (emp, veh, km_, 5100, now());
  INSERT INTO tt.intervenciones (empresa_id, vehiculo_id, tarea_id, tipo, km, realizado_en, realizado_por)
  VALUES (emp, veh, tarea, 'tarea', km_, now(), (SELECT id FROM tt.usuarios LIMIT 1));
  IF NOT EXISTS (SELECT 1 FROM tt.tareas_programadas WHERE plantilla_id = pl AND vence_horas = 5350 AND estado = 'pendiente') THEN
    RAISE EXCEPTION 'Horas: cerrar la tarea no programó la siguiente a las 5350';
  END IF;
END $$;

-- El color por horas: a 25 h o menos avisa (10 %), y al llegar vence.
DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-000000000001'; veh uuid := '00000000-0000-7000-8000-0000000000c1';
  pl uuid := '00000000-0000-7000-8000-0000000000f8'; pos uuid; h int; esperado text; hay text;
BEGIN
  SELECT p.posicion_id INTO pos FROM tt.estado_posiciones p WHERE p.vehiculo_id = veh AND p.estado = 'verde' LIMIT 1;
  UPDATE tt.tareas_programadas SET posicion_id = pos WHERE plantilla_id = pl AND estado = 'pendiente';
  FOR h, esperado IN VALUES (5324, 'verde'), (5325, 'amarillo'), (5350, 'rojo') LOOP
    INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, leido_en)
    SELECT emp, veh, km_actual, h, now() FROM tt.vehiculos WHERE id = veh;
    SELECT estado INTO hay FROM tt.estado_posiciones WHERE posicion_id = pos;
    IF hay <> esperado THEN RAISE EXCEPTION 'Horas: a las % debía estar % y está %', h, esperado, hay; END IF;
  END LOOP;
END $$;

RESET ROLE;
SELECT 'TODAS LAS PRUEBAS PASARON' AS resultado;
