-- Pruebas de inicio de sesión y sincronización (migración 20261130000003) como las usa la API:
-- rol tt_app, con Row Level Security, sobre la flota ficticia de db/semillas.
-- Uso: después de migrar y cargar las semillas,  psql -v ON_ERROR_STOP=1 -f db/pruebas-sync.sql
-- Deja datos de prueba: correrlo en una base desechable (scripts/verificar-db.sh lo hace así).

SET ROLE tt_app;

-- 1. Login: sin empresa fijada RLS no deja ver usuarios, pero usuario_para_login sí encuentra al usuario.
DO $$ BEGIN
  IF (SELECT count(*) FROM tt.usuarios) <> 0 THEN RAISE EXCEPTION 'SYNC: sin empresa se ven usuarios'; END IF;
  IF (SELECT count(*) FROM tt.usuario_para_login('JEFE@demo.tractotag.test')) <> 1 THEN
    RAISE EXCEPTION 'SYNC: el login por correo (sin distinguir mayúsculas) no encuentra al usuario';
  END IF;
  IF (SELECT empresa_id FROM tt.usuario_para_login('3000000001')) <> '00000000-0000-7000-8000-000000000001' THEN
    RAISE EXCEPTION 'SYNC: el login por teléfono no encuentra al conductor';
  END IF;
  IF EXISTS (SELECT 1 FROM tt.usuario_para_login('nadie@x.co')) THEN RAISE EXCEPTION 'SYNC: login de un usuario inexistente'; END IF;
END $$;

-- Sesión de la jefa de taller de Transportes Demo, con su celular registrado (lo hace /auth/login).
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-000000000101', false),
       set_config('app.rol', 'jefe_taller', false);
INSERT INTO tt.dispositivos (id, empresa_id, usuario_id)
VALUES ('00000000-0000-7000-8000-00000000d001', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000000101');

DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-000000000001';
  jefe uuid := '00000000-0000-7000-8000-000000000101';
  tracto uuid := '00000000-0000-7000-8000-000000001001';
  tracto_otra uuid := '00000000-0000-7000-8000-000000002001';
  pos uuid; tipo_lla uuid;
  lote jsonb; r jsonb; r2 jsonb; antes int; km_vigente int;
  motivos text;
BEGIN
  SELECT id INTO pos FROM tt.posiciones WHERE vehiculo_id = tracto AND codigo = 'T2-I-LLA-EXT';
  SELECT id INTO tipo_lla FROM tt.tipos_pieza WHERE codigo = 'LLA';

  lote := jsonb_build_object(
    'lote_id', '00000000-0000-7000-8000-00000000e001',
    'dispositivo_id', '00000000-0000-7000-8000-00000000d001',
    'cambios', jsonb_build_array(
      -- aplicados
      jsonb_build_object('tabla', 'lecturas_km', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f001',
        'hecho_en', now(), 'datos', jsonb_build_object('vehiculo_id', tracto, 'km', 412900, 'leido_en', now())),
      jsonb_build_object('tabla', 'intervenciones', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f002',
        'hecho_en', now(), 'datos', jsonb_build_object('vehiculo_id', tracto, 'posicion_id', pos, 'tipo', 'tarea',
          'km', 412900, 'realizado_en', now(), 'realizado_por', jefe, 'mediciones', jsonb_build_object('torque_nm', 610))),
      jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', tracto, 'hecho_en', now(),
        'datos', jsonb_build_object('marca', 'Marca A2')),
      jsonb_build_object('tabla', 'piezas', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f003',
        'hecho_en', now(), 'datos', jsonb_build_object('tipo_pieza_id', tipo_lla, 'codigo', 'LL-001', 'estado', 'instalada')),
      jsonb_build_object('tabla', 'piezas', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f004',
        'hecho_en', now(), 'datos', jsonb_build_object('tipo_pieza_id', tipo_lla, 'codigo', 'LL-002', 'estado', 'instalada')),
      jsonb_build_object('tabla', 'instalaciones', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f005',
        'hecho_en', now(), 'datos', jsonb_build_object('pieza_id', '00000000-0000-7000-8000-00000000f003',
          'posicion_id', pos, 'desde', now(), 'km_desde', 412900)),
      -- conflicto: segunda llanta en la misma posición (se acepta con por_revisar)
      jsonb_build_object('tabla', 'instalaciones', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f006',
        'hecho_en', now(), 'datos', jsonb_build_object('pieza_id', '00000000-0000-7000-8000-00000000f004',
          'posicion_id', pos, 'desde', now(), 'km_desde', 412900)),
      jsonb_build_object('tabla', 'intervenciones', 'operacion', 'anular', 'id', '00000000-0000-7000-8000-00000000f002',
        'hecho_en', now(), 'datos', jsonb_build_object('motivo_anulacion', 'Registrada en el vehículo equivocado')),
      -- rechazados
      jsonb_build_object('tabla', 'intervenciones', 'operacion', 'update', 'id', '00000000-0000-7000-8000-00000000f002',
        'hecho_en', now(), 'datos', jsonb_build_object('km', 1)),
      jsonb_build_object('tabla', 'lecturas_km', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f007',
        'hecho_en', now(), 'datos', jsonb_build_object('vehiculo_id', tracto_otra, 'km', 999999, 'leido_en', now())),
      jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', tracto, 'hecho_en', now(),
        'datos', jsonb_build_object('km_actual', 1)),
      jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', tracto, 'hecho_en', now(),
        'datos', jsonb_build_object('color', 'rojo')),
      jsonb_build_object('tabla', 'bitacora', 'operacion', 'insert', 'id', '00000000-0000-7000-8000-00000000f008',
        'hecho_en', now(), 'datos', '{}'::jsonb),
      jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', tracto_otra, 'hecho_en', now(),
        'datos', jsonb_build_object('marca', 'hackeado')),
      jsonb_build_object('tabla', 'intervenciones', 'operacion', 'insert', 'id', 'no-es-uuid',
        'hecho_en', now(), 'datos', '{}'::jsonb)
    ));

  r := tt.sync_push(lote);
  SELECT string_agg(x->>'motivo', ' | ') INTO motivos FROM jsonb_array_elements(r->'rechazados') x;
  IF (r->>'aplicados')::int <> 8 OR jsonb_array_length(r->'rechazados') <> 7 OR jsonb_array_length(r->'conflictos') <> 1 THEN
    RAISE EXCEPTION 'SYNC: push esperaba 8 aplicados, 7 rechazados y 1 conflicto; obtuvo %', r;
  END IF;
  -- CAM-25: el índice señala el cambio que falló, contando desde 0, y no otro sobre la misma fila.
  IF (SELECT array_agg((x->>'indice')::int) FROM jsonb_array_elements(r->'rechazados') x)
     IS DISTINCT FROM (SELECT array_agg(n) FROM generate_series(jsonb_array_length(lote->'cambios') - 7, jsonb_array_length(lote->'cambios') - 1) n) THEN
    RAISE EXCEPTION 'SYNC: los rechazos no dicen qué cambio falló: %', r->'rechazados';
  END IF;
  IF NOT (r->'rechazados') @> '[{"regla": "RN-09"}]' THEN RAISE EXCEPTION 'SYNC: el update de un hecho no cita RN-09: %', motivos; END IF;
  IF motivos NOT LIKE '%vehiculo_id apunta a un registro que no existe o es de otra empresa%' THEN
    RAISE EXCEPTION 'SYNC: no se rechazó la referencia a un vehículo de otra empresa: %', motivos;
  END IF;
  IF motivos NOT LIKE '%campos que fija el servidor: km_actual%' OR motivos NOT LIKE '%campos desconocidos: color%' THEN
    RAISE EXCEPTION 'SYNC: no se rechazaron los campos protegidos o desconocidos: %', motivos;
  END IF;

  -- Lo aplicado quedó, lo rechazado no.
  SELECT km_actual INTO km_vigente FROM tt.vehiculos WHERE id = tracto;
  IF km_vigente <> 412900 THEN RAISE EXCEPTION 'SYNC: el km quedó en %', km_vigente; END IF;
  IF (SELECT marca FROM tt.vehiculos WHERE id = tracto) <> 'Marca A2' THEN RAISE EXCEPTION 'SYNC: no se aplicó el update'; END IF;
  IF (SELECT anulado_por FROM tt.intervenciones WHERE id = '00000000-0000-7000-8000-00000000f002') <> jefe THEN
    RAISE EXCEPTION 'SYNC: la intervención no quedó anulada por la jefa';
  END IF;
  IF (SELECT km FROM tt.intervenciones WHERE id = '00000000-0000-7000-8000-00000000f002') <> 412900 THEN
    RAISE EXCEPTION 'SYNC: el hecho se modificó';
  END IF;
  IF NOT (SELECT por_revisar FROM tt.instalaciones WHERE id = '00000000-0000-7000-8000-00000000f006') THEN
    RAISE EXCEPTION 'SYNC: la instalación en conflicto no quedó por revisar';
  END IF;
  IF (SELECT creado_por FROM tt.piezas WHERE id = '00000000-0000-7000-8000-00000000f003') <> jefe THEN
    RAISE EXCEPTION 'SYNC: creado_por no lo fijó el servidor';
  END IF;

  -- 2. Reenviar el mismo lote devuelve el mismo resultado y no aplica nada otra vez.
  SELECT count(*) INTO antes FROM tt.bitacora;
  r2 := tt.sync_push(lote);
  IF r2 <> r THEN RAISE EXCEPTION 'SYNC: el reenvío del lote dio otro resultado: %', r2; END IF;
  IF (SELECT count(*) FROM tt.bitacora) <> antes THEN RAISE EXCEPTION 'SYNC: el reenvío del lote escribió filas'; END IF;

  -- 3. Los mismos cambios en otro lote: cuentan como duplicados, no se aplican dos veces.
  r2 := tt.sync_push(jsonb_set(jsonb_set(lote, '{lote_id}', '"00000000-0000-7000-8000-00000000e002"'),
                               '{cambios}', (lote->'cambios') - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2 - 2));
  IF (r2->>'duplicados')::int <> 2 OR (r2->>'aplicados')::int <> 0 THEN
    RAISE EXCEPTION 'SYNC: los cambios repetidos debían contar como 2 duplicados: %', r2;
  END IF;

  -- 4. Un técnico no puede tocar el catálogo.
  PERFORM set_config('app.rol', 'tecnico', false);
  r2 := tt.sync_push(jsonb_build_object('lote_id', '00000000-0000-7000-8000-00000000e003',
    'dispositivo_id', '00000000-0000-7000-8000-00000000d001',
    'cambios', jsonb_build_array(jsonb_build_object('tabla', 'tipos_pieza', 'operacion', 'insert',
      'id', '00000000-0000-7000-8000-00000000f009', 'hecho_en', now(),
      'datos', jsonb_build_object('codigo', 'XXX', 'nombre', 'X', 'sistema', 'x')))));
  IF (r2->>'aplicados')::int <> 0 THEN RAISE EXCEPTION 'SYNC: un técnico modificó el catálogo'; END IF;
  PERFORM set_config('app.rol', 'jefe_taller', false);

  -- 5. Un celular no registrado para el usuario no puede enviar.
  BEGIN
    PERFORM tt.sync_push(jsonb_set(lote, '{dispositivo_id}', '"00000000-0000-7000-8000-00000000d999"'));
    RAISE EXCEPTION 'SYNC: aceptó un dispositivo no registrado';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL;
  END;
END $$;

-- 5b. RNF-02: gana el cambio que se hizo más tarde, aunque llegue primero; el otro queda en la bitácora.
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-000000000101', false),
       set_config('app.rol', 'jefe_taller', false);
DO $$
DECLARE
  veh uuid := '00000000-0000-7000-8000-000000001001'; r jsonb; antes bigint; v tt.vehiculos;
  base timestamptz := now() - interval '5 hours';
BEGIN
  -- Lo que esta prueba ya cambió se anotó con la hora de ahora.
  UPDATE tt.ediciones_campo SET hecho_en = now() - interval '10 hours' WHERE fila_id = veh;
  PERFORM tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d001', 'cambios',
    jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', base,
      'datos', '{"marca": "La de las 10"}'::jsonb))));
  SELECT seq INTO antes FROM tt.vehiculos WHERE id = veh;

  -- Llega después, pero se hizo una hora antes: pierde la marca y gana el modelo, que nadie más tocó.
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d001', 'cambios',
    jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', base - interval '1 hour',
      'datos', '{"marca": "La de las 9", "modelo": "M9"}'::jsonb))));
  SELECT * INTO v FROM tt.vehiculos WHERE id = veh;
  IF v.marca <> 'La de las 10' OR v.modelo <> 'M9' THEN RAISE EXCEPTION 'RNF-02: quedó % / %', v.marca, v.modelo; END IF;
  IF (r->>'aplicados')::int <> 1 OR r->'conflictos'->0->>'motivo' NOT LIKE '%marca%' THEN RAISE EXCEPTION 'RNF-02: respuesta %', r; END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.bitacora WHERE fila_id = veh AND operacion = 'DESCARTADO' AND despues = '{"marca": "La de las 9"}') THEN
    RAISE EXCEPTION 'RNF-02: el cambio que perdió no quedó en la bitácora';
  END IF;

  -- Si pierde todo, la fila avanza igual para que ese celular reciba el valor vigente.
  SELECT seq INTO antes FROM tt.vehiculos WHERE id = veh;
  PERFORM tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d001', 'cambios',
    jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', base - interval '2 hours',
      'datos', '{"marca": "La de las 8"}'::jsonb))));
  SELECT * INTO v FROM tt.vehiculos WHERE id = veh;
  IF v.marca <> 'La de las 10' OR v.seq <= antes THEN RAISE EXCEPTION 'RNF-02: % con seq % (antes %)', v.marca, v.seq, antes; END IF;

  -- Una edición en línea cuenta con la hora de ahora. Un reloj adelantado no gana para siempre.
  UPDATE tt.vehiculos SET marca = 'En línea' WHERE id = veh;
  PERFORM tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d001', 'cambios',
    jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', now() - interval '1 minute',
      'datos', '{"marca": "Tarde"}'::jsonb))));
  IF (SELECT marca FROM tt.vehiculos WHERE id = veh) <> 'En línea' THEN RAISE EXCEPTION 'RNF-02: un cambio viejo pisó uno en línea'; END IF;
  PERFORM tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d001', 'cambios',
    jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', now() + interval '3 days',
      'datos', '{"marca": "Reloj adelantado"}'::jsonb))));
  IF (SELECT hecho_en FROM tt.ediciones_campo WHERE fila_id = veh AND campo = 'marca') > now() THEN
    RAISE EXCEPTION 'RNF-02: se anotó una hora futura';
  END IF;
END $$;

-- 6. Pull: páginas completas, en orden, sin huecos, sin claves y solo de la empresa.
DO $$
DECLARE
  cursor_ bigint := 0; r jsonb; paginas int := 0; recibidas int := 0; visibles int; t text;
BEGIN
  LOOP
    r := tt.sync_pull(cursor_, 37);
    paginas := paginas + 1;
    SELECT recibidas + coalesce(sum(jsonb_array_length(v)), 0) INTO recibidas FROM jsonb_each(r->'cambios') e(k, v);
    IF (r->>'siguiente_cursor')::bigint < cursor_ THEN RAISE EXCEPTION 'SYNC: el cursor retrocedió'; END IF;
    IF jsonb_path_exists(r, '$.cambios.usuarios[*].hash_clave') THEN RAISE EXCEPTION 'SYNC: pull envió hash_clave'; END IF;
    IF jsonb_path_exists(r, '$.cambios.*[*] ? (@.empresa_id != "00000000-0000-7000-8000-000000000001")') THEN
      RAISE EXCEPTION 'SYNC: pull envió filas de otra empresa';
    END IF;
    cursor_ := (r->>'siguiente_cursor')::bigint;
    EXIT WHEN NOT (r->>'hay_mas')::boolean;
    IF paginas > 100 THEN RAISE EXCEPTION 'SYNC: pull no termina'; END IF;
  END LOOP;

  visibles := 0;
  FOREACH t IN ARRAY ARRAY['empresas','usuarios','vehiculos','acoples','posiciones','lecturas_km','tipos_pieza',
                           'plantillas_tarea','proveedores','precios_repuesto','piezas','instalaciones','tareas_programadas',
                           'intervenciones','novedades','fotos'] LOOP
    EXECUTE format('SELECT %s + count(*) FROM tt.%I', visibles, t) INTO visibles;
  END LOOP;
  IF recibidas <> visibles OR paginas < 2 THEN
    RAISE EXCEPTION 'SYNC: pull entregó % filas en % páginas; la empresa tiene %', recibidas, paginas, visibles;
  END IF;
  IF (tt.sync_pull(cursor_, 10)->>'hay_mas')::boolean OR tt.sync_pull(cursor_, 10)->'cambios' <> '{}' THEN
    RAISE EXCEPTION 'SYNC: después de la última página todavía llegan cambios';
  END IF;
END $$;

-- 7. La otra empresa no ve nada de lo anterior.
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000002', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-000000000201', false);
DO $$
DECLARE r jsonb := tt.sync_pull(0, 2000);
BEGIN
  IF r::text LIKE '%TDM101%' OR r::text LIKE '%00000000-0000-7000-8000-00000000f00%' THEN
    RAISE EXCEPTION 'SYNC: Carga de Prueba ve datos de Transportes Demo';
  END IF;
  IF jsonb_array_length(r->'cambios'->'vehiculos') <> 1 THEN RAISE EXCEPTION 'SYNC: Carga de Prueba debería ver 1 vehículo'; END IF;
  -- Y no puede enviar con el celular de la otra empresa.
  BEGIN
    PERFORM tt.sync_push('{"lote_id": "00000000-0000-7000-8000-00000000e009", "dispositivo_id": "00000000-0000-7000-8000-00000000d001", "cambios": []}');
    RAISE EXCEPTION 'SYNC: usó el celular de otra empresa';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL;
  END;
END $$;

-- 8. Plan individual: el dueño edita su catálogo y tiene un solo tractocamión; en una empresa, el jefe no edita el catálogo.
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-0000000000a1', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a2', false);
INSERT INTO tt.empresas (id, nombre, plan) VALUES ('00000000-0000-7000-8000-0000000000a1', 'Dueño', 'individual');
DO $$
BEGIN
  UPDATE tt.empresas SET documento_tipo = 'CC', documento = '1000000001' WHERE plan = 'individual';
  BEGIN
    UPDATE tt.empresas SET nit = '900123456-8' WHERE plan = 'individual';
    RAISE EXCEPTION 'CUENTA: un plan individual quedó con NIT';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    UPDATE tt.empresas SET documento = NULL WHERE plan = 'individual';
    RAISE EXCEPTION 'CUENTA: quedó el tipo de documento sin número';
  EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol)
VALUES ('00000000-0000-7000-8000-0000000000a2', '00000000-0000-7000-8000-0000000000a1', 'Dueño', 'dueno@x.co', 'jefe_taller');
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-0000000000a1';
BEGIN
  PERFORM tt.catalogo_inicial(emp);
  IF (SELECT count(*) FROM tt.plantillas_tarea) < 5 THEN RAISE EXCEPTION 'PLAN: sin catálogo inicial'; END IF;
  IF tt.sync_regla('plantillas_tarea', 'update', 'jefe_taller') IS NOT NULL THEN RAISE EXCEPTION 'PLAN: el dueño no edita su catálogo'; END IF;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'IND001'), (emp, 'remolque', 'IND002'), (emp, 'remolque', 'IND003');
  BEGIN
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'IND004');
    RAISE EXCEPTION 'PLAN: aceptó un segundo tractocamión';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL;
  END;
  UPDATE tt.vehiculos SET activo = false WHERE placa = 'IND001';
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'IND004');
  BEGIN
    UPDATE tt.vehiculos SET activo = true WHERE placa = 'IND001';
    RAISE EXCEPTION 'PLAN: reactivó un segundo tractocamión';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL;
  END;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'remolque', 'IND005'), (emp, 'remolque', 'IND006'), (emp, 'remolque', 'IND007');
  BEGIN
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'remolque', 'IND008');
    RAISE EXCEPTION 'PLAN: aceptó un sexto remolque';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL;
  END;
  UPDATE tt.vehiculos SET activo = false WHERE placa = 'IND005';
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'remolque', 'IND008');
END $$;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000002', false);
DO $$ BEGIN
  IF tt.sync_regla('plantillas_tarea', 'update', 'jefe_taller') IS NULL THEN RAISE EXCEPTION 'PLAN: un jefe de empresa editó el catálogo'; END IF;
END $$;

-- RF-43: cuántos vehículos hubo cada día. Se fijan las fechas a mano para no depender del día en que corre la prueba.
BEGIN;
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-0000000000c1'; dias text;
BEGIN
  PERFORM set_config('app.empresa_id', emp::text, true);
  INSERT INTO tt.empresas (id, nombre) VALUES (emp, 'Conteo');
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'CNT001'), (emp, 'tractocamion', 'CNT002'), (emp, 'bus', 'CNT003'), (emp, 'remolque', 'CNT004');
  IF (SELECT (con_motor, remolques) FROM tt.vehiculos_por_dia((now() AT TIME ZONE 'America/Bogota')::date, 'infinity'::date - 1)) IS DISTINCT FROM (3, 1) THEN
    RAISE EXCEPTION 'CONTEO: hoy no cuenta 3 con motor y 1 remolque';
  END IF;
  -- CNT002 entra el 10 de enero a las 11 p. m. de Bogotá, que en UTC ya es 11. CNT003 entra y sale el 12.
  RESET ROLE;
  UPDATE tt.periodos_vehiculo p SET desde = x.desde, hasta = x.hasta FROM tt.vehiculos v, (VALUES
    ('CNT001', timestamptz '2026-01-01 08:00-05', NULL::timestamptz), ('CNT002', '2026-01-10 23:00-05', '2026-01-20 09:00-05'),
    ('CNT003', '2026-01-12 08:00-05', '2026-01-12 17:00-05'), ('CNT004', '2026-01-05 08:00-05', NULL)) x(placa, desde, hasta)
  WHERE v.id = p.vehiculo_id AND v.placa = x.placa AND v.empresa_id = emp;
  SET LOCAL ROLE tt_app;
  SELECT string_agg(to_char(dia, 'DD') || ':' || con_motor || '+' || remolques, ' ' ORDER BY dia) INTO dias
  FROM tt.vehiculos_por_dia('2026-01-01', '2026-01-31') WHERE extract(day FROM dia) IN (1, 5, 9, 10, 12, 19, 20, 31);
  IF dias <> '01:1+0 05:1+1 09:1+1 10:2+1 12:2+1 19:2+1 20:1+1 31:1+1' THEN RAISE EXCEPTION 'CONTEO: por día %', dias; END IF;
  IF (SELECT count(*) FROM tt.vehiculos_por_dia('2026-01-01', '2026-01-31')) <> 31 THEN RAISE EXCEPTION 'CONTEO: faltan días'; END IF;
  -- Guardar otra vez el mismo estado no abre ni cierra nada; darlo de baja y volver a activarlo abre otro período.
  UPDATE tt.vehiculos SET activo = true WHERE empresa_id = emp AND placa = 'CNT001';
  UPDATE tt.vehiculos SET activo = false WHERE empresa_id = emp AND placa = 'CNT001';
  UPDATE tt.vehiculos SET activo = true WHERE empresa_id = emp AND placa = 'CNT001';
  IF (SELECT count(*) || '/' || count(hasta) FROM tt.periodos_vehiculo p JOIN tt.vehiculos v ON v.id = p.vehiculo_id WHERE v.placa = 'CNT001' AND v.empresa_id = emp) <> '2/1' THEN
    RAISE EXCEPTION 'CONTEO: períodos mal abiertos';
  END IF;
END $$;
ROLLBACK;

-- CAM-03: el pago del día 1. Los valores son los del ejemplo que aprobó el dueño.
BEGIN;
RESET ROLE;
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-0000000000c2'; ind uuid := '00000000-0000-7000-8000-0000000000c3'; caso record; r text;
BEGIN
  PERFORM set_config('app.empresa_id', emp::text, true);
  INSERT INTO tt.empresas (id, nombre, nit) VALUES (emp, 'Cobro', '900999001-1');
  UPDATE tt.suscripciones SET prueba_hasta = '2025-10-31' WHERE empresa_id = emp;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa)
  SELECT emp, CASE WHEN n <= 13 THEN 'tractocamion' ELSE 'remolque' END::tt.tipo_unidad, 'CBR' || lpad(n::text, 3, '0') FROM generate_series(1, 15) n;
  -- 10 desde antes; el 11 entra el 10 de enero. El 12 reemplaza en febrero al 1, y el 13 entra el 20 de febrero y sale el 25.
  UPDATE tt.periodos_vehiculo p SET desde = coalesce(x.desde, '2025-11-05 08:00-05'), hasta = x.hasta
  FROM tt.vehiculos v LEFT JOIN (VALUES
    ('CBR001', NULL::timestamptz, timestamptz '2026-02-10 08:00-05'), ('CBR011', '2026-01-10 15:00-05', NULL),
    ('CBR012', '2026-02-12 08:00-05', NULL), ('CBR013', '2026-02-20 08:00-05', '2026-02-25 08:00-05'),
    ('CBR014', '2026-03-31 23:30-05', NULL), ('CBR015', '2026-04-10 08:00-05', NULL)) x(placa, desde, hasta) ON x.placa = v.placa
  WHERE v.id = p.vehiculo_id AND v.empresa_id = emp;
  FOR caso IN SELECT * FROM (VALUES
    (date '2025-11-01', NULL),                             -- antes del primer vehículo
    ('2025-12-01', '10x600000 260x520000'),                -- cuenta nueva: 26 de 30 días de 10 vehículos, y diciembre
    ('2026-01-01', '10x600000'),
    ('2026-02-01', '11x660000 22x42581'),                  -- el ejemplo: $ 702.581
    ('2026-03-01', '11x660000 9x19286'),                   -- reemplazar no suma; el 13 se cobra del 20 al 28
    ('2026-04-01', '11x660000 1x15000 1x484'),             -- un remolque a las 11:30 p. m. del 31 de marzo
    ('2026-05-01', '11x660000 2x30000 21x10500')) c(mes, espera) LOOP
    SELECT string_agg(cantidad || 'x' || valor, ' ') INTO r FROM tt.cobro_del_mes(caso.mes);
    IF r IS DISTINCT FROM caso.espera THEN RAISE EXCEPTION 'COBRO %: esperaba %, dio %', caso.mes, caso.espera, r; END IF;
  END LOOP;
  -- Un precio nuevo vale desde su mes; los días anteriores se cobran con el precio de su mes.
  INSERT INTO tt.precios VALUES ('2026-02-01', 70000, 20000, 65000);
  SELECT string_agg(valor::text, ' ') INTO r FROM tt.cobro_del_mes('2026-02-01');
  IF r <> '770000 42581' THEN RAISE EXCEPTION 'COBRO: con precio nuevo %', r; END IF;
  SELECT string_agg(valor::text, ' ') INTO r FROM tt.cobro_del_mes('2026-01-01');
  IF r <> '600000' THEN RAISE EXCEPTION 'COBRO: el precio nuevo cambió un mes pasado: %', r; END IF;
  BEGIN
    PERFORM tt.cobro_del_mes((now() + interval '40 days')::date);
    RAISE EXCEPTION 'COBRO: calculó un mes que no ha empezado';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL; END;

  -- Plan individual: un solo valor, con o sin remolques. Se creó el 17 de enero.
  PERFORM set_config('app.empresa_id', ind::text, true);
  INSERT INTO tt.empresas (id, nombre, plan, creado_en) VALUES (ind, 'Cobro individual', 'individual', '2026-01-17 20:00-05');
  IF (SELECT prueba_hasta FROM tt.suscripciones WHERE empresa_id = ind) <> '2026-02-15' THEN RAISE EXCEPTION 'COBRO: la prueba no dura 30 días'; END IF;
  UPDATE tt.suscripciones SET prueba_hasta = '2026-01-16' WHERE empresa_id = ind;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (ind, 'tractocamion', 'CBI001'), (ind, 'remolque', 'CBI002');
  SELECT string_agg(coalesce((SELECT string_agg(cantidad || 'x' || valor, ' ') FROM tt.cobro_del_mes(m::date)), '-'), ' | ' ORDER BY m) INTO r
  FROM generate_series(timestamp '2026-01-01', '2026-03-01', interval '1 month') m;
  IF r <> '- | 1x65000 15x29032 | 1x65000' THEN RAISE EXCEPTION 'COBRO: individual %', r; END IF;
  SET LOCAL ROLE tt_app;
  IF (SELECT count(*) FROM tt.cobro_del_mes('2026-02-01')) <> 2 THEN RAISE EXCEPTION 'COBRO: la aplicación no puede consultarlo'; END IF;
  BEGIN
    UPDATE tt.precios SET motor = 0;
    RAISE EXCEPTION 'COBRO: la aplicación cambió los precios';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
ROLLBACK;

-- RF-44: prueba gratis, pago anual, pagos y cuenta limitada.
BEGIN;
RESET ROLE;
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-0000000000c2'; caso record; r text;
BEGIN
  PERFORM set_config('app.empresa_id', emp::text, true);
  INSERT INTO tt.empresas (id, nombre, nit) VALUES (emp, 'Cobro', '900999001-1');
  -- Gratis hasta el 21 de enero de 2025. 2 tractocamiones y un remolque desde antes.
  UPDATE tt.suscripciones SET prueba_hasta = '2025-01-21' WHERE empresa_id = emp;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa)
  VALUES (emp, 'tractocamion', 'ANO001'), (emp, 'tractocamion', 'ANO002'), (emp, 'remolque', 'ANO003'), (emp, 'tractocamion', 'ANO004'), (emp, 'remolque', 'ANO005');
  UPDATE tt.periodos_vehiculo p SET desde = x.desde, hasta = x.hasta
  FROM tt.vehiculos v JOIN (VALUES
    ('ANO001', timestamptz '2024-12-23 08:00-05', NULL::timestamptz), ('ANO002', '2024-12-23 08:00-05', '2025-07-15 08:00-05'),
    ('ANO003', '2024-12-23 08:00-05', NULL),
    ('ANO004', '2025-05-22 08:00-05', NULL),               -- durante el año pagado
    ('ANO005', '2025-08-10 08:00-05', NULL)) x(placa, desde, hasta) ON x.placa = v.placa
  WHERE v.id = p.vehiculo_id AND v.empresa_id = emp;
  INSERT INTO tt.anos_pagados VALUES (emp, '2025-03-01');
  FOR caso IN SELECT * FROM (VALUES
    (date '2025-01-01', NULL),
    ('2025-02-01', '2x120000 1x15000 20x38710 10x4839'),   -- febrero y del 22 al 31 de enero
    ('2025-03-01', '2x1200000 1x150000'),                  -- el año: 10 meses
    ('2025-04-01', NULL),
    ('2025-06-01', '1x450000 10x16129'),                   -- 9 meses que faltan y del 22 al 31 de mayo, con el descuento
    ('2025-07-01', NULL),
    ('2025-08-01', NULL),                                  -- dar de baja no devuelve
    ('2025-09-01', '1x75000 22x8871'),
    ('2026-03-01', '2x120000 2x30000')) c(mes, espera) LOOP   -- sin renovar, sigue mes a mes
    SELECT string_agg(cantidad || 'x' || valor, ' ') INTO r FROM tt.cobro_del_mes(caso.mes);
    IF r IS DISTINCT FROM caso.espera THEN RAISE EXCEPTION 'ANUAL %: esperaba %, dio %', caso.mes, caso.espera, r; END IF;
  END LOOP;
  INSERT INTO tt.anos_pagados VALUES (emp, '2026-03-01');
  SELECT string_agg(cantidad || 'x' || valor, ' ') INTO r FROM tt.cobro_del_mes('2026-03-01');
  IF r <> '2x1200000 2x300000' THEN RAISE EXCEPTION 'ANUAL: renovación %', r; END IF;

  -- Cómo va la cuenta en cada fecha, con la aplicación. Febrero cuesta 178.549.
  SET LOCAL ROLE tt_app;
  FOR caso IN SELECT * FROM (VALUES
    (date '2025-01-21', 0, 'prueba 0 -'), ('2025-01-22', 0, 'al_dia 0 -'), ('2025-02-01', 0, 'por_pagar 178549 2025-02-10'),
    ('2025-02-10', 100000, 'por_pagar 78549 2025-02-10'), ('2025-02-11', 0, 'limitada 78549 2025-02-10'),
    ('2025-02-11', 78549, 'al_dia 0 -'), ('2025-03-05', 0, 'por_pagar 1350000 2025-03-10'),
    -- Un pago de más queda a favor del siguiente cobro.
    ('2025-03-05', 1400000, 'al_dia 0 -'), ('2025-06-02', 0, 'por_pagar 416129 2025-06-10')) c(dia, paga, espera) LOOP
    IF caso.paga > 0 THEN
      RESET ROLE;
      INSERT INTO tt.pagos (empresa_id, valor, medio, referencia, recibido_el) VALUES (emp, caso.paga, 'pse', 'P' || caso.paga, caso.dia);
      SET LOCAL ROLE tt_app;
    END IF;
    SELECT concat_ws(' ', estado, debe, coalesce(pagar_hasta::text, '-')) INTO r FROM tt.estado_cuenta(caso.dia);
    IF r IS DISTINCT FROM caso.espera THEN RAISE EXCEPTION 'ESTADO %: esperaba %, dio %', caso.dia, caso.espera, r; END IF;
  END LOOP;
  -- Un cobro hecho no cambia, aunque cambie el precio.
  RESET ROLE;
  INSERT INTO tt.precios VALUES ('2025-02-01', 1, 1, 1);
  SET LOCAL ROLE tt_app;
  IF (SELECT valor FROM tt.cobros WHERE mes = '2025-02-01') <> 178549 OR (SELECT debe FROM tt.estado_cuenta('2025-06-02')) <> 416129 THEN
    RAISE EXCEPTION 'ESTADO: cambió un cobro que ya estaba hecho';
  END IF;
  BEGIN
    PERFORM tt.exigir_al_dia();
    RAISE EXCEPTION 'ESTADO: dejó registrar a una cuenta limitada';
  EXCEPTION WHEN SQLSTATE 'TT402' THEN NULL; END;
  -- La aplicación no se anota pagos ni alarga la prueba.
  FOREACH r IN ARRAY ARRAY['UPDATE tt.suscripciones SET prueba_hasta = ''2099-01-01''', 'DELETE FROM tt.cobros',
    'INSERT INTO tt.pagos (empresa_id, valor, medio, referencia, recibido_el) VALUES (tt.empresa_actual(), 1, ''pse'', ''x'', now())',
    'INSERT INTO tt.anos_pagados VALUES (tt.empresa_actual(), ''2027-01-01'')',
    'SELECT tt.anotar_pago(''900999001-1'', 1, ''pse'', ''x'', ''2026-01-01'')', 'SELECT tt.pagar_por_ano(''900999001-1'', ''2026-01-01'')'] LOOP
    BEGIN
      EXECUTE r;
      RAISE EXCEPTION 'ESTADO: la aplicación pudo hacer %', r;
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  END LOOP;
  -- Otra empresa no ve nada de esta.
  PERFORM set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', true);
  IF EXISTS (SELECT 1 FROM tt.pagos) OR EXISTS (SELECT 1 FROM tt.cobros WHERE empresa_id = emp) THEN RAISE EXCEPTION 'ESTADO: se ven los pagos de otra'; END IF;
  IF (SELECT estado FROM tt.estado_cuenta()) <> 'prueba' THEN RAISE EXCEPTION 'ESTADO: una cuenta nueva no está en prueba'; END IF;
  RESET ROLE;

  -- Lo que usa el dueño.
  BEGIN
    PERFORM tt.anotar_pago('900999001-1', 5, 'pse', 'P100000', '2025-02-10');
    RAISE EXCEPTION 'PAGO: se anotó dos veces';
  EXCEPTION WHEN unique_violation THEN NULL; END;
  BEGIN
    PERFORM tt.anotar_pago('1', 5, 'pse', 'otra', '2025-02-10');
    RAISE EXCEPTION 'PAGO: se anotó a una cuenta que no existe';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL; END;
  DELETE FROM tt.anos_pagados WHERE empresa_id = emp; DELETE FROM tt.cobros WHERE empresa_id = emp;
  DELETE FROM tt.pagos WHERE empresa_id = emp; DELETE FROM tt.precios WHERE desde = '2025-02-01';
  UPDATE tt.periodos_vehiculo SET desde = '2024-12-23 08:00-05', hasta = NULL WHERE empresa_id = emp; -- 3 con motor y 2 remolques
  UPDATE tt.suscripciones SET prueba_hasta = date_trunc('month', now() AT TIME ZONE 'America/Bogota')::date - 2 WHERE empresa_id = emp;
  PERFORM tt.estado_cuenta();
  r := tt.pagar_por_ano('900999001-1', date_trunc('month', now() AT TIME ZONE 'America/Bogota')::date);
  IF (SELECT lineas->0->>'valor' FROM tt.cobros WHERE empresa_id = emp ORDER BY mes DESC LIMIT 1) <> '1800000' THEN RAISE EXCEPTION 'ANUAL: %', r; END IF;
  BEGIN
    PERFORM tt.pagar_por_ano('900999001-1', (date_trunc('month', now() AT TIME ZONE 'America/Bogota') + interval '1 month')::date);
    RAISE EXCEPTION 'ANUAL: dos años encima';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL; END;
  r := tt.anotar_pago('900999001-1', 9000000, 'transferencia', ' T-1 ', (now() AT TIME ZONE 'America/Bogota')::date);
  IF r NOT LIKE '%Debe $ 0 (al_dia)' THEN RAISE EXCEPTION 'PAGO: %', r; END IF;
END $$;
ROLLBACK;

-- 9. Suspensión: pasar a neumática cambia ballestas por bolsas de aire, cierra lo que tenían abierto y no pierde historial.
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-000000000101', false), set_config('app.rol', 'jefe_taller', false);
DO $$
DECLARE v uuid := '00000000-0000-7000-8000-000000001002'; n int; t uuid; r jsonb; bal uuid; pieza uuid;
BEGIN
  SELECT id INTO bal FROM tt.posiciones WHERE vehiculo_id = v AND codigo = 'T2-I-BAL';
  INSERT INTO tt.piezas (empresa_id, tipo_pieza_id, codigo) SELECT empresa_id, id, 'SUS-1' FROM tt.tipos_pieza WHERE codigo = 'BAL' RETURNING id INTO pieza;
  INSERT INTO tt.instalaciones (empresa_id, pieza_id, posicion_id, desde, km_desde)
  VALUES ('00000000-0000-7000-8000-000000000001', pieza, bal, now() - interval '9 days', 150000);
  UPDATE tt.vehiculos SET suspension = 'neumatica', combustible = 'gas' WHERE id = v;
  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v AND activo;
  IF n <> 69 THEN RAISE EXCEPTION 'EQUIPO: neumática a gas debería tener 69 posiciones, hay %', n; END IF;
  IF EXISTS (SELECT 1 FROM tt.tareas_programadas x JOIN tt.posiciones p ON p.id = x.posicion_id
             WHERE p.vehiculo_id = v AND NOT p.activo AND x.estado IN ('pendiente', 'asignada')) THEN
    RAISE EXCEPTION 'EQUIPO: quedaron tareas en posiciones que ya no existen';
  END IF;
  IF (SELECT motivo_retiro FROM tt.instalaciones WHERE posicion_id = bal) IS NULL THEN RAISE EXCEPTION 'EQUIPO: la ballesta sigue instalada'; END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.tareas_programadas x JOIN tt.posiciones p ON p.id = x.posicion_id
                 WHERE p.vehiculo_id = v AND p.codigo = 'T2-I-BOL' AND x.estado = 'pendiente') THEN
    RAISE EXCEPTION 'EQUIPO: la bolsa de aire no tiene tareas';
  END IF;
  UPDATE tt.vehiculos SET suspension = 'ballesta', combustible = 'diesel' WHERE id = v;
  IF (SELECT count(*) FROM tt.posiciones WHERE vehiculo_id = v AND activo) <> 77 THEN RAISE EXCEPTION 'EQUIPO: no volvió a 77'; END IF;

  -- 10. RF-26: crear, reprogramar y cancelar una tarea por sincronización.
  INSERT INTO tt.dispositivos (id, empresa_id, usuario_id) VALUES ('00000000-0000-7000-8000-00000000d0c1',
    '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000000101') ON CONFLICT DO NOTHING;
  t := tt.uuid_v7();
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', '00000000-0000-7000-8000-00000000d0c1', 'cambios', jsonb_build_array(
    jsonb_build_object('id', t, 'tabla', 'tareas_programadas', 'operacion', 'insert', 'datos', jsonb_build_object('vehiculo_id', v, 'posicion_id', bal,
      'plantilla_id', (SELECT id FROM tt.plantillas_tarea WHERE codigo = 'T-INS-BAL'), 'vence_km', 170000, 'asignada_a', '00000000-0000-7000-8000-000000000102')),
    jsonb_build_object('id', t, 'tabla', 'tareas_programadas', 'operacion', 'update', 'datos', jsonb_build_object('vence_km', 180000)),
    jsonb_build_object('id', tt.uuid_v7(), 'tabla', 'tareas_programadas', 'operacion', 'insert', 'datos', jsonb_build_object('vehiculo_id', v,
      'plantilla_id', (SELECT id FROM tt.plantillas_tarea WHERE codigo = 'T-INS-BAL'))),
    jsonb_build_object('id', tt.uuid_v7(), 'tabla', 'tareas_programadas', 'operacion', 'insert', 'datos', jsonb_build_object(
      'vehiculo_id', '00000000-0000-7000-8000-000000001001', 'posicion_id', bal, 'vence_km', 1,
      'plantilla_id', (SELECT id FROM tt.plantillas_tarea WHERE codigo = 'T-INS-BAL'))),
    jsonb_build_object('id', t, 'tabla', 'tareas_programadas', 'operacion', 'update', 'datos', jsonb_build_object('estado', 'cancelada')),
    jsonb_build_object('id', t, 'tabla', 'tareas_programadas', 'operacion', 'update', 'datos',
      jsonb_build_object('estado', 'cancelada', 'motivo_cancelacion', 'Repetida')),
    jsonb_build_object('id', t, 'tabla', 'tareas_programadas', 'operacion', 'update', 'datos', jsonb_build_object('vence_km', 1)))));
  IF (r->>'aplicados')::int <> 3 OR jsonb_array_length(r->'rechazados') <> 4 THEN RAISE EXCEPTION 'TAREAS: %', r; END IF;
  IF (SELECT (estado, vence_km, motivo_cancelacion)::text FROM tt.tareas_programadas WHERE id = t) <> '(cancelada,180000,Repetida)' THEN
    RAISE EXCEPTION 'TAREAS: no quedó cancelada';
  END IF;
END $$;

-- RF-26: lo que alguien canceló no vuelve solo al cambiar el equipo ni el catálogo; lo que canceló el sistema, sí.
DO $$
DECLARE v uuid := '00000000-0000-7000-8000-000000001002'; pl uuid; n int;
BEGIN
  SELECT id INTO pl FROM tt.plantillas_tarea WHERE codigo = 'T-REV-EMB' AND empresa_id = '00000000-0000-7000-8000-000000000001';
  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'No aplica'
  WHERE vehiculo_id = v AND plantilla_id = pl AND estado IN ('pendiente', 'asignada');
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n = 0 THEN RAISE EXCEPTION 'TAREAS: no había revisión de embrague para cancelar'; END IF;
  UPDATE tt.vehiculos SET suspension = 'neumatica' WHERE id = v;
  UPDATE tt.vehiculos SET suspension = 'ballesta' WHERE id = v;
  UPDATE tt.plantillas_tarea SET intervalo_km = intervalo_km + 1 WHERE id = pl;
  PERFORM tt.programar_iniciales(v);
  IF EXISTS (SELECT 1 FROM tt.tareas_programadas WHERE vehiculo_id = v AND plantilla_id = pl AND estado IN ('pendiente', 'asignada')) THEN
    RAISE EXCEPTION 'TAREAS: una tarea cancelada volvió sola';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t JOIN tt.posiciones p ON p.id = t.posicion_id
                 WHERE p.vehiculo_id = v AND p.codigo = 'T2-I-BAL' AND t.estado = 'pendiente') THEN
    RAISE EXCEPTION 'TAREAS: al volver a ballesta no se programaron sus tareas';
  END IF;
END $$;

RESET ROLE;
-- 11. Desgaste: nada sale con menos de 5 empresas que aceptaron, aunque se pida, y la API no puede consultarlo.
DO $$
DECLARE i int; emp uuid; veh uuid; pos uuid; pza uuid; tip uuid; k int;
BEGIN
  IF has_function_privilege('tt_app', 'tt.desgaste_agregado(int, int)', 'EXECUTE') THEN RAISE EXCEPTION 'DESGASTE: la API puede consultarlo'; END IF;
  FOR i IN 1..5 LOOP
    INSERT INTO tt.empresas (nombre, comparte_desgaste) VALUES ('Desgaste ' || i, i < 5) RETURNING id INTO emp;
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa, configuracion) VALUES (emp, 'tractocamion', 'DES00' || i, '3S2') RETURNING id INTO veh;
    PERFORM tt.instanciar_posiciones(veh);
    SELECT id INTO pos FROM tt.posiciones WHERE vehiculo_id = veh AND codigo = 'T1-I-LLA';
    INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion) VALUES (emp, 'LLA', 'Llanta', 'ruedas', 'LLA') RETURNING id INTO tip;
    FOR k IN 1..8 LOOP
      INSERT INTO tt.piezas (empresa_id, tipo_pieza_id, marca) VALUES (emp, tip, CASE k % 2 WHEN 0 THEN 'Marca Z' ELSE ' marca z ' END) RETURNING id INTO pza;
      INSERT INTO tt.instalaciones (empresa_id, pieza_id, posicion_id, desde, km_desde, hasta, km_hasta, motivo_retiro)
      VALUES (emp, pza, pos, now() - interval '90 days', 1000, now(), 1000 + k * 10000, 'Desgaste');
    END LOOP;
  END LOOP;
  IF EXISTS (SELECT 1 FROM tt.desgaste_agregado(1, 1)) THEN RAISE EXCEPTION 'DESGASTE: salió un promedio de 4 empresas'; END IF;
  UPDATE tt.empresas SET comparte_desgaste = true WHERE nombre = 'Desgaste 5';
  IF (SELECT (marca, empresas, piezas, km_mediana)::text FROM tt.desgaste_agregado()) IS DISTINCT FROM '("MARCA Z",5,40,45000)' THEN
    RAISE EXCEPTION 'DESGASTE: promedio equivocado: %', (SELECT x::text FROM tt.desgaste_agregado() x);
  END IF;
  UPDATE tt.empresas SET comparte_desgaste = false WHERE nombre = 'Desgaste 1';
  IF EXISTS (SELECT 1 FROM tt.desgaste_agregado()) THEN RAISE EXCEPTION 'DESGASTE: retirar el permiso no tuvo efecto'; END IF;
END $$;

-- 12. RF-37: camiones y buses. Cada uno con sus posiciones, sus tareas y sin remolque.
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-000000000001'; cam uuid; bus uuid; r text; k int;
BEGIN
  -- Remolques de 3 ejes (CAM-07).
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa, configuracion) VALUES (emp, 'remolque', 'REM003', 'S3') RETURNING id INTO cam;
  PERFORM tt.instanciar_posiciones(cam);
  IF (SELECT count(*) FROM tt.posiciones WHERE vehiculo_id = cam AND tipo = 'LLA' AND activo) <> 12 THEN RAISE EXCEPTION 'un remolque de 3 ejes lleva 12 llantas'; END IF;
  UPDATE tt.vehiculos SET configuracion = '3S2' WHERE id = cam;
  IF (SELECT count(*) FROM tt.posiciones WHERE vehiculo_id = cam AND tipo = 'LLA' AND activo) <> 8 OR EXISTS (SELECT 1 FROM tt.posiciones WHERE vehiculo_id = cam AND eje = 3 AND activo) THEN
    RAISE EXCEPTION 'al pasar a 2 ejes se apagan las piezas del eje 3'; END IF;
  UPDATE tt.vehiculos SET configuracion = 'S3' WHERE id = cam;
  IF (SELECT count(*) FROM tt.posiciones WHERE vehiculo_id = cam AND tipo = 'LLA' AND activo) <> 12 THEN RAISE EXCEPTION 'al volver a 3 ejes se encienden'; END IF;
  BEGIN
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa, configuracion) VALUES (emp, 'tractocamion', 'TRA003', 'S3') RETURNING id INTO cam;
    PERFORM tt.instanciar_posiciones(cam);
    RAISE EXCEPTION 'un tractocamión no puede ser S3';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL; END;

  INSERT INTO tt.vehiculos (empresa_id, tipo, placa, configuracion, frenos, combustible) VALUES (emp, 'camion', 'CAM001', 'C2S', 'hidraulico', 'gasolina') RETURNING id INTO cam;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa, configuracion, suspension) VALUES (emp, 'bus', 'BUS001', 'B2', 'neumatica') RETURNING id INTO bus;
  PERFORM tt.ajustar_posiciones(cam), tt.ajustar_posiciones(bus);
  SELECT string_agg(codigo, ',' ORDER BY codigo) INTO r FROM tt.posiciones WHERE vehiculo_id = cam AND codigo IN ('T-HID', 'T-AIR', 'T-MOT-CHI', 'T-MOT-POS', 'T-MOT-INY', 'T-QUI', 'T2-I-LLA');
  IF r <> 'T-HID,T-MOT-CHI,T-MOT-INY,T2-I-LLA' THEN RAISE EXCEPTION 'CAMION: posiciones %', r; END IF;
  SELECT string_agg(codigo, ',' ORDER BY codigo) INTO r FROM tt.posiciones WHERE vehiculo_id = bus AND codigo IN ('T-PUE', 'T-SAL-EQU', 'T1-I-BOL', 'T1-I-BAL', 'T2-D-BOL', 'T-QUI', 'T-HID');
  IF r <> 'T-PUE,T-SAL-EQU,T1-I-BOL,T2-D-BOL' THEN RAISE EXCEPTION 'BUS: posiciones %', r; END IF;
  SELECT string_agg(DISTINCT p.codigo, ',') INTO r FROM tt.tareas_programadas t JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.vehiculo_id IN (cam, bus) AND p.codigo LIKE 'T-ACE-%' AND p.codigo NOT IN ('T-ACE-CAJ', 'T-ACE-DIF');
  IF r <> 'T-ACE-LIG' THEN RAISE EXCEPTION 'CAMION: cambio de aceite %', r; END IF;
  IF EXISTS (SELECT 1 FROM tt.tareas_programadas t JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id JOIN tt.vehiculos v ON v.id = t.vehiculo_id
             WHERE v.tipo = 'tractocamion' AND p.codigo = 'T-ACE-LIG') THEN RAISE EXCEPTION 'CAMION: su aceite llegó a un tracto'; END IF;
  -- El requinteo que sigue a un cambio de llanta es el de su tipo.
  WITH pz AS (INSERT INTO tt.piezas (empresa_id, tipo_pieza_id, codigo) SELECT emp, id, 'CAM-LL' FROM tt.tipos_pieza WHERE empresa_id = emp AND codigo = 'LLA' RETURNING id)
  INSERT INTO tt.intervenciones (empresa_id, vehiculo_id, posicion_id, tipo, pieza_entra_id, km, realizado_en, realizado_por)
  SELECT emp, cam, p.id, 'cambio_pieza', pz.id, 100, now(), '00000000-0000-7000-8000-000000000102' FROM pz, tt.posiciones p WHERE p.vehiculo_id = cam AND p.codigo = 'T2-I-LLA';
  SELECT string_agg(p.codigo, ',') INTO r FROM tt.tareas_programadas t JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id WHERE t.vehiculo_id = cam AND p.disparador IS NOT NULL;
  IF r IS DISTINCT FROM 'T-REQ-LIG' THEN RAISE EXCEPTION 'CAMION: requinteo %', r; END IF;
  -- Cambiar de ejes: las posiciones que ya no van se apagan.
  UPDATE tt.vehiculos SET configuracion = 'C2' WHERE id = cam;
  SELECT count(*) INTO k FROM tt.posiciones WHERE vehiculo_id = cam AND activo AND codigo LIKE 'T2-_-LLA%';
  IF k <> 4 THEN RAISE EXCEPTION 'CAMION: con llantas dobles atrás hay % llantas', k; END IF;
  BEGIN
    UPDATE tt.vehiculos SET configuracion = 'B2' WHERE id = cam;
    RAISE EXCEPTION 'CAMION: aceptó una configuración de bus';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL;
  END;
  BEGIN
    INSERT INTO tt.acoples (empresa_id, tracto_id, remolque_id) VALUES (emp, cam, '00000000-0000-7000-8000-000000001004');
    RAISE EXCEPTION 'CAMION: enganchó un remolque';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL;
  END;
  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, leido_en) VALUES (emp, bus, 5000, 120, now());
END $$;

-- CAM-19: papeles, compras por aprobar y gastos. Quién los escribe, quién los recibe y qué no se puede cambiar.
BEGIN;
SET LOCAL ROLE tt_app;
DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-000000000001';
  adm uuid; jefe uuid; tec uuid; con uuid; v uuid; ajeno uuid;
  disp uuid; r jsonb; q record; n int;
  lic uuid := gen_random_uuid(); soat uuid := gen_random_uuid(); s1 uuid := gen_random_uuid(); s2 uuid := gen_random_uuid(); g uuid := gen_random_uuid();
BEGIN
  PERFORM set_config('app.empresa_id', emp::text, true);
  SELECT id INTO adm FROM tt.usuarios WHERE rol = 'administrador' LIMIT 1;
  SELECT id INTO jefe FROM tt.usuarios WHERE rol = 'jefe_taller' LIMIT 1;
  SELECT id INTO tec FROM tt.usuarios WHERE rol = 'tecnico' LIMIT 1;
  SELECT id, conductor_id INTO v, con FROM tt.vehiculos WHERE conductor_id IS NOT NULL LIMIT 1;
  -- rol, tabla, operación, id, datos y si debe pasar. En orden: cada fila cuenta con las anteriores.
  FOR q IN SELECT * FROM (VALUES
    (1, 'jefe_taller', jefe, 'documentos', 'insert', soat, jsonb_build_object('vehiculo_id', v, 'tipo', 'soat', 'numero', 'A1', 'vence', '2027-01-10'), true),
    (2, 'administrador', adm, 'documentos', 'insert', lic, jsonb_build_object('usuario_id', con, 'tipo', 'licencia', 'vence', '2027-02-10'), true),
    (3, 'administrador', adm, 'documentos', 'insert', gen_random_uuid(), jsonb_build_object('usuario_id', con, 'tipo', 'licencia', 'numero', '123', 'vence', '2027-02-10'), false),
    (4, 'administrador', adm, 'documentos', 'insert', gen_random_uuid(), jsonb_build_object('vehiculo_id', v, 'tipo', 'otro', 'vence', '2027-02-10'), false),
    (5, 'tecnico', tec, 'documentos', 'update', soat, '{"vence": "2030-01-01"}'::jsonb, false),
    (6, 'tecnico', tec, 'solicitudes', 'insert', s1, '{"descripcion": "Compresor", "valor_cop": 900000}'::jsonb, true),
    (7, 'tecnico', tec, 'solicitudes', 'insert', s2, '{"descripcion": "Bombillos", "valor_cop": 40000}'::jsonb, true),
    (8, 'conductor', con, 'solicitudes', 'insert', gen_random_uuid(), '{"descripcion": "x"}'::jsonb, false),
    (9, 'tecnico', tec, 'solicitudes', 'insert', gen_random_uuid(), jsonb_build_object('descripcion', 'x', 'pedido_por', jefe), false),
    (10, 'tecnico', tec, 'solicitudes', 'update', s1, '{"estado": "aprobada"}'::jsonb, false),
    (11, 'jefe_taller', jefe, 'solicitudes', 'update', s1, '{"estado": "aprobada"}'::jsonb, false),
    (12, 'administrador', adm, 'solicitudes', 'update', s1, '{"estado": "rechazada"}'::jsonb, false),
    (13, 'administrador', adm, 'solicitudes', 'update', s1, '{"estado": "comprada"}'::jsonb, false),
    (14, 'administrador', adm, 'solicitudes', 'update', s1, '{"estado": "aprobada"}'::jsonb, true),
    (15, 'jefe_taller', jefe, 'solicitudes', 'update', s1, '{"valor_cop": 9000000}'::jsonb, false),
    (16, 'administrador', adm, 'solicitudes', 'update', s1, '{"estado": "rechazada", "respuesta": "no"}'::jsonb, false),
    (17, 'jefe_taller', jefe, 'solicitudes', 'update', s1, '{"estado": "comprada"}'::jsonb, true),
    (18, 'jefe_taller', jefe, 'gastos', 'insert', g, jsonb_build_object('vehiculo_id', v, 'categoria', 'grua', 'valor_cop', 500000, 'fecha', '2026-12-20'), true),
    (19, 'tecnico', tec, 'gastos', 'insert', gen_random_uuid(), '{"categoria": "grua", "valor_cop": 1, "fecha": "2026-12-20"}'::jsonb, false),
    (20, 'administrador', adm, 'gastos', 'update', g, '{"valor_cop": 1}'::jsonb, false),
    (21, 'administrador', adm, 'gastos', 'anular', g, '{"motivo_anulacion": "Repetido"}'::jsonb, true),
    (22, 'administrador', adm, 'vehiculos', 'update', v, '{"parado_desde": "2026-12-20", "parado_motivo": "Motor"}'::jsonb, true)
  ) x(orden, rol, quien, tabla, op, id, datos, pasa) ORDER BY orden LOOP
    IF q.orden = 6 THEN
      PERFORM set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
      UPDATE tt.empresas SET aprobar_desde = 100000 WHERE id = emp;
    END IF;
    PERFORM set_config('app.usuario_id', q.quien::text, true), set_config('app.rol', q.rol, true);
    disp := gen_random_uuid();
    INSERT INTO tt.dispositivos (id, empresa_id, usuario_id) VALUES (disp, emp, q.quien);
    r := tt.sync_push(jsonb_build_object('lote_id', gen_random_uuid(), 'dispositivo_id', disp, 'cambios',
      jsonb_build_array(jsonb_build_object('tabla', q.tabla, 'operacion', q.op, 'id', q.id, 'datos', q.datos))));
    IF (jsonb_array_length(r->'rechazados') = 0) <> q.pasa THEN RAISE EXCEPTION 'ADMIN %: % % %', q.orden, q.rol, q.tabla, r; END IF;
  END LOOP;
  IF (SELECT (estado, pedido_por, respondida_por)::text FROM tt.solicitudes WHERE id = s1) <> ROW('comprada', tec, adm)::text THEN RAISE EXCEPTION 'ADMIN: quién pidió y quién aprobó'; END IF;
  IF (SELECT estado FROM tt.solicitudes WHERE id = s2) <> 'aprobada' THEN RAISE EXCEPTION 'ADMIN: una compra pequeña no se aprobó sola'; END IF;

  -- Lo que recibe cada rol.
  FOR q IN SELECT * FROM (VALUES ('conductor', con, 2, 0, 0), ('tecnico', tec, 1, 2, 0), ('jefe_taller', jefe, 2, 2, 1), ('administrador', adm, 2, 2, 1)) x(rol, quien, papeles, compras, pagos) LOOP
    PERFORM set_config('app.usuario_id', q.quien::text, true), set_config('app.rol', q.rol, true), set_config('app.dispositivo_id', '', true);
    r := tt.sync_pull(0, 2000)->'cambios';
    IF (SELECT count(*) FROM jsonb_array_elements(r->'documentos') d WHERE (d->>'id')::uuid IN (lic, soat)) <> q.papeles
       OR coalesce(jsonb_array_length(r->'solicitudes'), 0) <> q.compras OR coalesce(jsonb_array_length(r->'gastos'), 0) <> q.pagos THEN
      RAISE EXCEPTION 'ADMIN: % recibe lo que no le toca', q.rol;
    END IF;
  END LOOP;

  -- RN-22: al borrar los datos de una persona se va su licencia.
  PERFORM set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  PERFORM tt.suprimir_persona(con);
  IF (SELECT activo FROM tt.documentos WHERE id = lic) THEN RAISE EXCEPTION 'ADMIN: la licencia sigue activa'; END IF;
END $$;
ROLLBACK;

-- RF-42, RN-16: borrar a una persona y borrar una cuenta completa. Corre como la aplicación y se deshace al final.
BEGIN;
SET LOCAL ROLE tt_app;
DO $$
DECLARE emp uuid := '00000000-0000-7000-8000-000000000001'; tec uuid := '00000000-0000-7000-8000-000000000102'; n int; quien record;
BEGIN
  SELECT id, empresa_id, nombre, correo::text INTO quien FROM tt.usuario_para_login('tecnico@demo.tractotag.test');
  emp := quien.empresa_id; tec := quien.id;
  PERFORM set_config('app.empresa_id', emp::text, true), set_config('app.usuario_id', tec::text, true), set_config('app.rol', 'tecnico', true);
  SELECT count(*) INTO n FROM tt.intervenciones WHERE realizado_por = tec;
  IF n = 0 THEN RAISE EXCEPTION 'BORRAR: la prueba necesita trabajos del técnico'; END IF;
  BEGIN
    PERFORM tt.borrar_cuenta('cuenta');
    RAISE EXCEPTION 'BORRAR: un técnico borró la empresa';
  EXCEPTION WHEN SQLSTATE 'TT409' THEN NULL;
  END;
  PERFORM tt.borrar_cuenta('persona');
  IF (SELECT count(*) FROM tt.intervenciones WHERE realizado_por = tec) <> n THEN RAISE EXCEPTION 'BORRAR: se perdieron trabajos'; END IF;
  IF EXISTS (SELECT 1 FROM tt.usuarios u WHERE u.id = tec AND (u.nombre <> 'Usuario eliminado' OR u.correo IS NOT NULL OR u.telefono IS NOT NULL OR u.hash_clave IS NOT NULL OR u.activo)) THEN
    RAISE EXCEPTION 'BORRAR: el usuario conserva datos';
  END IF;
  IF EXISTS (SELECT 1 FROM tt.bitacora b WHERE strpos(coalesce(b.antes::text, '') || coalesce(b.despues::text, ''), quien.correo) > 0
             OR strpos(coalesce(b.antes::text, '') || coalesce(b.despues::text, ''), quien.nombre) > 0) THEN
    RAISE EXCEPTION 'BORRAR: sus datos siguen en la bitácora';
  END IF;
  IF EXISTS (SELECT 1 FROM tt.tareas_programadas WHERE asignada_a = tec AND estado IN ('pendiente', 'asignada')) THEN RAISE EXCEPTION 'BORRAR: quedó con tareas'; END IF;
  BEGIN
    PERFORM tt.borrar_cuenta('persona');
    RAISE EXCEPTION 'BORRAR: se borró dos veces';
  EXCEPTION WHEN SQLSTATE 'TT401' THEN NULL;
  END;
  -- Ni con la marca puesta la aplicación puede borrar por su cuenta.
  BEGIN
    PERFORM set_config('app.borrando_cuenta', emp::text, true);
    DELETE FROM tt.intervenciones WHERE empresa_id = emp;
    RAISE EXCEPTION 'BORRAR: la aplicación borró registros sin la función';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

-- CAM-18: el administrador suprime los datos de otra persona; nadie más, y nunca los de otra empresa.
RESET ROLE;
DO $$
DECLARE emp uuid; adm uuid; jefe record; ajeno uuid; quien text; esperado text; codigo text; n int;
BEGIN
  SELECT u.empresa_id, u.id INTO emp, adm FROM tt.usuarios u WHERE u.correo = 'admin@demo.tractotag.test';
  SELECT u.id, u.nombre, u.correo::text INTO jefe FROM tt.usuarios u WHERE u.correo = 'jefe@demo.tractotag.test';
  SELECT u.id INTO ajeno FROM tt.usuarios u WHERE u.empresa_id <> emp LIMIT 1;
  SELECT count(*) INTO n FROM tt.intervenciones WHERE realizado_por = jefe.id;
  PERFORM set_config('app.empresa_id', emp::text, true), set_config('app.rol', 'administrador', true);
  SET LOCAL ROLE tt_app;
  FOR quien, ajeno, esperado IN VALUES (jefe.id::text, adm, 'TT403'), (adm::text, adm, 'TT400'), (adm::text, ajeno, 'TT409') LOOP
    PERFORM set_config('app.usuario_id', quien, true);
    BEGIN
      PERFORM tt.suprimir_persona(ajeno);
      RAISE EXCEPTION 'SUPRIMIR: dejó pasar %', esperado;
    EXCEPTION WHEN SQLSTATE 'TT400' OR SQLSTATE 'TT403' OR SQLSTATE 'TT409' THEN
      GET STACKED DIAGNOSTICS codigo = RETURNED_SQLSTATE;
      IF codigo <> esperado THEN RAISE EXCEPTION 'SUPRIMIR: esperaba % y dio %', esperado, codigo; END IF;
    END;
  END LOOP;
  BEGIN
    PERFORM tt.quitar_datos(emp, jefe.id);
    RAISE EXCEPTION 'SUPRIMIR: la aplicación se saltó la revisión';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM tt.suprimir_persona(jefe.id);
  RESET ROLE;
  IF NOT EXISTS (SELECT 1 FROM tt.usuarios u WHERE u.id = jefe.id AND u.nombre = 'Usuario eliminado' AND u.correo IS NULL AND NOT u.activo) THEN
    RAISE EXCEPTION 'SUPRIMIR: conserva datos';
  END IF;
  IF (SELECT count(*) FROM tt.intervenciones WHERE realizado_por = jefe.id) <> n THEN RAISE EXCEPTION 'SUPRIMIR: se perdieron trabajos'; END IF;
  IF EXISTS (SELECT 1 FROM tt.bitacora b WHERE strpos(coalesce(b.antes::text, '') || coalesce(b.despues::text, ''), jefe.correo) > 0) THEN
    RAISE EXCEPTION 'SUPRIMIR: su correo sigue en la bitácora';
  END IF;
END $$;

-- La cuenta completa. Se cuenta como dueño, que ve todas las empresas, en todas las tablas con empresa_id.
RESET ROLE;
DO $$
DECLARE emp uuid; adm uuid; t text; n bigint; otras bigint := 0; despues bigint := 0; suyas bigint := 0;
BEGIN
  SELECT u.empresa_id, u.id INTO emp, adm FROM tt.usuarios u WHERE u.correo = 'admin@demo.tractotag.test';
  UPDATE tt.usuarios SET activo = false WHERE empresa_id = emp AND rol = 'administrador' AND id <> adm;
  FOR t IN SELECT table_name FROM information_schema.columns WHERE table_schema = 'tt' AND column_name = 'empresa_id'
             AND table_name IN (SELECT tablename FROM pg_tables WHERE schemaname = 'tt') LOOP
    EXECUTE format('SELECT count(*) FILTER (WHERE empresa_id = $1), count(*) FILTER (WHERE empresa_id <> $1) FROM tt.%I', t) INTO n, despues USING emp;
    suyas := suyas + n; otras := otras + despues;
  END LOOP;
  IF suyas = 0 OR otras = 0 THEN RAISE EXCEPTION 'BORRAR: la prueba necesita dos empresas con datos'; END IF;
  PERFORM set_config('app.empresa_id', emp::text, true), set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  SET LOCAL ROLE tt_app;
  PERFORM tt.borrar_cuenta('cuenta');
  RESET ROLE;
  suyas := 0;
  FOR t IN SELECT table_name FROM information_schema.columns WHERE table_schema = 'tt' AND column_name = 'empresa_id'
             AND table_name IN (SELECT tablename FROM pg_tables WHERE schemaname = 'tt') LOOP
    EXECUTE format('SELECT count(*) FILTER (WHERE empresa_id = $1), count(*) FILTER (WHERE empresa_id <> $1) FROM tt.%I', t) INTO n, despues USING emp;
    IF n > 0 THEN RAISE EXCEPTION 'BORRAR: quedaron % filas en %', n, t; END IF;
    suyas := suyas + despues;
  END LOOP;
  IF suyas <> otras THEN RAISE EXCEPTION 'BORRAR: cambiaron los datos de otra empresa (% y %)', otras, suyas; END IF;
  IF EXISTS (SELECT 1 FROM tt.empresas WHERE id = emp) THEN RAISE EXCEPTION 'BORRAR: la empresa sigue'; END IF;
END $$;
ROLLBACK;

-- Inventario (RF-63, RN-24) y superusuario (RF-64, RN-25), en una empresa propia.
BEGIN;
DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-0000000000f1'; sup uuid := tt.uuid_v7(); adm uuid := tt.uuid_v7(); jef uuid := tt.uuid_v7(); tec uuid := tt.uuid_v7();
  cel uuid := tt.uuid_v7(); clase uuid; p uuid[]; inv uuid := tt.uuid_v7(); r jsonb; bien jsonb; veh uuid; caso record;
BEGIN
  INSERT INTO tt.empresas (id, nombre) VALUES (emp, 'Inventario');
  INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol, hash_clave, creado_en) VALUES (sup, emp, 'Dueña', 'sup@inv.test', 'administrador', 'x', now() - interval '2 days'),
    (adm, emp, 'Segundo', 'adm@inv.test', 'administrador', 'x', now() - interval '1 day'), (jef, emp, 'Jefa', 'jef@inv.test', 'jefe_taller', 'x', now()),
    (tec, emp, 'Técnico', 'tec@inv.test', 'tecnico', 'x', now());
  IF (SELECT array_agg(id) FROM tt.usuarios WHERE empresa_id = emp AND superusuario) IS DISTINCT FROM ARRAY[sup] THEN
    RAISE EXCEPTION 'SUPER: el primer administrador no quedó como único superusuario';
  END IF;
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema) VALUES (emp, 'FIL', 'Filtro', 'motor') RETURNING id INTO clase;
  WITH n AS (INSERT INTO tt.piezas (empresa_id, tipo_pieza_id, costo_cop) SELECT emp, clase, 1000 FROM generate_series(1, 3) RETURNING id) SELECT array_agg(id) INTO p FROM n;
  INSERT INTO tt.dispositivos (id, empresa_id, usuario_id) VALUES (cel, emp, jef);
  PERFORM set_config('app.empresa_id', emp::text, true), set_config('app.usuario_id', jef::text, true), set_config('app.rol', 'jefe_taller', true);
  SET LOCAL ROLE tt_app;

  bien := jsonb_build_object('tipo_pieza_id', clase, 'clase', 'Filtro', 'esperada', 3, 'contada', 1, 'valor', 1000, 'motivo', 'Se perdió', 'faltan', jsonb_build_array(p[1], p[2]));
  FOR caso IN SELECT * FROM (VALUES
      ('sin motivo', bien - 'motivo'), ('cuentas que no cuadran', bien || '{"contada": 2}'), ('contada negativa', bien || '{"contada": -1}'),
      ('una pieza dos veces', bien || jsonb_build_object('faltan', jsonb_build_array(p[1], p[1]))), ('sin clase', bien - 'clase')) x(que, linea) LOOP
    r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(jsonb_build_object(
      'tabla', 'inventarios', 'operacion', 'insert', 'id', tt.uuid_v7(), 'datos', jsonb_build_object('contado_en', now(), 'lineas', jsonb_build_array(caso.linea))))));
    IF jsonb_array_length(r->'rechazados') <> 1 THEN RAISE EXCEPTION 'INVENTARIO: aceptó uno %', caso.que; END IF;
  END LOOP;
  IF (SELECT count(*) FROM tt.piezas WHERE estado = 'en_bodega') <> 3 THEN RAISE EXCEPTION 'INVENTARIO: un rechazo movió piezas'; END IF;

  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(jsonb_build_object(
    'tabla', 'inventarios', 'operacion', 'insert', 'id', inv, 'datos', jsonb_build_object('contado_en', now() + interval '1 day', 'lineas', jsonb_build_array(bien))))));
  IF (r->>'aplicados')::int <> 1 OR (SELECT count(*) FROM tt.piezas WHERE estado = 'desechada') <> 2
     OR (SELECT contado_en > now() OR creado_por <> jef FROM tt.inventarios WHERE id = inv) THEN RAISE EXCEPTION 'INVENTARIO: no se aplicó: %', r; END IF;
  IF jsonb_array_length(tt.sync_pull(0, 2000)->'cambios'->'inventarios') <> 1 THEN RAISE EXCEPTION 'INVENTARIO: no baja al celular'; END IF;
  BEGIN
    UPDATE tt.inventarios SET nota = 'otra cosa' WHERE id = inv;
    RAISE EXCEPTION 'INVENTARIO: se dejó editar';
  EXCEPTION WHEN SQLSTATE 'TT422' THEN NULL; END;
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(jsonb_build_object(
    'tabla', 'inventarios', 'operacion', 'anular', 'id', inv, 'datos', '{"motivo_anulacion": "mal contado"}'::jsonb))));
  IF (r->>'aplicados')::int <> 1 OR (SELECT count(*) FROM tt.piezas WHERE estado = 'en_bodega') <> 3 THEN RAISE EXCEPTION 'INVENTARIO: al anular no volvieron: %', r; END IF;
  IF tt.sync_regla('inventarios', 'insert', 'tecnico') IS NULL OR tt.sync_regla('inventarios', 'update', 'administrador') IS NULL THEN
    RAISE EXCEPTION 'INVENTARIO: permisos';
  END IF;
  PERFORM set_config('app.usuario_id', tec::text, true), set_config('app.rol', 'tecnico', true);
  IF tt.sync_pull(0, 2000)->'cambios' ? 'inventarios' THEN RAISE EXCEPTION 'INVENTARIO: el técnico ve los inventarios'; END IF;

  -- El segundo administrador agrega vehículos hasta que el superusuario lo apaga.
  PERFORM set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'INV001') RETURNING id INTO veh;
  BEGIN
    UPDATE tt.empresas SET admin_agrega_vehiculos = false WHERE id = emp;
    RAISE EXCEPTION 'SUPER: otro administrador cambió el permiso';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL; END;
  BEGIN
    UPDATE tt.usuarios SET hash_clave = 'otra' WHERE id = sup;
    RAISE EXCEPTION 'SUPER: otro administrador le cambió la contraseña';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL; END;
  BEGIN
    PERFORM tt.suprimir_persona(sup);
    RAISE EXCEPTION 'SUPER: otro administrador borró sus datos';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL; END;
  UPDATE tt.usuarios SET superusuario = true WHERE id = adm;
  IF tt.es_superusuario() THEN RAISE EXCEPTION 'SUPER: otro administrador se nombró a sí mismo'; END IF;

  PERFORM set_config('app.usuario_id', sup::text, true);
  UPDATE tt.empresas SET admin_agrega_vehiculos = false WHERE id = emp;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'INV002');

  PERFORM set_config('app.usuario_id', adm::text, true);
  BEGIN
    INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'INV003');
    RAISE EXCEPTION 'SUPER: el administrador agregó un vehículo sin permiso';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL; END;
  UPDATE tt.vehiculos SET activo = false, marca = 'X' WHERE id = veh;
  BEGIN
    UPDATE tt.vehiculos SET activo = true WHERE id = veh;
    RAISE EXCEPTION 'SUPER: el administrador reactivó un vehículo sin permiso';
  EXCEPTION WHEN SQLSTATE 'TT403' THEN NULL; END;
  PERFORM set_config('app.usuario_id', jef::text, true), set_config('app.rol', 'jefe_taller', true);
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa) VALUES (emp, 'tractocamion', 'INV004');

  -- El superusuario se va: hereda el administrador activo más antiguo.
  PERFORM set_config('app.usuario_id', sup::text, true), set_config('app.rol', 'administrador', true);
  PERFORM tt.borrar_cuenta('persona');
  PERFORM set_config('app.usuario_id', adm::text, true);
  IF NOT tt.es_superusuario() THEN RAISE EXCEPTION 'SUPER: nadie heredó el puesto'; END IF;
END $$;
ROLLBACK;


-- Facturas de compra (CAM-29): quién las escribe, quién las recibe y qué no se acepta.
BEGIN;
DO $$
DECLARE
  emp uuid := '00000000-0000-7000-8000-0000000000f2'; adm uuid := tt.uuid_v7(); tec uuid := tt.uuid_v7(); con uuid := tt.uuid_v7();
  cel uuid := tt.uuid_v7(); clase uuid; prov uuid := tt.uuid_v7(); fac uuid := tt.uuid_v7(); pie uuid := tt.uuid_v7(); gas uuid := tt.uuid_v7();
  veh uuid; r jsonb; cambios jsonb;
BEGIN
  INSERT INTO tt.empresas (id, nombre) VALUES (emp, 'Facturas');
  INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol, hash_clave) VALUES (adm, emp, 'Admin', 'adm@fac.test', 'administrador', 'x'),
    (tec, emp, 'Técnico', 'tec@fac.test', 'tecnico', 'x'), (con, emp, 'Conductor', 'con@fac.test', 'conductor', 'x');
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema) VALUES (emp, 'FIL', 'Filtro', 'motor') RETURNING id INTO clase;
  INSERT INTO tt.vehiculos (empresa_id, tipo, placa, conductor_id) VALUES (emp, 'tractocamion', 'FAC001', con) RETURNING id INTO veh;
  INSERT INTO tt.dispositivos (id, empresa_id, usuario_id) VALUES (cel, emp, adm);
  PERFORM set_config('app.empresa_id', emp::text, true), set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  SET LOCAL ROLE tt_app;

  -- La factura, un repuesto y un gasto en el mismo lote, en orden: la factura primero.
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(
    jsonb_build_object('tabla', 'proveedores', 'operacion', 'insert', 'id', prov, 'datos',
      '{"nombre": "Repuestos La 30", "nit": "900123456", "tipo_documento": "nit", "dv": 7, "municipio": "Medellín"}'::jsonb),
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'insert', 'id', fac, 'datos', jsonb_build_object('proveedor_id', prov,
      'numero', 'FE-1234', 'fecha', '2027-01-02', 'tipo_soporte', 'factura_electronica', 'subtotal_cop', 100000, 'iva_cop', 19000,
      'total_cop', 119000, 'forma_pago', 'efectivo')),
    jsonb_build_object('tabla', 'piezas', 'operacion', 'insert', 'id', pie, 'datos', jsonb_build_object('tipo_pieza_id', clase,
      'proveedor_id', prov, 'factura_compra_id', fac, 'costo_cop', 60000, 'fecha_compra', '2027-01-02')),
    jsonb_build_object('tabla', 'gastos', 'operacion', 'insert', 'id', gas, 'datos', jsonb_build_object('categoria', 'mano_de_obra',
      'valor_cop', 40000, 'fecha', '2027-01-02', 'proveedor_id', prov, 'factura_compra_id', fac)))));
  IF (r->>'aplicados')::int <> 4 THEN RAISE EXCEPTION 'FACTURAS: no se aplicó el lote: %', r; END IF;
  IF (SELECT creado_por FROM tt.facturas_compra WHERE id = fac) <> adm THEN RAISE EXCEPTION 'FACTURAS: no quedó quién la creó'; END IF;

  -- No cuadra, tipo que no existe, o se quiere borrar.
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'insert', 'id', tt.uuid_v7(), 'datos',
      '{"numero": "X", "fecha": "2027-01-02", "subtotal_cop": 100, "iva_cop": 19, "total_cop": 100}'::jsonb),
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'insert', 'id', tt.uuid_v7(), 'datos',
      '{"numero": "Y", "fecha": "2027-01-02", "tipo_soporte": "recibo"}'::jsonb),
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'insert', 'id', tt.uuid_v7(), 'datos', '{"numero": " ", "fecha": "2027-01-02"}'::jsonb),
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'cerrar', 'id', fac, 'datos', '{"hasta": "2027-01-02"}'::jsonb))));
  IF jsonb_array_length(r->'rechazados') <> 4 THEN RAISE EXCEPTION 'FACTURAS: aceptó una mala: %', r; END IF;
  BEGIN
    DELETE FROM tt.facturas_compra WHERE id = fac;
    RAISE EXCEPTION 'FACTURAS: se dejó borrar';
  EXCEPTION WHEN SQLSTATE 'TT422' OR insufficient_privilege THEN NULL; END;

  -- Se corrige y se anula.
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'update', 'id', fac, 'datos', '{"forma_pago": "transferencia"}'::jsonb))));
  IF (r->>'aplicados')::int <> 1 OR (SELECT forma_pago FROM tt.facturas_compra WHERE id = fac) <> 'transferencia' THEN
    RAISE EXCEPTION 'FACTURAS: no se corrigió: %', r;
  END IF;
  cambios := tt.sync_pull(0, 2000)->'cambios';
  IF jsonb_array_length(cambios->'facturas_compra') <> 1 OR cambios->'piezas'->0->>'factura_compra_id' <> fac::text THEN
    RAISE EXCEPTION 'FACTURAS: no baja al administrador';
  END IF;

  -- El técnico no recibe facturas ni las escribe; el conductor tampoco ve a qué factura va un repuesto.
  IF tt.sync_regla('facturas_compra', 'insert', 'tecnico') IS NULL OR tt.sync_regla('facturas_compra', 'insert', 'conductor') IS NULL
     OR tt.sync_regla('facturas_compra', 'update', 'jefe_taller') IS NOT NULL OR tt.sync_regla('facturas_compra', 'anular', 'administrador') IS NOT NULL THEN
    RAISE EXCEPTION 'FACTURAS: permisos';
  END IF;
  PERFORM set_config('app.usuario_id', tec::text, true), set_config('app.rol', 'tecnico', true);
  IF tt.sync_pull(0, 2000)->'cambios' ? 'facturas_compra' THEN RAISE EXCEPTION 'FACTURAS: el técnico las recibe'; END IF;
  PERFORM set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  -- El repuesto queda puesto en el camión del conductor: lo recibe, pero sin costo ni factura.
  INSERT INTO tt.posiciones (id, empresa_id, vehiculo_id, codigo, nombre, sistema, tipo) VALUES (con, emp, veh, 'M-FIL', 'Filtro', 'motor', 'FIL');
  INSERT INTO tt.instalaciones (empresa_id, pieza_id, posicion_id, desde, km_desde) VALUES (emp, pie, con, now(), 0);
  PERFORM set_config('app.usuario_id', con::text, true), set_config('app.rol', 'conductor', true);
  cambios := tt.sync_pull(0, 2000)->'cambios';
  IF jsonb_array_length(cambios->'piezas') <> 1 THEN RAISE EXCEPTION 'FACTURAS: el conductor no recibe su repuesto'; END IF;
  IF cambios ? 'facturas_compra' OR cambios->'piezas'->0 ? 'factura_compra_id' OR cambios->'piezas'->0 ? 'costo_cop' THEN
    RAISE EXCEPTION 'FACTURAS: el conductor ve facturas';
  END IF;

  PERFORM set_config('app.usuario_id', adm::text, true), set_config('app.rol', 'administrador', true);
  r := tt.sync_push(jsonb_build_object('lote_id', tt.uuid_v7(), 'dispositivo_id', cel, 'cambios', jsonb_build_array(
    jsonb_build_object('tabla', 'facturas_compra', 'operacion', 'anular', 'id', fac, 'datos', '{"motivo_anulacion": "Repetida"}'::jsonb))));
  IF (SELECT anulado_por FROM tt.facturas_compra WHERE id = fac) IS DISTINCT FROM adm THEN RAISE EXCEPTION 'FACTURAS: no se anuló: %', r; END IF;
END $$;
ROLLBACK;

SELECT 'SYNC OK' AS resultado;
