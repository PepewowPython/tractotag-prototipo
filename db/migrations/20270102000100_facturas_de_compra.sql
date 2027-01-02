-- migrate:up
-- Facturas de compra (CAM-29): una factura agrupa los repuestos y gastos que llegaron juntos, con su IVA aparte, cómo se
-- pagó y qué tipo de soporte es. Los datos son para el contador: Tractotag no envía nada a la DIAN.
CREATE TABLE tt.facturas_compra (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  proveedor_id     uuid REFERENCES tt.proveedores(id), -- NULL solo en las que salieron de datos viejos sin proveedor
  numero           text NOT NULL CHECK (char_length(btrim(numero)) BETWEEN 1 AND 60),
  fecha            date NOT NULL,
  -- NULL: no se sabe todavía. 'ninguno': se compró sin soporte.
  tipo_soporte     text CHECK (tipo_soporte IN ('factura_electronica', 'pos_electronico', 'documento_soporte', 'cuenta_de_cobro', 'ninguno')),
  codigo_unico     text CHECK (codigo_unico ~ '^[0-9A-Za-z]{1,120}$'), -- CUFE o CUDS
  subtotal_cop     numeric(14, 2) CHECK (subtotal_cop >= 0),
  iva_cop          numeric(14, 2) CHECK (iva_cop >= 0),
  total_cop        numeric(14, 2) CHECK (total_cop >= 0),
  forma_pago       text CHECK (forma_pago IN ('efectivo', 'transferencia', 'tarjeta', 'cheque', 'credito')),
  retencion_cop    numeric(14, 2) CHECK (retencion_cop >= 0), -- la anota quien paga; la app no la calcula
  anulado_por      uuid REFERENCES tt.usuarios(id),
  motivo_anulacion text,
  creado_por       uuid REFERENCES tt.usuarios(id),
  creado_en        timestamptz NOT NULL DEFAULT now(),
  actualizado_en   timestamptz NOT NULL DEFAULT now(),
  seq              bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL),
  CHECK (subtotal_cop IS NULL OR iva_cop IS NULL OR total_cop IS NULL OR subtotal_cop + iva_cop = total_cop)
);
CREATE INDEX facturas_compra_proveedor ON tt.facturas_compra (empresa_id, proveedor_id, fecha DESC);
ALTER TABLE tt.facturas_compra ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.facturas_compra FORCE ROW LEVEL SECURITY;
CREATE POLICY facturas_compra_empresa ON tt.facturas_compra USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync();
CREATE TRIGGER facturas_compra_tocar BEFORE UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila();
CREATE TRIGGER facturas_compra_bitacora AFTER INSERT OR UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER facturas_compra_ediciones AFTER UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones();
CREATE TRIGGER facturas_compra_sin_borrado BEFORE DELETE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();
CREATE INDEX facturas_compra_sync ON tt.facturas_compra (empresa_id, seq);

-- Repuestos y gastos apuntan a su factura. El texto viejo se queda para los celulares que no se han actualizado.
ALTER TABLE tt.piezas ADD COLUMN factura_compra_id uuid REFERENCES tt.facturas_compra(id);
ALTER TABLE tt.gastos ADD COLUMN factura_compra_id uuid REFERENCES tt.facturas_compra(id);
ALTER TABLE tt.gastos ADD COLUMN proveedor_id uuid REFERENCES tt.proveedores(id);
CREATE INDEX piezas_factura_compra ON tt.piezas (factura_compra_id) WHERE factura_compra_id IS NOT NULL;
CREATE INDEX gastos_factura_compra ON tt.gastos (factura_compra_id) WHERE factura_compra_id IS NOT NULL;

-- Lo que pide el formato 1001 de la exógena de cada tercero (ver docs/lo-que-pide-la-dian.md, sección 3).
ALTER TABLE tt.proveedores ADD COLUMN tipo_documento text CHECK (tipo_documento IN ('nit', 'cedula', 'cedula_extranjeria', 'pasaporte', 'otro'));
ALTER TABLE tt.proveedores ADD COLUMN dv smallint CHECK (dv BETWEEN 0 AND 9);
ALTER TABLE tt.proveedores ADD COLUMN direccion text CHECK (char_length(direccion) <= 200);
ALTER TABLE tt.proveedores ADD COLUMN municipio text CHECK (char_length(municipio) <= 80);
ALTER TABLE tt.proveedores ADD COLUMN pais text CHECK (char_length(pais) <= 60);

-- La UVT de cada año, para avisar de un pago en efectivo que no se acepta como costo (artículo 771-5, desde 100 UVT).
-- La escribe el dueño del proyecto cada año. La app tiene la misma tabla en lib/core/domain/uvt.dart.
CREATE TABLE tt.uvt (
  ano    int PRIMARY KEY CHECK (ano BETWEEN 2020 AND 2100),
  valor  int NOT NULL CHECK (valor > 0),
  fuente text NOT NULL
);
INSERT INTO tt.uvt (ano, valor, fuente) VALUES
  (2026, 52374, 'Según prensa; confirmar con la resolución de la DIAN'),
  (2027, 55673, 'Resolución DIAN 000045 de 2026, según prensa');

-- Lo que ya existía: un proveedor escrito a mano en un gasto pasa a ser proveedor, y cada pareja distinta de proveedor y
-- número de factura pasa a ser una factura. Sin valores: el total de los repuestos no es el de la factura.
INSERT INTO tt.proveedores (empresa_id, nombre)
SELECT DISTINCT g.empresa_id, btrim(g.proveedor) FROM tt.gastos g
WHERE coalesce(btrim(g.proveedor), '') <> ''
ON CONFLICT (empresa_id, nombre) DO NOTHING;
UPDATE tt.gastos g SET proveedor_id = p.id FROM tt.proveedores p
WHERE p.empresa_id = g.empresa_id AND p.nombre = btrim(g.proveedor) AND g.proveedor_id IS NULL;

CREATE TEMP TABLE facturas_viejas ON COMMIT DROP AS
SELECT empresa_id, proveedor_id, btrim(factura) AS numero, min(fecha) AS fecha, tt.uuid_v7() AS id
FROM (SELECT empresa_id, proveedor_id, factura, coalesce(fecha_compra, creado_en::date) AS fecha FROM tt.piezas
      UNION ALL SELECT empresa_id, proveedor_id, factura, fecha FROM tt.gastos) x
WHERE coalesce(btrim(factura), '') <> ''
GROUP BY empresa_id, proveedor_id, btrim(factura);
INSERT INTO tt.facturas_compra (id, empresa_id, proveedor_id, numero, fecha)
SELECT id, empresa_id, proveedor_id, left(numero, 60), fecha FROM facturas_viejas;
UPDATE tt.piezas p SET factura_compra_id = f.id FROM facturas_viejas f
WHERE f.empresa_id = p.empresa_id AND f.proveedor_id IS NOT DISTINCT FROM p.proveedor_id AND f.numero = btrim(p.factura);
UPDATE tt.gastos g SET factura_compra_id = f.id FROM facturas_viejas f
WHERE f.empresa_id = g.empresa_id AND f.proveedor_id IS NOT DISTINCT FROM g.proveedor_id AND f.numero = btrim(g.factura);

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

GRANT SELECT, INSERT, UPDATE ON tt.facturas_compra TO tt_app;

-- migrate:down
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

DROP TABLE tt.uvt;
ALTER TABLE tt.proveedores DROP COLUMN pais, DROP COLUMN municipio, DROP COLUMN direccion, DROP COLUMN dv, DROP COLUMN tipo_documento;
ALTER TABLE tt.gastos DROP COLUMN proveedor_id, DROP COLUMN factura_compra_id;
ALTER TABLE tt.piezas DROP COLUMN factura_compra_id;
DROP TABLE tt.facturas_compra;
