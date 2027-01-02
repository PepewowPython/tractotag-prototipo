-- migrate:up
-- Inventario de la bodega (RF-63, RN-24). Las líneas van en jsonb: el conteo llega completo o no llega, y guarda una foto que no
-- cambia si después cambia el precio o el nombre de la clase. Cada línea:
--   {tipo_pieza_id, clase, marca, referencia, codigo, esperada, contada, valor, sin_precio, motivo, faltan: [id de pieza]}
CREATE TABLE tt.inventarios (
  id                uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id        uuid NOT NULL REFERENCES tt.empresas(id),
  contado_en        timestamptz NOT NULL,
  lineas            jsonb NOT NULL CHECK (jsonb_typeof(lineas) = 'array'),
  nota              text CHECK (char_length(nota) <= 300),
  creado_por        uuid REFERENCES tt.usuarios(id),
  anulado_por       uuid REFERENCES tt.usuarios(id),
  motivo_anulacion  text,
  creado_en         timestamptz NOT NULL DEFAULT now(),
  actualizado_en    timestamptz NOT NULL DEFAULT now(),
  seq               bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL)
);
ALTER TABLE tt.inventarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.inventarios FORCE ROW LEVEL SECURITY;
CREATE POLICY inventarios_empresa ON tt.inventarios USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync();
CREATE TRIGGER inventarios_tocar BEFORE UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila();
CREATE TRIGGER inventarios_bitacora AFTER INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER inventarios_sin_borrado BEFORE DELETE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();
CREATE INDEX inventarios_sync ON tt.inventarios (empresa_id, seq);

-- Las piezas que un inventario dio por perdidas.
CREATE FUNCTION tt.faltantes_de(p_lineas jsonb) RETURNS uuid[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT coalesce(array_agg(f::uuid), '{}') FROM jsonb_array_elements(p_lineas) l, jsonb_array_elements_text(coalesce(l->'faltan', '[]')) f
$$;

CREATE FUNCTION tt.validar_inventario() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE l jsonb; esperada int; contada int; faltan int; ids uuid[];
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF (NEW.contado_en, NEW.lineas, NEW.nota, NEW.creado_por) IS DISTINCT FROM (OLD.contado_en, OLD.lineas, OLD.nota, OLD.creado_por)
       OR OLD.anulado_por IS NOT NULL AND NEW.anulado_por IS DISTINCT FROM OLD.anulado_por THEN
      RAISE EXCEPTION 'RN-24: un inventario terminado no se edita, se anula' USING ERRCODE = 'TT422';
    END IF;
    RETURN NEW;
  END IF;
  IF jsonb_typeof(NEW.lineas) IS DISTINCT FROM 'array' OR jsonb_array_length(NEW.lineas) NOT BETWEEN 1 AND 5000 THEN
    RAISE EXCEPTION 'el inventario debe tener entre 1 y 5000 líneas' USING ERRCODE = 'TT422';
  END IF;
  NEW.contado_en := least(NEW.contado_en, now()); -- el reloj del celular puede ir adelantado
  FOR l IN SELECT x FROM jsonb_array_elements(NEW.lineas) x LOOP
    IF jsonb_typeof(l->'esperada') IS DISTINCT FROM 'number' OR jsonb_typeof(l->'contada') IS DISTINCT FROM 'number'
       OR jsonb_typeof(coalesce(l->'faltan', '[]')) <> 'array' OR coalesce(btrim(l->>'clase'), '') = '' THEN
      RAISE EXCEPTION 'cada línea lleva clase, esperada y contada' USING ERRCODE = 'TT422';
    END IF;
    esperada := (l->>'esperada')::int;
    contada := (l->>'contada')::int;
    faltan := jsonb_array_length(coalesce(l->'faltan', '[]'));
    IF esperada < 0 OR contada < 0 OR faltan <> greatest(esperada - contada, 0) THEN
      RAISE EXCEPTION 'RN-24: las cuentas de % no cuadran', l->>'clase' USING ERRCODE = 'TT422';
    END IF;
    IF faltan > 0 AND coalesce(btrim(l->>'motivo'), '') = '' THEN
      RAISE EXCEPTION 'RN-24: falta el motivo de lo que no apareció en %', l->>'clase' USING ERRCODE = 'TT422';
    END IF;
  END LOOP;
  ids := tt.faltantes_de(NEW.lineas);
  IF cardinality(ids) <> (SELECT count(DISTINCT i) FROM unnest(ids) i) THEN
    RAISE EXCEPTION 'RN-24: una pieza está dos veces' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER inventarios_validar BEFORE INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.validar_inventario();

-- Lo que falta sale de bodega. Si mientras tanto lo instalaron, gana la instalación. Al anular vuelve, salvo que otro inventario
-- vigente también lo haya echado de menos.
CREATE FUNCTION tt.aplicar_inventario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE tt.piezas p SET estado = 'desechada'
    WHERE p.empresa_id = NEW.empresa_id AND p.id = ANY (tt.faltantes_de(NEW.lineas)) AND p.estado = 'en_bodega'
      AND NOT EXISTS (SELECT 1 FROM tt.instalaciones i WHERE i.pieza_id = p.id AND i.hasta IS NULL);
  ELSIF OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL THEN
    UPDATE tt.piezas p SET estado = 'en_bodega'
    WHERE p.empresa_id = NEW.empresa_id AND p.id = ANY (tt.faltantes_de(NEW.lineas)) AND p.estado = 'desechada'
      AND NOT EXISTS (SELECT 1 FROM tt.inventarios o WHERE o.empresa_id = NEW.empresa_id AND o.id <> NEW.id AND o.anulado_por IS NULL
                        AND p.id = ANY (tt.faltantes_de(o.lineas)));
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER inventarios_aplicar AFTER INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.aplicar_inventario();

ALTER TABLE tt.reportes ADD COLUMN inventario_id uuid REFERENCES tt.inventarios(id);
ALTER TABLE tt.reportes DROP CONSTRAINT reportes_tipo_check;
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_tipo_check CHECK (tipo IN ('vehiculo', 'costos', 'compras', 'inventario'));
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_inventario_segun_tipo CHECK ((tipo = 'inventario') = (inventario_id IS NOT NULL));

-- El superusuario de cada empresa (RF-64, RN-25): siempre un administrador activo, y uno solo. Lo decide la base, nadie lo escribe.
ALTER TABLE tt.empresas ADD COLUMN admin_agrega_vehiculos boolean NOT NULL DEFAULT true;
ALTER TABLE tt.usuarios ADD COLUMN superusuario boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX usuarios_un_superusuario ON tt.usuarios (empresa_id) WHERE superusuario;

CREATE FUNCTION tt.elegir_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.superusuario := NEW.rol = 'administrador' AND NEW.activo
    AND NOT EXISTS (SELECT 1 FROM tt.usuarios o WHERE o.empresa_id = NEW.empresa_id AND o.id <> NEW.id AND o.superusuario);
  RETURN NEW;
END $$;
UPDATE tt.usuarios u SET superusuario = true
WHERE u.id IN (SELECT DISTINCT ON (empresa_id) id FROM tt.usuarios WHERE rol = 'administrador' AND activo ORDER BY empresa_id, creado_en, id);
CREATE TRIGGER usuarios_superusuario BEFORE INSERT OR UPDATE ON tt.usuarios FOR EACH ROW EXECUTE FUNCTION tt.elegir_superusuario();

-- El superusuario que se va deja el puesto al administrador activo más antiguo.
CREATE FUNCTION tt.heredar_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET superusuario = true
  WHERE id = (SELECT id FROM tt.usuarios WHERE empresa_id = NEW.empresa_id AND rol = 'administrador' AND activo
              ORDER BY hash_clave IS NULL, creado_en, id LIMIT 1); -- primero quien ya puede entrar
  RETURN NULL;
END $$;
CREATE TRIGGER usuarios_heredar_superusuario AFTER UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.superusuario AND NOT NEW.superusuario) EXECUTE FUNCTION tt.heredar_superusuario();

CREATE FUNCTION tt.proteger_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() <> OLD.id AND (NEW.nombre, NEW.correo, NEW.telefono, NEW.rol, NEW.activo, NEW.hash_clave)
       IS DISTINCT FROM (OLD.nombre, OLD.correo, OLD.telefono, OLD.rol, OLD.activo, OLD.hash_clave) THEN
    RAISE EXCEPTION 'Solo el superusuario puede cambiar su propia cuenta' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_proteger_superusuario BEFORE UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.superusuario) EXECUTE FUNCTION tt.proteger_superusuario();

CREATE FUNCTION tt.es_superusuario() RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = tt.usuario_actual() AND empresa_id = tt.empresa_actual() AND superusuario)
$$;

CREATE FUNCTION tt.permitir_vehiculo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.rol_actual() = 'administrador' AND NOT tt.es_superusuario()
     AND NOT (SELECT admin_agrega_vehiculos FROM tt.empresas WHERE id = NEW.empresa_id) THEN
    RAISE EXCEPTION 'El superusuario de su empresa no permite que los administradores agreguen vehículos' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_permitir BEFORE INSERT ON tt.vehiculos FOR EACH ROW EXECUTE FUNCTION tt.permitir_vehiculo();
CREATE TRIGGER vehiculos_permitir_reactivar BEFORE UPDATE ON tt.vehiculos FOR EACH ROW
  WHEN (NEW.activo AND NOT OLD.activo) EXECUTE FUNCTION tt.permitir_vehiculo();

CREATE FUNCTION tt.permitir_ajuste() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() IS NOT NULL AND NOT tt.es_superusuario() THEN
    RAISE EXCEPTION 'Solo el superusuario de la empresa puede cambiar este permiso' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER empresas_permitir_ajuste BEFORE UPDATE ON tt.empresas FOR EACH ROW
  WHEN (NEW.admin_agrega_vehiculos IS DISTINCT FROM OLD.admin_agrega_vehiculos) EXECUTE FUNCTION tt.permitir_ajuste();

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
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
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios') THEN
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
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura'] ELSE '{}' END;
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

GRANT SELECT, INSERT, UPDATE ON tt.inventarios TO tt_app;

-- migrate:down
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
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto') THEN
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
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura'] ELSE '{}' END;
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

DROP TRIGGER empresas_permitir_ajuste ON tt.empresas;
DROP TRIGGER vehiculos_permitir_reactivar ON tt.vehiculos;
DROP TRIGGER vehiculos_permitir ON tt.vehiculos;
DROP TRIGGER usuarios_proteger_superusuario ON tt.usuarios;
DROP TRIGGER usuarios_heredar_superusuario ON tt.usuarios;
DROP TRIGGER usuarios_superusuario ON tt.usuarios;
DROP FUNCTION tt.permitir_ajuste(), tt.permitir_vehiculo(), tt.es_superusuario(), tt.proteger_superusuario(), tt.heredar_superusuario(),
  tt.elegir_superusuario();
ALTER TABLE tt.usuarios DROP COLUMN superusuario;
ALTER TABLE tt.empresas DROP COLUMN admin_agrega_vehiculos;
DELETE FROM tt.reportes WHERE tipo = 'inventario';
ALTER TABLE tt.reportes DROP CONSTRAINT reportes_inventario_segun_tipo, DROP CONSTRAINT reportes_tipo_check, DROP COLUMN inventario_id;
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_tipo_check CHECK (tipo IN ('vehiculo', 'costos', 'compras'));
DROP TABLE tt.inventarios;
DROP FUNCTION tt.aplicar_inventario(), tt.validar_inventario(), tt.faltantes_de(jsonb);
