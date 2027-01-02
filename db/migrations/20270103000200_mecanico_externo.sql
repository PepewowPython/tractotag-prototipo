-- migrate:up
-- Mecánico externo por trabajo (CAM-30, docs/plan-mecanico-externo.md). Lo que tiene permisos es el trabajo, no la persona:
-- el jefe de taller o el administrador lo abre sobre un vehículo, la app da un código de un solo uso, el mecánico entra con él,
-- ve solo ese vehículo, manda su cotización con fotos y novedades, y quien lo llamó la aprueba o la rechaza.
-- El externo no sincroniza: todo lo suyo va en línea, por funciones de este archivo.

-- 1. Permisos como listas de roles permitidos (parte 1 del plan). sync_regla y sync_pull trataban aparte solo al conductor:
--    cualquier otro rol recibía y escribía como un técnico o un jefe.
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Solo estos cuatro roles sincronizan. Un rol nuevo (el mecánico externo, CAM-30) queda fuera hasta que se diga qué ve.
    WHEN p_rol IS NULL OR p_rol NOT IN ('conductor', 'tecnico', 'jefe_taller', 'administrador') THEN 'tu rol no sincroniza'
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'facturas_compra' AND p_operacion NOT IN ('insert', 'update', 'anular') THEN
      'operación no soportada para facturas_compra'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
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
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios', 'facturas_compra') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura', 'factura_compra_id'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  -- Lista de roles permitidos: los que no están, como el mecánico externo (CAM-30), no reciben nada.
  IF coalesce(tt.rol_actual(), '') NOT IN ('conductor', 'tecnico', 'jefe_taller', 'administrador') THEN
    RAISE EXCEPTION 'tu rol no sincroniza' USING ERRCODE = 'TT403';
  END IF;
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
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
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
    -- CAM-29: las facturas de los últimos 12 meses y las de repuestos que siguen en uso, solo para quien ve costos.
    UNION ALL SELECT 'facturas_compra', seq, to_jsonb(x) FROM tt.facturas_compra x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date OR EXISTS (
                  SELECT 1 FROM tt.piezas p WHERE p.factura_compra_id = x.id AND p.estado IN ('en_bodega', 'instalada')))
    -- Los inventarios van todos: se comparan de un año a otro.
    UNION ALL SELECT 'inventarios', seq, to_jsonb(x) FROM tt.inventarios x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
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


-- 2. El trabajo externo.
CREATE TABLE tt.trabajos_externos (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id      uuid NOT NULL REFERENCES tt.vehiculos(id),
  descripcion      text NOT NULL CHECK (char_length(btrim(descripcion)) BETWEEN 3 AND 500), -- qué va a hacer, en palabras del jefe
  nombre           text NOT NULL CHECK (char_length(btrim(nombre)) BETWEEN 2 AND 120),      -- del mecánico o su taller
  celular          text NOT NULL CHECK (celular ~ '^\+?[0-9]{7,15}$'),                     -- a donde se le manda el código
  mecanico_id      uuid REFERENCES tt.usuarios(id),  -- su usuario, con rol externo; nace al usar el código
  codigo_huella    text UNIQUE,                      -- HMAC del código con la clave del servidor; NULL una vez usado
  codigo_vence_en  timestamptz,
  dias             smallint NOT NULL DEFAULT 3 CHECK (dias BETWEEN 1 AND 30),
  activado_en      timestamptz,
  vence_en         timestamptz,
  estado           text NOT NULL DEFAULT 'invitado' CHECK (estado IN ('invitado', 'activo', 'terminado', 'quitado')),
  aviso_terminado  timestamptz,                      -- el mecánico tocó "Terminé"; la cuenta sigue hasta que el jefe cierre
  creado_por       uuid NOT NULL REFERENCES tt.usuarios(id),
  creado_en        timestamptz NOT NULL DEFAULT now(),
  cerrado_por      uuid REFERENCES tt.usuarios(id),
  cerrado_en       timestamptz,
  motivo_cierre    text CHECK (char_length(motivo_cierre) <= 300),
  actualizado_en   timestamptz NOT NULL DEFAULT now(),
  CHECK (estado IN ('invitado', 'quitado') OR mecanico_id IS NOT NULL AND activado_en IS NOT NULL AND vence_en IS NOT NULL),
  CHECK (estado IN ('invitado', 'activo') OR cerrado_en IS NOT NULL),
  CHECK (estado = 'invitado' OR codigo_huella IS NULL),
  CHECK (vence_en IS NULL OR vence_en <= activado_en + interval '30 days')
);
CREATE UNIQUE INDEX trabajos_externos_mecanico ON tt.trabajos_externos (mecanico_id) WHERE mecanico_id IS NOT NULL;
CREATE INDEX trabajos_externos_empresa ON tt.trabajos_externos (empresa_id, creado_en DESC);
ALTER TABLE tt.trabajos_externos ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.trabajos_externos FORCE ROW LEVEL SECURITY;
CREATE POLICY trabajos_externos_empresa ON tt.trabajos_externos
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER trabajos_externos_bitacora AFTER INSERT OR UPDATE ON tt.trabajos_externos
  FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER trabajos_externos_sin_borrado BEFORE DELETE ON tt.trabajos_externos
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Lo que el mecánico cobraría. Una sola por decidir en cada trabajo: la nueva reemplaza a la anterior.
CREATE TABLE tt.cotizaciones_externas (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  trabajo_id       uuid NOT NULL REFERENCES tt.trabajos_externos(id),
  mano_obra_cop    numeric(14, 2) NOT NULL CHECK (mano_obra_cop >= 0),
  repuestos_cop    numeric(14, 2) NOT NULL CHECK (repuestos_cop >= 0),
  detalle          text CHECK (char_length(detalle) <= 2000),  -- qué repuestos y qué hará, en sus palabras
  dias_estimados   smallint CHECK (dias_estimados BETWEEN 0 AND 90),
  novedades        uuid[] NOT NULL DEFAULT '{}',              -- las que reportó con ella, en tt.novedades
  estado           text NOT NULL DEFAULT 'enviada' CHECK (estado IN ('enviada', 'aprobada', 'rechazada', 'reemplazada')),
  enviada_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  enviada_en       timestamptz NOT NULL DEFAULT now(),
  decidida_por     uuid REFERENCES tt.usuarios(id),
  decidida_en      timestamptz,
  motivo           text CHECK (char_length(motivo) <= 300),
  CHECK (mano_obra_cop + repuestos_cop > 0),
  CHECK (estado <> 'rechazada' OR char_length(btrim(motivo)) > 0),
  CHECK ((estado IN ('aprobada', 'rechazada')) = (decidida_en IS NOT NULL AND decidida_por IS NOT NULL))
);
CREATE UNIQUE INDEX cotizaciones_externas_por_decidir ON tt.cotizaciones_externas (trabajo_id) WHERE estado = 'enviada';
CREATE INDEX cotizaciones_externas_trabajo ON tt.cotizaciones_externas (trabajo_id, enviada_en DESC);
ALTER TABLE tt.cotizaciones_externas ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.cotizaciones_externas FORCE ROW LEVEL SECURITY;
CREATE POLICY cotizaciones_externas_empresa ON tt.cotizaciones_externas
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER cotizaciones_externas_bitacora AFTER INSERT OR UPDATE ON tt.cotizaciones_externas
  FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER cotizaciones_externas_sin_borrado BEFORE DELETE ON tt.cotizaciones_externas
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Fotos del mecánico. Van aparte de tt.fotos porque no se sincronizan: se ven en línea, desde el trabajo.
CREATE TABLE tt.fotos_externas (
  id               uuid PRIMARY KEY,                 -- la genera el celular
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  trabajo_id       uuid NOT NULL REFERENCES tt.trabajos_externos(id),
  cotizacion_id    uuid REFERENCES tt.cotizaciones_externas(id),
  ruta             text NOT NULL,                    -- '<empresa_id>/externos/<trabajo_id>/<foto_id>.jpg'
  bytes            int CHECK (bytes > 0),
  subida           boolean NOT NULL DEFAULT false,
  creado_en        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX fotos_externas_trabajo ON tt.fotos_externas (trabajo_id);
ALTER TABLE tt.fotos_externas ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.fotos_externas FORCE ROW LEVEL SECURITY;
CREATE POLICY fotos_externas_empresa ON tt.fotos_externas
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER fotos_externas_sin_borrado BEFORE DELETE ON tt.fotos_externas
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Su usuario no guarda el celular: queda en el trabajo, que solo ve quien lo llamó. Así no llega a los celulares de la empresa
-- ni choca con el teléfono de un empleado.
ALTER TABLE tt.usuarios DROP CONSTRAINT usuarios_contacto,
  ADD CONSTRAINT usuarios_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL OR borrado_en IS NOT NULL OR rol = 'externo');

-- 3. Quién llama a un externo: el jefe de taller o el administrador. Con el plan individual también (la persona es jefe).
CREATE FUNCTION tt.exigir_llama_externos() RETURNS void
LANGUAGE plpgsql STABLE AS $$
BEGIN
  IF coalesce(tt.rol_actual(), '') NOT IN ('jefe_taller', 'administrador') THEN
    RAISE EXCEPTION 'Solo el jefe de taller o el administrador manejan mecánicos externos' USING ERRCODE = 'TT403';
  END IF;
END $$;

-- El trabajo del externo de la sesión, solo si sigue activo y no ha vencido. El vencimiento lo revisa la base en cada
-- petición, no el celular.
CREATE FUNCTION tt.trabajo_de_externo() RETURNS tt.trabajos_externos
LANGUAGE plpgsql STABLE AS $$
DECLARE t tt.trabajos_externos;
BEGIN
  IF tt.rol_actual() IS DISTINCT FROM 'externo' THEN
    RAISE EXCEPTION 'Esto es solo para el mecánico externo' USING ERRCODE = 'TT403';
  END IF;
  SELECT * INTO t FROM tt.trabajos_externos WHERE mecanico_id = tt.usuario_actual() AND estado = 'activo' AND vence_en > now();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Su trabajo ya terminó o venció. Si falta algo, pida a quien lo llamó un código nuevo.' USING ERRCODE = 'TT401';
  END IF;
  RETURN t;
END $$;

-- Lo que ve un externo: el vehículo de su trabajo, mientras esté activo. Sin remolques.
CREATE FUNCTION tt.vehiculos_de_externo(p_usuario uuid) RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
  SELECT t.vehiculo_id FROM tt.trabajos_externos t
  WHERE t.mecanico_id = p_usuario AND t.estado = 'activo' AND t.vence_en > now()
$$;

-- El jefe abre el trabajo. p_huella es el HMAC del código que la API le muestra una sola vez.
CREATE FUNCTION tt.crear_trabajo_externo(p_vehiculo uuid, p_descripcion text, p_nombre text, p_celular text, p_dias int, p_huella text)
RETURNS uuid
LANGUAGE plpgsql AS $$
DECLARE id uuid;
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF NOT EXISTS (SELECT 1 FROM tt.vehiculos WHERE vehiculos.id = p_vehiculo AND activo) THEN
    RAISE EXCEPTION 'El vehículo no existe o está dado de baja' USING ERRCODE = 'TT400';
  END IF;
  -- Tractotag cobra por vehículo y no por persona: el tope evita que los externos se usen como usuarios sin costo.
  PERFORM 1 FROM tt.empresas WHERE empresas.id = tt.empresa_actual() FOR UPDATE;
  IF (SELECT count(*) FROM tt.trabajos_externos t WHERE t.estado = 'invitado' AND t.codigo_vence_en > now()
        OR t.estado = 'activo' AND t.vence_en > now()) >= 20 THEN
    RAISE EXCEPTION 'Ya hay 20 trabajos externos abiertos. Termine alguno antes de abrir otro.' USING ERRCODE = 'TT422';
  END IF;
  INSERT INTO tt.trabajos_externos (empresa_id, vehiculo_id, descripcion, nombre, celular, dias, codigo_huella, codigo_vence_en, creado_por)
  VALUES (tt.empresa_actual(), p_vehiculo, btrim(p_descripcion), btrim(p_nombre), p_celular, coalesce(p_dias, 3), p_huella,
          now() + interval '24 hours', tt.usuario_actual())
  RETURNING trabajos_externos.id INTO id;
  RETURN id;
END $$;

-- Otro código para un trabajo que nadie ha activado (el primero se perdió o venció). El anterior deja de servir.
CREATE FUNCTION tt.nuevo_codigo_externo(p_trabajo uuid, p_huella text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.exigir_llama_externos();
  UPDATE tt.trabajos_externos SET codigo_huella = p_huella, codigo_vence_en = now() + interval '24 hours', actualizado_en = now()
  WHERE id = p_trabajo AND estado = 'invitado';
  IF NOT FOUND THEN RAISE EXCEPTION 'Ese trabajo ya se activó o se cerró' USING ERRCODE = 'TT409'; END IF;
END $$;

-- El mecánico usa el código. Todavía no hay sesión: corre como el dueño de las tablas, igual que el login.
-- El código sirve una vez y durante 24 horas. Crea su usuario (sin contraseña: la sesión queda atada al celular).
CREATE FUNCTION tt.activar_trabajo_externo(p_huella text)
RETURNS TABLE (usuario_id uuid, empresa_id uuid, nombre text, vence_en timestamptz)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE t tt.trabajos_externos; u uuid;
BEGIN
  IF p_huella IS NULL THEN RETURN; END IF;
  SELECT * INTO t FROM tt.trabajos_externos x
  WHERE x.codigo_huella = p_huella AND x.estado = 'invitado' AND x.codigo_vence_en > now() FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;
  PERFORM set_config('app.empresa_id', t.empresa_id::text, true);
  INSERT INTO tt.usuarios (empresa_id, nombre, rol, acepto_politica)
  VALUES (t.empresa_id, t.nombre, 'externo', now())
  RETURNING id INTO u;
  PERFORM set_config('app.usuario_id', u::text, true);
  UPDATE tt.trabajos_externos x
  SET estado = 'activo', mecanico_id = u, codigo_huella = NULL, activado_en = now(), vence_en = now() + make_interval(days => t.dias),
      actualizado_en = now()
  WHERE x.id = t.id;
  RETURN QUERY SELECT u, t.empresa_id, t.nombre, now() + make_interval(days => t.dias);
END $$;

-- El jefe cierra el trabajo (o quita una invitación que nadie usó). Se cierran las sesiones del mecánico de inmediato.
CREATE FUNCTION tt.terminar_trabajo_externo(p_trabajo uuid, p_motivo text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos;
BEGIN
  PERFORM tt.exigir_llama_externos();
  SELECT * INTO t FROM tt.trabajos_externos WHERE id = p_trabajo FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'El trabajo no existe' USING ERRCODE = 'TT400'; END IF;
  IF t.estado NOT IN ('invitado', 'activo') THEN RAISE EXCEPTION 'Ese trabajo ya está cerrado' USING ERRCODE = 'TT409'; END IF;
  UPDATE tt.trabajos_externos
  SET estado = CASE WHEN t.estado = 'invitado' THEN 'quitado' ELSE 'terminado' END, codigo_huella = NULL,
      cerrado_por = tt.usuario_actual(), cerrado_en = now(), motivo_cierre = nullif(btrim(p_motivo), ''), actualizado_en = now()
  WHERE id = p_trabajo;
  IF t.mecanico_id IS NOT NULL THEN
    UPDATE tt.usuarios SET activo = false WHERE id = t.mecanico_id;
    UPDATE tt.refresh_tokens SET revocado_en = now() WHERE usuario_id = t.mecanico_id AND revocado_en IS NULL;
    -- La que quedó sin decidir no se puede aprobar después.
    UPDATE tt.cotizaciones_externas SET estado = 'reemplazada' WHERE trabajo_id = p_trabajo AND estado = 'enviada';
  END IF;
END $$;

-- Más días para un trabajo activo o vencido, hasta 30 desde que se activó.
CREATE FUNCTION tt.alargar_trabajo_externo(p_trabajo uuid, p_dias int) RETURNS timestamptz
LANGUAGE plpgsql AS $$
DECLARE hasta timestamptz;
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF p_dias IS NULL OR p_dias NOT BETWEEN 1 AND 30 THEN RAISE EXCEPTION 'Entre 1 y 30 días' USING ERRCODE = 'TT400'; END IF;
  UPDATE tt.trabajos_externos SET vence_en = least(greatest(vence_en, now()) + make_interval(days => p_dias), activado_en + interval '30 days'),
                                  actualizado_en = now()
  WHERE id = p_trabajo AND estado = 'activo'
  RETURNING vence_en INTO hasta;
  IF NOT FOUND THEN RAISE EXCEPTION 'Solo se alarga un trabajo activo' USING ERRCODE = 'TT409'; END IF;
  IF hasta <= now() THEN RAISE EXCEPTION 'Ya pasaron los 30 días del trabajo. Abra uno nuevo.' USING ERRCODE = 'TT422'; END IF;
  RETURN hasta;
END $$;

-- El mecánico anuncia una foto antes de subirla. Devuelve la ruta; el archivo lo marca subido la API al recibirlo.
CREATE FUNCTION tt.foto_externa(p_foto uuid) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos := tt.trabajo_de_externo(); r text;
BEGIN
  IF (SELECT count(*) FROM tt.fotos_externas WHERE trabajo_id = t.id) >= 40 THEN
    RAISE EXCEPTION 'Ya subió 40 fotos en este trabajo' USING ERRCODE = 'TT422';
  END IF;
  r := t.empresa_id || '/externos/' || t.id || '/' || p_foto || '.jpg';
  INSERT INTO tt.fotos_externas (id, empresa_id, trabajo_id, ruta) VALUES (p_foto, t.empresa_id, t.id, r)
  ON CONFLICT (id) DO NOTHING;
  IF NOT EXISTS (SELECT 1 FROM tt.fotos_externas WHERE id = p_foto AND trabajo_id = t.id AND NOT subida) THEN
    RAISE EXCEPTION 'Esa foto ya se subió' USING ERRCODE = 'TT409';
  END IF;
  RETURN r;
END $$;

-- El mecánico manda su cotización. Las novedades que escribe quedan en el vehículo como cualquier otra (las ve la empresa al
-- sincronizar) y las fotos, ya subidas, quedan con la cotización. Una nueva reemplaza a la que esperaba decisión.
CREATE FUNCTION tt.enviar_cotizacion(p_id uuid, p_mano_obra numeric, p_repuestos numeric, p_detalle text, p_dias int,
                                     p_novedades text[], p_fotos uuid[]) RETURNS uuid
LANGUAGE plpgsql AS $$
DECLARE
  t tt.trabajos_externos := tt.trabajo_de_externo();
  km int;
  nuevas uuid[] := '{}';
  n text;
  nid uuid;
BEGIN
  IF EXISTS (SELECT 1 FROM tt.cotizaciones_externas WHERE id = p_id) THEN
    RETURN p_id; -- el mismo envío repetido por falta de señal
  END IF;
  IF coalesce(array_length(p_novedades, 1), 0) > 10 OR coalesce(array_length(p_fotos, 1), 0) > 10 THEN
    RAISE EXCEPTION 'Hasta 10 novedades y 10 fotos por cotización' USING ERRCODE = 'TT400';
  END IF;
  IF EXISTS (SELECT 1 FROM unnest(coalesce(p_fotos, '{}')) f
             WHERE NOT EXISTS (SELECT 1 FROM tt.fotos_externas x WHERE x.id = f AND x.trabajo_id = t.id AND x.subida AND x.cotizacion_id IS NULL)) THEN
    RAISE EXCEPTION 'Alguna foto no se ha subido o ya va en otra cotización' USING ERRCODE = 'TT409';
  END IF;
  SELECT km_actual INTO km FROM tt.vehiculos WHERE id = t.vehiculo_id;
  FOREACH n IN ARRAY coalesce(p_novedades, '{}') LOOP
    CONTINUE WHEN btrim(coalesce(n, '')) = '';
    IF char_length(n) > 500 THEN RAISE EXCEPTION 'Cada novedad tiene hasta 500 letras' USING ERRCODE = 'TT400'; END IF;
    INSERT INTO tt.novedades (empresa_id, vehiculo_id, descripcion, km, reportado_en, reportado_por)
    VALUES (t.empresa_id, t.vehiculo_id, btrim(n), km, now(), tt.usuario_actual())
    RETURNING id INTO nid;
    nuevas := nuevas || nid;
  END LOOP;
  UPDATE tt.cotizaciones_externas SET estado = 'reemplazada' WHERE trabajo_id = t.id AND estado = 'enviada';
  INSERT INTO tt.cotizaciones_externas (id, empresa_id, trabajo_id, mano_obra_cop, repuestos_cop, detalle, dias_estimados, novedades, enviada_por)
  VALUES (p_id, t.empresa_id, t.id, p_mano_obra, p_repuestos, nullif(btrim(p_detalle), ''), p_dias, nuevas, tt.usuario_actual());
  UPDATE tt.fotos_externas SET cotizacion_id = p_id WHERE id = ANY (coalesce(p_fotos, '{}'));
  RETURN p_id;
END $$;

-- El mecánico avisa que terminó. La cuenta sigue hasta que el jefe cierre o venza, por si falta una foto.
CREATE FUNCTION tt.avisar_externo_termino() RETURNS void
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos := tt.trabajo_de_externo();
BEGIN
  UPDATE tt.trabajos_externos SET aviso_terminado = coalesce(aviso_terminado, now()), actualizado_en = now() WHERE id = t.id;
END $$;

-- Quien lo llamó aprueba o rechaza. Rechazar pide el motivo, que el mecánico ve.
CREATE FUNCTION tt.decidir_cotizacion(p_cotizacion uuid, p_aprobar boolean, p_motivo text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF NOT p_aprobar AND btrim(coalesce(p_motivo, '')) = '' THEN
    RAISE EXCEPTION 'Escriba por qué la rechaza: el mecánico lo ve' USING ERRCODE = 'TT400';
  END IF;
  UPDATE tt.cotizaciones_externas
  SET estado = CASE WHEN p_aprobar THEN 'aprobada' ELSE 'rechazada' END, decidida_por = tt.usuario_actual(), decidida_en = now(),
      motivo = nullif(btrim(p_motivo), '')
  WHERE id = p_cotizacion AND estado = 'enviada';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Esa cotización ya se decidió o el mecánico mandó otra' USING ERRCODE = 'TT409';
  END IF;
END $$;

-- 4. Borrar la cuenta también borra los trabajos externos.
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
  WITH fe AS (DELETE FROM tt.fotos_externas WHERE empresa_id = e),
       ce AS (DELETE FROM tt.cotizaciones_externas WHERE empresa_id = e),
       te AS (DELETE FROM tt.trabajos_externos WHERE empresa_id = e),
       v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       fc AS (DELETE FROM tt.facturas_compra WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       inv AS (DELETE FROM tt.inventarios WHERE empresa_id = e),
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

-- migrate:down
DROP FUNCTION tt.decidir_cotizacion(uuid, boolean, text);
DROP FUNCTION tt.avisar_externo_termino();
DROP FUNCTION tt.enviar_cotizacion(uuid, numeric, numeric, text, int, text[], uuid[]);
DROP FUNCTION tt.foto_externa(uuid);
DROP FUNCTION tt.alargar_trabajo_externo(uuid, int);
DROP FUNCTION tt.terminar_trabajo_externo(uuid, text);
DROP FUNCTION tt.activar_trabajo_externo(text);
DROP FUNCTION tt.nuevo_codigo_externo(uuid, text);
DROP FUNCTION tt.crear_trabajo_externo(uuid, text, text, text, int, text);
DROP FUNCTION tt.vehiculos_de_externo(uuid);
DROP FUNCTION tt.trabajo_de_externo();
DROP FUNCTION tt.exigir_llama_externos();
DROP TABLE tt.fotos_externas;
DROP TABLE tt.cotizaciones_externas;
DROP TABLE tt.trabajos_externos;
-- El valor del enum se queda (PostgreSQL no lo quita): que nadie entre con él.
UPDATE tt.usuarios SET activo = false WHERE rol = 'externo' AND activo;
UPDATE tt.usuarios SET borrado_en = coalesce(borrado_en, now()) WHERE rol = 'externo' AND correo IS NULL AND telefono IS NULL;
ALTER TABLE tt.usuarios DROP CONSTRAINT usuarios_contacto,
  ADD CONSTRAINT usuarios_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL OR borrado_en IS NOT NULL);

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'facturas_compra' AND p_operacion NOT IN ('insert', 'update', 'anular') THEN
      'operación no soportada para facturas_compra'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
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
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios', 'facturas_compra') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura', 'factura_compra_id'] ELSE '{}' END;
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
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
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
    -- CAM-29: las facturas de los últimos 12 meses y las de repuestos que siguen en uso, solo para quien ve costos.
    UNION ALL SELECT 'facturas_compra', seq, to_jsonb(x) FROM tt.facturas_compra x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date OR EXISTS (
                  SELECT 1 FROM tt.piezas p WHERE p.factura_compra_id = x.id AND p.estado IN ('en_bodega', 'instalada')))
    -- Los inventarios van todos: se comparan de un año a otro.
    UNION ALL SELECT 'inventarios', seq, to_jsonb(x) FROM tt.inventarios x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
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
       fc AS (DELETE FROM tt.facturas_compra WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       inv AS (DELETE FROM tt.inventarios WHERE empresa_id = e),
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

