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
                           'plantillas_tarea','proveedores','piezas','instalaciones','tareas_programadas',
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
END $$;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000002', false);
DO $$ BEGIN
  IF tt.sync_regla('plantillas_tarea', 'update', 'jefe_taller') IS NULL THEN RAISE EXCEPTION 'PLAN: un jefe de empresa editó el catálogo'; END IF;
END $$;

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

SELECT 'SYNC OK' AS resultado;
