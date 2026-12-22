-- migrate:up
-- RNF-02: cuándo se hizo el último cambio de cada campo editable, para comparar con los que llegan tarde.
CREATE TABLE tt.ediciones_campo (
  empresa_id  uuid NOT NULL REFERENCES tt.empresas(id),
  tabla       text NOT NULL,
  fila_id     uuid NOT NULL,
  campo       text NOT NULL,
  hecho_en    timestamptz NOT NULL,
  PRIMARY KEY (tabla, fila_id, campo)
);
ALTER TABLE tt.ediciones_campo ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.ediciones_campo FORCE ROW LEVEL SECURITY;
CREATE POLICY ediciones_campo_empresa ON tt.ediciones_campo
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());

-- Anota los campos que cambiaron. app.hecho_en la fija sync_push con la hora del celular; en línea vale la de ahora.
CREATE FUNCTION tt.anotar_ediciones() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tt.ediciones_campo (empresa_id, tabla, fila_id, campo, hecho_en)
  SELECT NEW.empresa_id, TG_TABLE_NAME, NEW.id, x.key,
         coalesce(nullif(current_setting('app.hecho_en', true), '')::timestamptz, now())
  FROM jsonb_each(to_jsonb(NEW)) x
  WHERE x.value IS DISTINCT FROM to_jsonb(OLD)->x.key
    AND x.key <> ALL (tt.sync_columnas_protegidas())
  ON CONFLICT (tabla, fila_id, campo) DO UPDATE SET hecho_en = excluded.hecho_en;
  RETURN NEW;
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['vehiculos','piezas','proveedores','tareas_programadas','tipos_pieza','plantillas_tarea'] LOOP
    EXECUTE format('CREATE TRIGGER %I_ediciones AFTER UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones()', t, t);
  END LOOP;
END $$;

-- De los campos que llegan, los que ya tienen un cambio hecho después.
CREATE FUNCTION tt.campos_superados(p_tabla text, p_fila uuid, p_datos jsonb, p_hecho timestamptz) RETURNS jsonb
LANGUAGE sql STABLE AS $$
  SELECT coalesce(jsonb_object_agg(x.key, x.value), '{}')
  FROM jsonb_each(p_datos) x
  JOIN tt.ediciones_campo e ON e.tabla = p_tabla AND e.fila_id = p_fila AND e.campo = x.key
  WHERE e.hecho_en > p_hecho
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
  hecho timestamptz; superados jsonb;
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
        -- HU-09: el técnico registra la pieza que está instalando. Suelta, en bodega, no.
        IF tabla = 'piezas' AND op = 'insert' AND rol = 'tecnico' THEN
          motivo := CASE WHEN EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) i
                                      WHERE i->>'tabla' = 'instalaciones' AND i->>'operacion' = 'insert'
                                        AND lower(i->'datos'->>'pieza_id') = fila::text)
                         THEN NULL ELSE 'el técnico solo registra una pieza junto con su instalación' END;
        END IF;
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
        ELSIF tabla = 'fotos' AND rol = 'conductor'
              AND NOT EXISTS (SELECT 1 FROM tt.novedades v WHERE v.id = (datos->>'novedad_id')::uuid AND v.reportado_por = usuario) THEN
          motivo := 'el conductor solo adjunta fotos a sus novedades';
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
          -- RNF-02: por cada campo gana el cambio que se hizo más tarde, no el que llegó más tarde. Un reloj adelantado
          -- cuenta como ahora. La fila se bloquea primero para que dos lotes no comparen a la vez.
          hecho := least(coalesce((c->>'hecho_en')::timestamptz, now()), now());
          EXECUTE format('SELECT 1 FROM tt.%I WHERE id = $1 FOR UPDATE', tabla) USING fila;
          superados := tt.campos_superados(tabla, fila, datos, hecho);
          datos := datos - ARRAY(SELECT jsonb_object_keys(superados));
          PERFORM set_config('app.hecho_en', hecho::text, true);
          IF datos = '{}' THEN
            -- Nada que cambiar, pero la fila avanza su seq: así el celular que perdió recibe el valor vigente.
            EXECUTE format('UPDATE tt.%I SET actualizado_en = now() WHERE id = $1', tabla) USING fila;
          ELSE
            SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k;
            EXECUTE format('UPDATE tt.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1)) WHERE id = $2',
                           tabla, lista, lista, tabla) USING datos, fila;
          END IF;
          GET DIAGNOSTICS n = ROW_COUNT;
          PERFORM set_config('app.hecho_en', '', true);
          IF n = 1 AND superados <> '{}' THEN
            INSERT INTO tt.bitacora (empresa_id, tabla, fila_id, operacion, usuario_id, despues)
            VALUES (empresa, tabla, fila, 'DESCARTADO', usuario, superados);
            conflictos := conflictos || jsonb_build_object('id', fila, 'tabla', tabla, 'motivo',
              'hay un cambio más reciente en: ' || (SELECT string_agg(k, ', ' ORDER BY k) FROM jsonb_object_keys(superados) k));
          END IF;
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

-- migrate:down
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
        -- HU-09: el técnico registra la pieza que está instalando. Suelta, en bodega, no.
        IF tabla = 'piezas' AND op = 'insert' AND rol = 'tecnico' THEN
          motivo := CASE WHEN EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) i
                                      WHERE i->>'tabla' = 'instalaciones' AND i->>'operacion' = 'insert'
                                        AND lower(i->'datos'->>'pieza_id') = fila::text)
                         THEN NULL ELSE 'el técnico solo registra una pieza junto con su instalación' END;
        END IF;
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
        ELSIF tabla = 'fotos' AND rol = 'conductor'
              AND NOT EXISTS (SELECT 1 FROM tt.novedades v WHERE v.id = (datos->>'novedad_id')::uuid AND v.reportado_por = usuario) THEN
          motivo := 'el conductor solo adjunta fotos a sus novedades';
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

DROP FUNCTION tt.campos_superados(text, uuid, jsonb, timestamptz);
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['vehiculos','piezas','proveedores','tareas_programadas','tipos_pieza','plantillas_tarea'] LOOP
    EXECUTE format('DROP TRIGGER %I_ediciones ON tt.%I', t, t);
  END LOOP;
END $$;
DROP FUNCTION tt.anotar_ediciones();
DROP TABLE tt.ediciones_campo;
