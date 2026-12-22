-- migrate:up
-- Permisos por rol en la sincronización y efectos de los hechos (RF-10, RF-11, RF-22, RN-02, RN-05).
-- Viven en la base para que valgan igual sin importar qué versión de la app envía los cambios.

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla IN ('novedades', 'fotos') AND p_operacion <> 'insert'
      OR p_tabla IN ('vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_push(p_lote jsonb) RETURNS jsonb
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
  previo jsonb; respuesta jsonb; autor text;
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

      -- Autoría: conductor y técnico registran y anulan solo lo propio. El jefe puede hacerlo por otros
      -- (la bitácora guarda quién lo envió).
      IF motivo IS NULL AND rol IN ('conductor', 'tecnico') THEN
        autor := CASE tabla WHEN 'intervenciones' THEN 'realizado_por' WHEN 'novedades' THEN 'reportado_por'
                            WHEN 'lecturas_km' THEN 'creado_por' END;
        IF op = 'insert' AND tabla IN ('intervenciones', 'novedades') AND lower(datos->>autor) IS DISTINCT FROM usuario::text THEN
          motivo := autor || ' debe ser el usuario que envía';
        ELSIF op = 'anular' THEN
          EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1 AND %I IS DISTINCT FROM $2', tabla, autor)
            INTO n USING fila, usuario;
          IF n > 0 THEN motivo := 'solo puedes anular tus propios registros'; END IF;
        ELSIF tabla = 'fotos' AND rol = 'conductor' AND datos->>'intervencion_id' IS NOT NULL THEN
          motivo := 'el conductor solo adjunta fotos a novedades';
        END IF;
      END IF;
      IF motivo IS NULL AND tabla = 'tareas_programadas' AND datos ? 'asignada_a' AND rol <> 'jefe_taller' THEN
        motivo := 'solo el jefe de taller asigna tareas';
      END IF;

      -- RN-08: un resultado rechazado exige observación y una foto en el mismo lote. La foto llega
      -- con id de intervención y se revisa contra todo el lote, no contra la base.
      IF motivo IS NULL AND op = 'insert' AND tabla = 'intervenciones' AND datos->>'resultado' = 'rechazado' THEN
        IF coalesce(btrim(datos->>'observaciones'), '') = '' THEN
          motivo := 'RN-08: un resultado rechazado exige observaciones'; regla := 'RN-08';
        ELSIF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) f
                          WHERE f->>'tabla' = 'fotos' AND f->>'operacion' = 'insert'
                            AND lower(f->'datos'->>'intervencion_id') = fila::text) THEN
          motivo := 'RN-08: un resultado rechazado exige una foto en el mismo lote'; regla := 'RN-08';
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
    EXCEPTION
    -- Fallas pasajeras: se cae el lote completo y la app lo reenvía. Como rechazo se perdería el cambio.
    WHEN deadlock_detected OR serialization_failure THEN RAISE;
    WHEN OTHERS THEN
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

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono'] ELSE '{}' END;
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - 'hash_clave' - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor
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

-- RF-11 y RN-05: registrar el trabajo de una tarea la cierra y programa la siguiente desde el kilometraje
-- y la fecha reales. Si dos técnicos registran la misma tarea sin señal, quedan los dos hechos, pero solo
-- el primero la cierra y programa la siguiente. Un trabajo "rechazado" no cuenta como hecho.
CREATE FUNCTION tt.cerrar_tarea() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE t tt.tareas_programadas;
BEGIN
  SELECT * INTO t FROM tt.tareas_programadas WHERE id = NEW.tarea_id FOR UPDATE;
  IF t.vehiculo_id <> NEW.vehiculo_id THEN
    RAISE EXCEPTION 'tarea_id es de otro vehículo' USING ERRCODE = 'TT422';
  END IF;
  IF t.estado NOT IN ('pendiente', 'asignada') THEN RETURN NEW; END IF;

  UPDATE tt.tareas_programadas SET estado = 'cerrada' WHERE id = t.id;
  -- Las plantillas sin intervalo de km o días (requinteos) no se repiten.
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, origen_id)
  SELECT t.empresa_id, t.vehiculo_id, t.posicion_id, p.id, NEW.km + p.intervalo_km,
         NEW.realizado_en::date + p.intervalo_dias, NEW.id
  FROM tt.plantillas_tarea p
  WHERE p.id = t.plantilla_id AND p.activo AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL);
  RETURN NEW;
END $$;

CREATE TRIGGER intervenciones_cerrar_tarea
  AFTER INSERT ON tt.intervenciones
  FOR EACH ROW
  WHEN (NEW.tarea_id IS NOT NULL AND NOT (NEW.tipo = 'tarea' AND NEW.resultado IS NOT DISTINCT FROM 'rechazado'))
  EXECUTE FUNCTION tt.cerrar_tarea();

-- RN-09: anular un trabajo deshace sus efectos: cancela las tareas que generó y reabre la que cerró.
-- Si otro registro válido respalda la misma tarea, esta sigue cerrada y conserva su siguiente ejecución.
CREATE FUNCTION tt.revertir_tareas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE respaldada boolean; plantilla uuid;
BEGIN
  SELECT t.plantilla_id INTO plantilla FROM tt.tareas_programadas t WHERE t.id = NEW.tarea_id FOR UPDATE;
  respaldada := EXISTS (SELECT 1 FROM tt.intervenciones i
                        WHERE i.tarea_id = NEW.tarea_id AND i.id <> NEW.id AND i.anulado_por IS NULL
                          AND NOT (i.tipo = 'tarea' AND i.resultado IS NOT DISTINCT FROM 'rechazado'));

  UPDATE tt.tareas_programadas SET estado = 'cancelada'
  WHERE origen_id = NEW.id AND estado IN ('pendiente', 'asignada')
    AND NOT (respaldada AND plantilla_id = plantilla);

  -- Si la siguiente ejecución ya se hizo, reabrir la anterior no tendría sentido.
  IF NEW.tarea_id IS NOT NULL AND NOT respaldada
     AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas
                     WHERE origen_id = NEW.id AND plantilla_id = plantilla AND estado = 'cerrada') THEN
    UPDATE tt.tareas_programadas
    SET estado = CASE WHEN asignada_a IS NULL THEN 'pendiente' ELSE 'asignada' END::tt.estado_tarea
    WHERE id = NEW.tarea_id AND estado = 'cerrada';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER intervenciones_revertir_tareas
  AFTER UPDATE ON tt.intervenciones
  FOR EACH ROW
  WHEN (OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL)
  EXECUTE FUNCTION tt.revertir_tareas();

-- RF-10 y RN-02: el estado de la pieza sale de sus instalaciones, no de lo que diga el celular.
-- Una instalación por revisar no lo cambia hasta que se resuelva.
CREATE FUNCTION tt.actualizar_estado_pieza() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.hasta IS NULL AND NOT NEW.por_revisar THEN
    UPDATE tt.piezas SET estado = 'instalada' WHERE id = NEW.pieza_id AND estado <> 'instalada';
  ELSIF NEW.hasta IS NOT NULL THEN
    UPDATE tt.piezas SET estado = 'retirada'
    WHERE id = NEW.pieza_id AND estado IN ('instalada', 'en_bodega')
      AND NOT EXISTS (SELECT 1 FROM tt.instalaciones i WHERE i.pieza_id = NEW.pieza_id AND i.hasta IS NULL AND NOT i.por_revisar);
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER instalaciones_estado_pieza
  AFTER INSERT OR UPDATE ON tt.instalaciones
  FOR EACH ROW EXECUTE FUNCTION tt.actualizar_estado_pieza();

-- migrate:down
DROP TRIGGER instalaciones_estado_pieza ON tt.instalaciones;
DROP FUNCTION tt.actualizar_estado_pieza();
DROP TRIGGER intervenciones_revertir_tareas ON tt.intervenciones;
DROP FUNCTION tt.revertir_tareas();
DROP TRIGGER intervenciones_cerrar_tarea ON tt.intervenciones;
DROP FUNCTION tt.cerrar_tarea();

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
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

CREATE OR REPLACE FUNCTION tt.sync_push(p_lote jsonb) RETURNS jsonb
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

      -- RN-08: un resultado rechazado exige observación y una foto en el mismo lote. La foto llega
      -- con id de intervención y se revisa contra todo el lote, no contra la base.
      IF motivo IS NULL AND op = 'insert' AND tabla = 'intervenciones' AND datos->>'resultado' = 'rechazado' THEN
        IF coalesce(btrim(datos->>'observaciones'), '') = '' THEN
          motivo := 'RN-08: un resultado rechazado exige observaciones'; regla := 'RN-08';
        ELSIF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) f
                          WHERE f->>'tabla' = 'fotos' AND f->>'operacion' = 'insert'
                            AND lower(f->'datos'->>'intervencion_id') = fila::text) THEN
          motivo := 'RN-08: un resultado rechazado exige una foto en el mismo lote'; regla := 'RN-08';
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

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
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
