-- migrate:up
-- Herramientas del administrador (CAM-19): papeles que vencen, compras por aprobar, gastos, mínimo en bodega y vehículos parados.
ALTER TABLE tt.vehiculos ADD COLUMN parado_desde date, ADD COLUMN parado_motivo text;
ALTER TABLE tt.tipos_pieza ADD COLUMN minimo_bodega int CHECK (minimo_bodega > 0);
-- Una compra de menos de este valor se aprueba sola. NULL: todas esperan al administrador (RN-21).
ALTER TABLE tt.empresas ADD COLUMN aprobar_desde int CHECK (aprobar_desde > 0);

-- Lo que se renueva y vence: del vehículo, o la licencia de una persona. De ella solo se guarda la fecha (RN-22).
CREATE TABLE tt.documentos (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id),
  usuario_id      uuid REFERENCES tt.usuarios(id),
  tipo            text NOT NULL CHECK (tipo IN ('soat', 'tecnomecanica', 'poliza', 'tarjeta_operacion', 'licencia', 'otro')),
  nombre          text,                          -- qué es, si tipo = 'otro'
  numero          text,
  entidad         text,                          -- aseguradora, centro de diagnóstico, ...
  vence           date NOT NULL,
  activo          boolean NOT NULL DEFAULT true,
  creado_por      uuid REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK ((vehiculo_id IS NULL) <> (usuario_id IS NULL)),
  CHECK ((tipo = 'licencia') = (usuario_id IS NOT NULL)),
  CHECK (usuario_id IS NULL OR numero IS NULL),
  CHECK (tipo <> 'otro' OR nombre IS NOT NULL)
);

CREATE TABLE tt.solicitudes (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id), -- NULL: para bodega
  descripcion     text NOT NULL,
  cantidad        int NOT NULL DEFAULT 1 CHECK (cantidad > 0),
  valor_cop       int CHECK (valor_cop > 0),      -- el total que se espera gastar
  estado          text NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'aprobada', 'rechazada', 'comprada')),
  pedido_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  respondida_por  uuid REFERENCES tt.usuarios(id), -- NULL y aprobada: se aprobó sola por su valor
  respondida_en   timestamptz,
  respuesta       text,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq')
);

-- Lo que se paga y no es un repuesto registrado, que ya tiene su precio (RN-20). No se borra ni se corrige: se anula (RN-09).
CREATE TABLE tt.gastos (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id), -- NULL: de toda la flota
  categoria       text NOT NULL CHECK (categoria IN ('mano_de_obra', 'taller', 'grua', 'tramites', 'otro')),
  descripcion     text,
  valor_cop       int NOT NULL CHECK (valor_cop > 0),
  fecha           date NOT NULL,
  proveedor       text,
  factura         text,
  anulado_por     uuid REFERENCES tt.usuarios(id),
  motivo_anulacion text,
  creado_por      uuid REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL)
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['documentos', 'solicitudes', 'gastos'] LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
    EXECUTE format('CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync()', t);
    EXECUTE format('CREATE TRIGGER %I_tocar BEFORE UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila()', t, t);
    EXECUTE format('CREATE TRIGGER %I_bitacora AFTER INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora()', t, t);
    EXECUTE format('CREATE INDEX %I_sync ON tt.%I (empresa_id, seq)', t, t);
    EXECUTE format('CREATE TRIGGER %I_ediciones AFTER UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones()', t, t);
    EXECUTE format('CREATE TRIGGER %I_sin_borrado BEFORE DELETE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado()', t, t);
  END LOOP;
END $$;
-- La bitácora se lee por fecha, de la más nueva a la más vieja (RF-60).
CREATE INDEX bitacora_reciente ON tt.bitacora (empresa_id, id DESC);

-- RN-21: solo el administrador responde una compra, y lo respondido no cambia. Quien pide y quién responde salen de la sesión.
CREATE FUNCTION tt.validar_solicitud() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE limite int;
BEGIN
  IF tt.rol_actual() IS NULL THEN RETURN NEW; END IF; -- semillas y arreglos del dueño del proyecto
  IF TG_OP = 'INSERT' THEN
    SELECT aprobar_desde INTO limite FROM tt.empresas WHERE id = NEW.empresa_id;
    NEW.pedido_por := tt.usuario_actual();
    NEW.respondida_por := NULL;
    NEW.respuesta := NULL;
    NEW.estado := CASE WHEN NEW.valor_cop < limite THEN 'aprobada' ELSE 'pendiente' END;
    NEW.respondida_en := CASE WHEN NEW.estado = 'aprobada' THEN now() END;
    RETURN NEW;
  END IF;
  IF OLD.estado <> 'pendiente' AND (NEW.descripcion, NEW.cantidad, NEW.valor_cop, NEW.vehiculo_id, NEW.respuesta)
       IS DISTINCT FROM (OLD.descripcion, OLD.cantidad, OLD.valor_cop, OLD.vehiculo_id, OLD.respuesta) THEN
    RAISE EXCEPTION 'RN-21: una compra ya respondida no se cambia' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado = OLD.estado THEN RETURN NEW; END IF;
  IF OLD.estado = 'pendiente' AND NEW.estado IN ('aprobada', 'rechazada') THEN
    IF tt.rol_actual() <> 'administrador' THEN
      RAISE EXCEPTION 'RN-21: solo el administrador aprueba o rechaza una compra' USING ERRCODE = 'TT422';
    END IF;
    IF NEW.estado = 'rechazada' AND coalesce(btrim(NEW.respuesta), '') = '' THEN
      RAISE EXCEPTION 'para rechazar una compra escriba por qué' USING ERRCODE = 'TT422';
    END IF;
    NEW.respondida_por := tt.usuario_actual();
    NEW.respondida_en := now();
  ELSIF NOT (OLD.estado = 'aprobada' AND NEW.estado = 'comprada') THEN
    RAISE EXCEPTION 'la compra ya está %', OLD.estado USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER solicitudes_validar BEFORE INSERT OR UPDATE ON tt.solicitudes FOR EACH ROW EXECUTE FUNCTION tt.validar_solicitud();

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'horas_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion',
               'pedido_por', 'respondida_por', 'respondida_en']
$$;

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
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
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

CREATE OR REPLACE FUNCTION tt.quitar_datos(p_empresa uuid, p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = p_empresa AND asignada_a = p_usuario AND estado IN ('pendiente', 'asignada');
  UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = p_empresa AND conductor_id = p_usuario;
  UPDATE tt.documentos SET activo = false, entidad = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  DELETE FROM tt.refresh_tokens WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
  WHERE empresa_id = p_empresa AND id = p_usuario;
  -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
  UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
  WHERE empresa_id = p_empresa AND tabla = 'usuarios' AND fila_id = p_usuario;
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

GRANT SELECT, INSERT, UPDATE ON tt.documentos, tt.solicitudes, tt.gastos TO tt_app;

-- migrate:down
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'horas_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion']
$$;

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

CREATE OR REPLACE FUNCTION tt.quitar_datos(p_empresa uuid, p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = p_empresa AND asignada_a = p_usuario AND estado IN ('pendiente', 'asignada');
  UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = p_empresa AND conductor_id = p_usuario;
  DELETE FROM tt.refresh_tokens WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
  WHERE empresa_id = p_empresa AND id = p_usuario;
  -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
  UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
  WHERE empresa_id = p_empresa AND tabla = 'usuarios' AND fila_id = p_usuario;
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

DROP TABLE tt.gastos, tt.solicitudes, tt.documentos;
DROP FUNCTION tt.validar_solicitud();
DROP INDEX tt.bitacora_reciente;
ALTER TABLE tt.empresas DROP COLUMN aprobar_desde;
ALTER TABLE tt.tipos_pieza DROP COLUMN minimo_bodega;
ALTER TABLE tt.vehiculos DROP COLUMN parado_desde, DROP COLUMN parado_motivo;
