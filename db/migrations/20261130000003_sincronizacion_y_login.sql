-- migrate:up
-- S0 día 2: inicio de sesión y sincronización (contracts/openapi.yaml, /auth/login, /sync/push, /sync/pull).
--
-- La lógica de la sincronización vive aquí, en funciones que corren con los permisos de quien las
-- llama (tt_app) y por eso respetan Row Level Security. La API solo autentica, abre la transacción,
-- fija app.empresa_id, app.usuario_id y app.rol con los datos del JWT y llama a estas funciones.
-- Así las reglas se prueban con psql (db/pruebas-sync.sql) sin levantar la API.
-- Este mismo contenido está al final de db/schema.sql (sin los GRANT, que van solo aquí).

SET LOCAL search_path = tt, public;

-- ---------------------------------------------------------------------------
-- Orden de la sincronización
-- ---------------------------------------------------------------------------
-- /sync/pull usa seq como cursor. Si una transacción toma seq = 5 y confirma después de otra que tomó
-- seq = 7, un celular que ya leyó hasta 7 nunca vería la fila 5. Para evitarlo, cada escritura toma un
-- candado compartido de su empresa y recién entonces su seq; /sync/pull toma el mismo candado en modo
-- exclusivo, así que espera a que terminen las escrituras en curso y lee un estado sin huecos.
-- Los escritores no se bloquean entre sí; solo esperan mientras un pull está leyendo (milisegundos).

CREATE FUNCTION llave_candado_sync(p_empresa uuid) RETURNS int
LANGUAGE sql IMMUTABLE AS $$ SELECT hashtext(p_empresa::text) $$;

CREATE FUNCTION ordenar_sync() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE empresa uuid := coalesce(to_jsonb(NEW)->>'empresa_id', to_jsonb(NEW)->>'id')::uuid;
BEGIN
  PERFORM pg_advisory_xact_lock_shared(7474, tt.llave_candado_sync(empresa));
  NEW.seq := nextval('tt.sync_seq');
  RETURN NEW;
END $$;

-- Toma el candado compartido al comienzo de la transacción. Todo camino que escriba (sync_push, el
-- login) debe llamarla ANTES de tocar filas: un UPDATE bloquea la fila antes de correr su trigger, y si
-- en ese momento hay un pull esperando el candado exclusivo, dos escritores podrían bloquearse entre sí.
CREATE FUNCTION bloquear_escritura() RETURNS void
LANGUAGE sql VOLATILE AS $$
  SELECT pg_advisory_xact_lock_shared(7474, tt.llave_candado_sync(tt.empresa_actual()))
$$;

DO $$
DECLARE t text;
BEGIN
  -- El nombre empieza por a0_ para que corra antes que los demás triggers BEFORE (van en orden alfabético).
  FOREACH t IN ARRAY ARRAY['empresas','usuarios','dispositivos','vehiculos','acoples','posiciones',
                           'lecturas_km','tipos_pieza','plantillas_tarea','proveedores','piezas',
                           'instalaciones','tareas_programadas','intervenciones','novedades','fotos']
  LOOP
    EXECUTE format('CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync()', t);
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- Sesión
-- ---------------------------------------------------------------------------

CREATE FUNCTION usuario_actual() RETURNS uuid
LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('app.usuario_id', true), '')::uuid $$;

CREATE FUNCTION rol_actual() RETURNS text
LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('app.rol', true), '') $$;

-- Para el login todavía no se sabe la empresa, así que RLS no deja ver al usuario. Esta función es la
-- única puerta: corre como el dueño de las tablas (la política usuarios_login solo aplica a él) y
-- devuelve lo mínimo para verificar la clave. Un correo puede repetirse entre empresas: devuelve todas.
CREATE POLICY usuarios_login ON usuarios FOR SELECT TO CURRENT_USER USING (true);

CREATE FUNCTION usuario_para_login(p_usuario text)
RETURNS TABLE (id uuid, empresa_id uuid, nombre text, correo text, telefono text, rol text, hash_clave text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
  SELECT u.id, u.empresa_id, u.nombre, u.correo::text, u.telefono, u.rol::text, u.hash_clave
  FROM tt.usuarios u
  WHERE u.activo AND u.hash_clave IS NOT NULL
    AND (u.correo = p_usuario::citext OR u.telefono = p_usuario)
$$;

-- ---------------------------------------------------------------------------
-- /sync/push
-- ---------------------------------------------------------------------------

ALTER TABLE lotes_sync ADD COLUMN resultado jsonb;

-- Qué operaciones acepta cada tabla (reglas del contrato) y quién puede escribirla.
CREATE FUNCTION sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') THEN
      CASE WHEN p_operacion IN ('insert', 'anular') THEN NULL ELSE 'RN-09: los hechos no se modifican, se anulan' END
    WHEN p_tabla IN ('novedades', 'fotos') THEN
      CASE WHEN p_operacion = 'insert' THEN NULL ELSE 'operación no soportada para ' || p_tabla END
    WHEN p_tabla IN ('instalaciones', 'acoples') THEN
      CASE WHEN p_operacion IN ('insert', 'cerrar') THEN NULL ELSE 'RN-09: solo se insertan o se cierran' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'tareas_programadas', 'proveedores') THEN
      CASE WHEN p_operacion IN ('insert', 'update') THEN NULL ELSE 'operación no soportada para ' || p_tabla END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol NOT IN ('jefe_taller', 'administrador') THEN 'solo jefe de taller o administrador'
           WHEN p_operacion IN ('insert', 'update') THEN NULL
           ELSE 'operación no soportada para ' || p_tabla END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

-- Columnas que el celular no puede fijar: las pone el servidor o una operación específica.
CREATE FUNCTION sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'anulado_por', 'motivo_anulacion']
$$;

-- Comprueba que cada llave foránea enviada apunte a una fila visible (de la misma empresa).
-- Las llaves foráneas de PostgreSQL no pasan por RLS: sin esto, un celular podría colgar una
-- intervención de un vehículo de otra empresa con solo conocer su id.
CREATE FUNCTION sync_validar_referencias(p_tabla text, p_datos jsonb) RETURNS text
LANGUAGE plpgsql STABLE AS $$
DECLARE r record; existe boolean;
BEGIN
  FOR r IN
    SELECT a.attname AS columna, c.confrelid::regclass AS destino, af.attname AS columna_destino,
           format_type(af.atttypid, af.atttypmod) AS tipo
    FROM pg_constraint c
    JOIN pg_attribute a  ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
    JOIN pg_attribute af ON af.attrelid = c.confrelid AND af.attnum = c.confkey[1]
    WHERE c.contype = 'f' AND c.conrelid = format('tt.%I', p_tabla)::regclass AND cardinality(c.conkey) = 1
  LOOP
    CONTINUE WHEN p_datos->>r.columna IS NULL;
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM %s WHERE %I = CAST($1 AS %s))', r.destino, r.columna_destino, r.tipo)
      INTO existe USING p_datos->>r.columna;
    IF NOT existe THEN
      RETURN format('%s apunta a un registro que no existe o es de otra empresa', r.columna);
    END IF;
  END LOOP;
  RETURN NULL;
END $$;

-- Aplica un lote de la cola de salida del celular. Idempotente por lote_id y por id de fila.
-- Devuelve el PushResponse del contrato. Requiere app.empresa_id, app.usuario_id y app.rol.
CREATE FUNCTION sync_push(p_lote jsonb) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  usuario uuid := tt.usuario_actual();
  rol text := tt.rol_actual();
  lote uuid := (p_lote->>'lote_id')::uuid;
  dispositivo uuid := (p_lote->>'dispositivo_id')::uuid;
  cambios jsonb := coalesce(p_lote->'cambios', '[]');
  c jsonb; tabla text; op text; fila uuid; datos jsonb; motivo text; regla text;
  columnas text[]; desconocidas text[]; lista text; n int; restriccion text;
  aplicados int := 0; duplicados int := 0;
  rechazados jsonb := '[]'; conflictos jsonb := '[]';
  previo jsonb; respuesta jsonb;
BEGIN
  IF empresa IS NULL OR usuario IS NULL OR rol IS NULL THEN
    RAISE EXCEPTION 'sesión sin empresa, usuario o rol' USING ERRCODE = 'TT401';
  END IF;
  IF jsonb_typeof(cambios) <> 'array' OR jsonb_array_length(cambios) > 500 THEN
    RAISE EXCEPTION 'el lote debe ser una lista de máximo 500 cambios' USING ERRCODE = 'TT413';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.dispositivos WHERE id = dispositivo AND usuario_id = usuario) THEN
    RAISE EXCEPTION 'dispositivo % no registrado para este usuario', dispositivo USING ERRCODE = 'TT403';
  END IF;

  PERFORM tt.bloquear_escritura();

  -- Idempotencia del lote: si otra petición con el mismo lote_id está en curso, esta espera aquí
  -- (llave primaria) y luego devuelve el mismo resultado.
  INSERT INTO tt.lotes_sync (id, empresa_id, dispositivo_id, cambios)
  VALUES (lote, empresa, dispositivo, jsonb_array_length(cambios))
  ON CONFLICT (id) DO NOTHING;
  IF NOT FOUND THEN
    SELECT l.resultado INTO previo FROM tt.lotes_sync l WHERE l.id = lote;
    IF previo IS NULL THEN
      RAISE EXCEPTION 'lote_id % ya está en uso', lote USING ERRCODE = 'TT409';
    END IF;
    RETURN previo;
  END IF;

  FOR c IN SELECT x FROM jsonb_array_elements(cambios) x LOOP
    tabla := c->>'tabla'; op := c->>'operacion'; datos := coalesce(c->'datos', '{}');
    motivo := NULL; regla := NULL;
    BEGIN
      fila := (c->>'id')::uuid;
      IF fila IS NULL THEN motivo := 'falta el id'; END IF;
      IF motivo IS NULL AND jsonb_typeof(datos) <> 'object' THEN motivo := 'datos debe ser un objeto'; END IF;
      IF motivo IS NULL THEN
        motivo := tt.sync_regla(tabla, op, rol);
        IF motivo LIKE 'RN-%' THEN regla := split_part(motivo, ':', 1); END IF;
      END IF;

      IF motivo IS NULL THEN
        SELECT array_agg(attname::text) INTO columnas FROM pg_attribute
        WHERE attrelid = format('tt.%I', tabla)::regclass AND attnum > 0 AND NOT attisdropped;
        SELECT array_agg(k) INTO desconocidas FROM jsonb_object_keys(datos) k WHERE k <> ALL (columnas);
        IF desconocidas IS NOT NULL THEN
          motivo := 'campos desconocidos: ' || array_to_string(desconocidas, ', ');
        END IF;
      END IF;

      IF motivo IS NULL AND op IN ('insert', 'update') THEN
        SELECT array_agg(k) INTO desconocidas FROM jsonb_object_keys(datos) k WHERE k = ANY (tt.sync_columnas_protegidas());
        IF desconocidas IS NOT NULL THEN
          motivo := 'campos que fija el servidor: ' || array_to_string(desconocidas, ', ');
        ELSE
          motivo := tt.sync_validar_referencias(tabla, datos);
        END IF;
      END IF;

      IF motivo IS NULL AND op = 'insert' THEN
        datos := datos || jsonb_build_object('id', fila, 'empresa_id', empresa);
        IF 'creado_por' = ANY (columnas) THEN datos := datos || jsonb_build_object('creado_por', usuario); END IF;
        SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k;
        BEGIN
          EXECUTE format('INSERT INTO tt.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1) ON CONFLICT (id) DO NOTHING',
                         tabla, lista, lista, tabla) USING datos;
          GET DIAGNOSTICS n = ROW_COUNT;
        EXCEPTION WHEN unique_violation THEN
          GET STACKED DIAGNOSTICS restriccion = CONSTRAINT_NAME;
          IF restriccion NOT IN ('instalaciones_posicion_abierta', 'instalaciones_pieza_abierta') THEN RAISE; END IF;
          -- Dos piezas en una posición (o una pieza en dos): se acepta y queda para revisión.
          EXECUTE format('INSERT INTO tt.%I (%s, por_revisar) SELECT %s, true FROM jsonb_populate_record(NULL::tt.%I, $1)',
                         tabla, lista, lista, tabla) USING datos;
          n := 1;
          conflictos := conflictos || jsonb_build_object('id', fila, 'tabla', tabla,
                          'motivo', 'ya hay una instalación abierta (' || restriccion || ')');
        END;
        IF n = 1 THEN
          aplicados := aplicados + 1;
        ELSE
          EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
          IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'el id ya está en uso'; END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'update' THEN
        IF datos = '{}' THEN
          motivo := 'update sin campos';
        ELSE
          SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k;
          EXECUTE format('UPDATE tt.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1)) WHERE id = $2',
                         tabla, lista, lista, tabla) USING datos, fila;
          GET DIAGNOSTICS n = ROW_COUNT;
          IF n = 1 THEN aplicados := aplicados + 1; ELSE motivo := 'no existe'; END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'anular' THEN
        IF coalesce(datos->>'motivo_anulacion', '') = '' THEN
          motivo := 'anular requiere motivo_anulacion';
        ELSE
          EXECUTE format('UPDATE tt.%I SET anulado_por = $1, motivo_anulacion = $2 WHERE id = $3 AND anulado_por IS NULL', tabla)
            USING usuario, datos->>'motivo_anulacion', fila;
          GET DIAGNOSTICS n = ROW_COUNT;
          IF n = 1 THEN
            aplicados := aplicados + 1;
            IF tabla = 'lecturas_km' THEN
              -- El kilometraje vigente vuelve a ser el mayor de las lecturas válidas.
              UPDATE tt.vehiculos v
              SET km_actual = coalesce((SELECT max(l.km) FROM tt.lecturas_km l
                                        WHERE l.vehiculo_id = v.id AND l.anulado_por IS NULL AND NOT l.por_revisar), 0)
              WHERE v.id = (SELECT l.vehiculo_id FROM tt.lecturas_km l WHERE l.id = fila);
            END IF;
          ELSE
            EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
            IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'no existe'; END IF;
          END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'cerrar' THEN
        IF datos->>'hasta' IS NULL OR (tabla = 'instalaciones' AND datos->>'km_hasta' IS NULL) THEN
          motivo := CASE tabla WHEN 'instalaciones' THEN 'cerrar requiere hasta y km_hasta' ELSE 'cerrar requiere hasta' END;
        ELSE
          SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k
          WHERE k IN ('hasta', 'km_hasta', 'motivo_retiro');
          EXECUTE format('UPDATE tt.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1)) WHERE id = $2 AND hasta IS NULL',
                         tabla, lista, lista, tabla) USING datos, fila;
          GET DIAGNOSTICS n = ROW_COUNT;
          IF n = 1 THEN
            aplicados := aplicados + 1;
          ELSE
            EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
            IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'no existe'; END IF;
          END IF;
        END IF;
      END IF;

      IF motivo IS NOT NULL THEN
        -- Fuerza el rollback de lo que alcanzó a hacer este cambio (subtransacción del bloque).
        RAISE EXCEPTION USING ERRCODE = 'TT422', MESSAGE = motivo;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      rechazados := rechazados || jsonb_strip_nulls(jsonb_build_object(
        'id', c->>'id', 'motivo', SQLERRM, 'regla', regla));
    END;
  END LOOP;

  respuesta := jsonb_build_object(
    'lote_id', lote, 'aplicados', aplicados, 'duplicados', duplicados,
    'rechazados', rechazados, 'conflictos', conflictos,
    'cursor_servidor', pg_sequence_last_value('tt.sync_seq'));
  UPDATE tt.lotes_sync SET resultado = respuesta, rechazados = jsonb_array_length(respuesta->'rechazados')
  WHERE id = lote;
  RETURN respuesta;
END $$;

-- ---------------------------------------------------------------------------
-- /sync/pull
-- ---------------------------------------------------------------------------

-- Filas de la empresa con seq > cursor, en orden, agrupadas por tabla (PullResponse del contrato).
-- No envía hash_clave de usuarios ni dispositivos, lotes_sync o bitácora.
CREATE FUNCTION sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - 'hash_clave' FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) FROM tt.piezas x WHERE seq > p_cursor
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

RESET search_path;

-- Permisos (no van en db/schema.sql)
REVOKE ALL ON FUNCTION tt.usuario_para_login(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tt.usuario_para_login(text) TO tt_app;
GRANT EXECUTE ON FUNCTION tt.sync_push(jsonb), tt.sync_pull(bigint, int), tt.bloquear_escritura() TO tt_app;

-- migrate:down
DROP FUNCTION tt.sync_pull(bigint, int);
DROP FUNCTION tt.sync_push(jsonb);
DROP FUNCTION tt.sync_validar_referencias(text, jsonb);
DROP FUNCTION tt.sync_columnas_protegidas();
DROP FUNCTION tt.sync_regla(text, text, text);
ALTER TABLE tt.lotes_sync DROP COLUMN resultado;
DROP FUNCTION tt.usuario_para_login(text);
DROP POLICY usuarios_login ON tt.usuarios;
DROP FUNCTION tt.rol_actual();
DROP FUNCTION tt.usuario_actual();
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['empresas','usuarios','dispositivos','vehiculos','acoples','posiciones',
                           'lecturas_km','tipos_pieza','plantillas_tarea','proveedores','piezas',
                           'instalaciones','tareas_programadas','intervenciones','novedades','fotos']
  LOOP
    EXECUTE format('DROP TRIGGER a0_ordenar_sync ON tt.%I', t);
  END LOOP;
END $$;
DROP FUNCTION tt.ordenar_sync();
DROP FUNCTION tt.bloquear_escritura();
DROP FUNCTION tt.llave_candado_sync(uuid);
