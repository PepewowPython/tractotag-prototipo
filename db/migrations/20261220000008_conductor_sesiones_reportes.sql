-- migrate:up
-- Conductor limitado a su vehículo (RF-22), sesiones revocables, reportes (RF-21), primeras tareas (RF-13)
-- y carga inicial de 12 meses. La bitácora deja de guardar el hash de las claves y el token de avisos.

ALTER TABLE tt.vehiculos ADD COLUMN conductor_id uuid REFERENCES tt.usuarios(id);
ALTER TABLE tt.usuarios ADD COLUMN acceso_seq bigint NOT NULL DEFAULT 0;
ALTER TABLE tt.dispositivos ADD COLUMN carga_seq bigint NOT NULL DEFAULT 0;
CREATE INDEX vehiculos_conductor ON tt.vehiculos (conductor_id) WHERE conductor_id IS NOT NULL;
CREATE UNIQUE INDEX usuarios_telefono ON tt.usuarios (empresa_id, telefono) WHERE telefono IS NOT NULL;

-- Refresh tokens emitidos. La familia une los que salieron del mismo inicio de sesión: si alguien
-- reutiliza uno ya cambiado, se revoca la familia completa.
CREATE TABLE tt.refresh_tokens (
  id              uuid PRIMARY KEY,
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  usuario_id      uuid NOT NULL REFERENCES tt.usuarios(id),
  dispositivo_id  uuid REFERENCES tt.dispositivos(id),
  familia         uuid NOT NULL,
  vence_en        timestamptz NOT NULL,
  usado_en        timestamptz,
  revocado_en     timestamptz,
  creado_en       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX refresh_tokens_familia ON tt.refresh_tokens (familia);
CREATE INDEX refresh_tokens_usuario ON tt.refresh_tokens (usuario_id, dispositivo_id) WHERE revocado_en IS NULL;

-- Reportes del historial de un vehículo (RF-21).
CREATE TABLE tt.reportes (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES tt.vehiculos(id),
  formato         text NOT NULL CHECK (formato IN ('pdf', 'xlsx')),
  desde           date,
  hasta           date,
  incluir_fotos   boolean NOT NULL DEFAULT false,
  estado          text NOT NULL DEFAULT 'en_cola' CHECK (estado IN ('en_cola', 'procesando', 'listo', 'fallido')),
  pedido_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  terminado_en    timestamptz
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['refresh_tokens','reportes'] LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
  END LOOP;
END $$;

-- Lo que ve un conductor: sus vehículos y los remolques que llevan enganchados.
CREATE FUNCTION tt.vehiculos_de_conductor(p_usuario uuid) RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
  SELECT v.id FROM tt.vehiculos v WHERE v.conductor_id = p_usuario
  UNION
  SELECT a.remolque_id FROM tt.acoples a JOIN tt.vehiculos v ON v.id = a.tracto_id
  WHERE v.conductor_id = p_usuario AND a.hasta IS NULL
$$;

-- Cuando cambia lo que un usuario puede ver, su siguiente pull responde 410 y la app recarga.
CREATE FUNCTION tt.cambio_conductor() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE previo uuid;
BEGIN
  IF TG_OP = 'UPDATE' THEN previo := OLD.conductor_id; END IF;
  IF NEW.conductor_id IS NOT DISTINCT FROM previo THEN RETURN NEW; END IF;
  IF NEW.conductor_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM tt.usuarios u WHERE u.id = NEW.conductor_id AND u.empresa_id = NEW.empresa_id
                                     AND u.rol = 'conductor' AND u.activo) THEN
    RAISE EXCEPTION 'conductor_id debe ser un conductor activo de la empresa' USING ERRCODE = 'TT400';
  END IF;
  UPDATE tt.usuarios SET acceso_seq = nextval('tt.sync_seq') WHERE id IN (previo, NEW.conductor_id);
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_conductor AFTER INSERT OR UPDATE ON tt.vehiculos
  FOR EACH ROW EXECUTE FUNCTION tt.cambio_conductor();

CREATE FUNCTION tt.cambio_acople() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET acceso_seq = nextval('tt.sync_seq')
  WHERE id = (SELECT v.conductor_id FROM tt.vehiculos v WHERE v.id = NEW.tracto_id);
  RETURN NEW;
END $$;
CREATE TRIGGER acoples_conductor AFTER INSERT OR UPDATE ON tt.acoples
  FOR EACH ROW EXECUTE FUNCTION tt.cambio_acople();

CREATE FUNCTION tt.cambio_rol() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.acceso_seq := nextval('tt.sync_seq');
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_cambio_rol BEFORE UPDATE ON tt.usuarios
  FOR EACH ROW WHEN (OLD.rol IS DISTINCT FROM NEW.rol) EXECUTE FUNCTION tt.cambio_rol();

-- RF-13: al registrar un vehículo quedan programadas sus tareas recurrentes desde el kilometraje de hoy.
-- Las que nacen de un cambio de pieza (disparador) no se programan aquí.
CREATE FUNCTION tt.programar_iniciales(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE n int;
BEGIN
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha)
  SELECT v.empresa_id, v.id, pos.id, p.id, v.km_actual + p.intervalo_km, current_date + p.intervalo_dias
  FROM tt.vehiculos v
  JOIN tt.plantillas_tarea p ON p.empresa_id = v.empresa_id AND p.activo AND p.disparador IS NULL
                            AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL)
  LEFT JOIN tt.posiciones pos ON pos.vehiculo_id = v.id AND pos.tipo = p.tipo_posicion AND pos.activo
  WHERE v.id = p_vehiculo AND (p.tipo_posicion IS NULL OR pos.id IS NOT NULL)
    AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t
                    WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      AND t.estado IN ('pendiente', 'asignada'));
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

CREATE OR REPLACE FUNCTION tt.registrar_bitacora() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tt.bitacora (empresa_id, tabla, fila_id, operacion, usuario_id, antes, despues)
  VALUES (NEW.empresa_id, TG_TABLE_NAME, NEW.id, TG_OP,
          nullif(current_setting('app.usuario_id', true), '')::uuid,
          CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) - ARRAY['hash_clave', 'token_push'] END,
          to_jsonb(NEW) - ARRAY['hash_clave', 'token_push']);
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion']
$$;

CREATE OR REPLACE FUNCTION tt.actualizar_estado_pieza() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.hasta IS NULL AND NOT NEW.por_revisar THEN
    -- Se actualiza aunque ya diga instalada: avanza su seq y así la recibe el conductor del vehículo.
    UPDATE tt.piezas SET estado = 'instalada' WHERE id = NEW.pieza_id;
  ELSIF NEW.hasta IS NOT NULL THEN
    UPDATE tt.piezas SET estado = 'retirada'
    WHERE id = NEW.pieza_id AND estado IN ('instalada', 'en_bodega')
      AND NOT EXISTS (SELECT 1 FROM tt.instalaciones i WHERE i.pieza_id = NEW.pieza_id AND i.hasta IS NULL AND NOT i.por_revisar);
  END IF;
  RETURN NEW;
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

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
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

-- Lo que la bitácora ya tenía guardado de las claves.
UPDATE tt.bitacora SET antes = antes - ARRAY['hash_clave', 'token_push'], despues = despues - ARRAY['hash_clave', 'token_push']
WHERE tabla IN ('usuarios', 'dispositivos');

-- migrate:down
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

CREATE OR REPLACE FUNCTION tt.actualizar_estado_pieza() RETURNS trigger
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

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'anulado_por', 'motivo_anulacion']
$$;

CREATE OR REPLACE FUNCTION tt.registrar_bitacora() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tt.bitacora (empresa_id, tabla, fila_id, operacion, usuario_id, antes, despues)
  VALUES (NEW.empresa_id, TG_TABLE_NAME, NEW.id, TG_OP,
          nullif(current_setting('app.usuario_id', true), '')::uuid,
          CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) END,
          to_jsonb(NEW));
  RETURN NEW;
END $$;

DROP FUNCTION tt.programar_iniciales(uuid);
DROP TRIGGER usuarios_cambio_rol ON tt.usuarios;
DROP FUNCTION tt.cambio_rol();
DROP TRIGGER acoples_conductor ON tt.acoples;
DROP FUNCTION tt.cambio_acople();
DROP TRIGGER vehiculos_conductor ON tt.vehiculos;
DROP FUNCTION tt.cambio_conductor();
DROP FUNCTION tt.vehiculos_de_conductor(uuid);
DROP TABLE tt.reportes;
DROP TABLE tt.refresh_tokens;
DROP INDEX tt.usuarios_telefono;
ALTER TABLE tt.dispositivos DROP COLUMN carga_seq;
ALTER TABLE tt.usuarios DROP COLUMN acceso_seq;
ALTER TABLE tt.vehiculos DROP COLUMN conductor_id;
