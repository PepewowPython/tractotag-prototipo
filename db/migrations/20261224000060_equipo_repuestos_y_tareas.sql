-- migrate:up
-- Suspensión y combustible del vehículo. No todos llevan ballesta atrás ni todos son diésel, y de eso depende qué posiciones tienen.
ALTER TABLE tt.vehiculos
  ADD COLUMN suspension text NOT NULL DEFAULT 'ballesta' CHECK (suspension IN ('ballesta', 'neumatica')),
  ADD COLUMN combustible text NOT NULL DEFAULT 'diesel' CHECK (combustible IN ('diesel', 'gas'));

-- Una posición de la plantilla con "solo" existe únicamente en los vehículos que cumplen esa condición.
CREATE OR REPLACE FUNCTION tt.instanciar_posiciones(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
  v tt.vehiculos;
  unidad text;
  n int;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  IF v.id IS NULL OR v.configuracion IS NULL THEN
    RAISE EXCEPTION 'Vehículo % no existe o no tiene configuración', p_vehiculo;
  END IF;
  unidad := CASE v.tipo WHEN 'tractocamion' THEN 'T' ELSE 'R' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad
    AND coalesce(x->'solo', '{}') <@ jsonb_build_object('suspension', v.suspension, 'combustible', v.combustible);

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado)
  SELECT v.empresa_id, v.id, codigo, nombre, sistema, tipo, eje, lado FROM _pos WHERE padre IS NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado, padre_id)
  SELECT v.empresa_id, v.id, h.codigo, h.nombre, h.sistema, h.tipo, h.eje, h.lado, p.id
  FROM _pos h JOIN tt.posiciones p ON p.vehiculo_id = v.id AND p.codigo = h.padre
  WHERE h.padre IS NOT NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v.id;
  DROP TABLE _pos;
  RETURN n;
END $$;

-- Deja el vehículo con las posiciones que le tocan: crea las que falten y apaga las que sobren. Las que se apagan conservan su
-- historial; lo que tenían abierto se cierra. Se puede correr las veces que haga falta.
CREATE FUNCTION tt.ajustar_posiciones(p_vehiculo uuid) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos; validas text[]; plantilla text[]; apagadas uuid[];
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  PERFORM tt.instanciar_posiciones(v.id);
  SELECT array_agg(x->>'codigo'),
         array_agg(x->>'codigo') FILTER (WHERE coalesce(x->'solo', '{}')
           <@ jsonb_build_object('suspension', v.suspension, 'combustible', v.combustible))
  INTO plantilla, validas
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x WHERE c.codigo = v.configuracion;

  UPDATE tt.posiciones SET activo = true WHERE vehiculo_id = v.id AND NOT activo AND codigo = ANY (validas);
  WITH x AS (UPDATE tt.posiciones SET activo = false
             WHERE vehiculo_id = v.id AND activo AND codigo = ANY (plantilla) AND codigo <> ALL (validas) RETURNING id)
  SELECT array_agg(id) INTO apagadas FROM x;
  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'El vehículo cambió de suspensión o de combustible'
  WHERE posicion_id = ANY (apagadas) AND estado IN ('pendiente', 'asignada');
  UPDATE tt.instalaciones SET hasta = greatest(now(), desde), km_hasta = greatest(km_desde, v.km_actual),
                              motivo_retiro = 'Cambio de suspensión o de combustible'
  WHERE posicion_id = ANY (apagadas) AND hasta IS NULL;
  PERFORM tt.programar_iniciales(v.id);
END $$;

CREATE FUNCTION tt.al_cambiar_equipo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.ajustar_posiciones(NEW.id);
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_equipo
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.configuracion IS NOT NULL
                     AND (OLD.suspension, OLD.combustible) IS DISTINCT FROM (NEW.suspension, NEW.combustible))
  EXECUTE FUNCTION tt.al_cambiar_equipo();

-- RF-26: el jefe crea, corrige y cancela tareas. Cancelar no borra (RN-09): queda quién, cuándo y por qué.
ALTER TABLE tt.tareas_programadas ADD COLUMN motivo_cancelacion text;
CREATE FUNCTION tt.validar_tarea() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    -- Anular un trabajo reabre la tarea que cerró; eso lo hace otro trigger (revertir_tareas), nunca un usuario.
    IF pg_trigger_depth() = 1 AND OLD.estado NOT IN ('pendiente', 'asignada')
       AND (NEW.estado, NEW.vence_km, NEW.vence_fecha, NEW.vence_horas) IS DISTINCT FROM (OLD.estado, OLD.vence_km, OLD.vence_fecha, OLD.vence_horas) THEN
      RAISE EXCEPTION 'la tarea ya está cerrada' USING ERRCODE = 'TT422';
    END IF;
  END IF;
  IF NEW.estado = 'cancelada' AND coalesce(btrim(NEW.motivo_cancelacion), '') = '' THEN
    RAISE EXCEPTION 'cancelar una tarea exige el motivo' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado IN ('pendiente', 'asignada') THEN
    IF num_nonnulls(NEW.vence_km, NEW.vence_fecha, NEW.vence_horas) = 0 THEN
      RAISE EXCEPTION 'la tarea necesita un vencimiento' USING ERRCODE = 'TT422';
    END IF;
    IF NEW.posicion_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM tt.posiciones WHERE id = NEW.posicion_id AND vehiculo_id = NEW.vehiculo_id) THEN
      RAISE EXCEPTION 'la posición es de otro vehículo' USING ERRCODE = 'TT422';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tareas_validar
  BEFORE INSERT OR UPDATE ON tt.tareas_programadas
  FOR EACH ROW EXECUTE FUNCTION tt.validar_tarea();

-- Al anular un trabajo, las tareas que programó se cancelan con su motivo.
CREATE OR REPLACE FUNCTION tt.revertir_tareas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE respaldada boolean; plantilla uuid;
BEGIN
  SELECT t.plantilla_id INTO plantilla FROM tt.tareas_programadas t WHERE t.id = NEW.tarea_id FOR UPDATE;
  respaldada := EXISTS (SELECT 1 FROM tt.intervenciones i
                        WHERE i.tarea_id = NEW.tarea_id AND i.id <> NEW.id AND i.anulado_por IS NULL
                          AND NOT (i.tipo = 'tarea' AND i.resultado IS NOT DISTINCT FROM 'rechazado'));

  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'Se anuló el trabajo que la programó'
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

-- Los filtros dejan de compartir la posición del motor: cada uno tiene la suya y se cambia sin retirar los otros.
UPDATE tt.tipos_pieza SET tipo_posicion = CASE codigo WHEN 'FIL-ACE' THEN 'FIA' WHEN 'FIL-COM' THEN 'FIC' ELSE 'FIR' END
WHERE codigo IN ('FIL-ACE', 'FIL-COM', 'FIL-AIR') AND tipo_posicion = 'MOT';

-- Intervalos: referencia de fabricante donde la hay (docs/repuestos-y-modelos.md); todos por validar con un taller.
CREATE OR REPLACE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'FIA'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'FIC'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'FIR'),
             ('PLU', 'Plumilla', 'cabina', 'PLU'),
             ('BOL', 'Bolsa de aire', 'suspension', 'BOL'),
             ('VAL', 'Válvula niveladora', 'suspension', 'VAL'),
             ('AMO', 'Amortiguador hidráulico', 'suspension', 'AMO'),
             ('PAS', 'Pasadores y gemelos (juego)', 'suspension', 'PAS'),
             ('BAN', 'Bandas o pastillas (juego)', 'frenos', 'BAN'),
             ('CAM', 'Campana o disco', 'frenos', 'CAM'),
             ('EMB', 'Embrague (clutch)', 'transmision', 'EMB'),
             ('CAR', 'Cruceta de cardán', 'transmision', 'CAR'),
             ('COR', 'Correa y tensor', 'motor', 'COR'),
             ('BOM', 'Bomba de agua', 'motor', 'BOM'),
             ('RAD', 'Radiador', 'motor', 'RAD'),
             ('TUR', 'Turbo', 'motor', 'TUR'),
             ('INY', 'Inyector', 'motor', 'INY'),
             ('CHI', 'Bujías (juego, motor a gas)', 'motor', 'CHI'),
             ('POS', 'Filtro de partículas', 'motor', 'POS'),
             ('SOP', 'Soporte de motor', 'motor', 'SOP'),
             ('ALT', 'Alternador', 'electrico', 'ALT'),
             ('ARR', 'Motor de arranque', 'electrico', 'ARR'),
             ('BAT', 'Batería', 'electrico', 'BAT'),
             ('QUI', 'Quinta rueda', 'acople', 'QUI')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   intervalo_horas, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.horas, x.datos::jsonb
  FROM (VALUES
       ('T-REV-NIV', 'Revisión de niveles y fugas (aceite, refrigerante)', 'motor', 'MOT', NULL, 7, NULL, '[]'),
       ('T-ACE-CAJ', 'Cambio de aceite de caja', 'transmision', 'CAJ', 95000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-ACE-DIF', 'Cambio de aceite de diferencial', 'transmision', 'DIF', 160000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-CAM-REF', 'Cambio de refrigerante', 'motor', 'RAD', 400000, 1460, NULL, '[{"clave":"litros","tipo":"numero","min":1}]'),
       ('T-FIL-COM', 'Cambio de filtro de combustible', 'motor', 'FIC', 40000, NULL, NULL, '[]'),
       ('T-FIL-AIR', 'Revisión de filtro de aire', 'motor', 'FIR', 40000, 180, NULL, '[]'),
       ('T-REV-COR', 'Revisión de correa y tensor', 'motor', 'COR', 40000, 180, NULL, '[]'),
       ('T-REV-REF', 'Revisión de refrigerante, mangueras y termostato', 'motor', 'RAD', NULL, 180, NULL, '[]'),
       ('T-REV-TUR', 'Revisión de turbo (juego del eje, fugas)', 'motor', 'TUR', 80000, 365, NULL, '[]'),
       ('T-CAL-VAL', 'Calibración de válvulas', 'motor', 'MOT', 800000, NULL, NULL, '[]'),
       ('T-CAM-CHI', 'Cambio de bujías (motor a gas)', 'motor', 'CHI', NULL, NULL, 1500, '[]'),
       ('T-REV-EMB', 'Revisión de embrague (juego libre, engrase)', 'transmision', 'EMB', 30000, 180, NULL, '[{"clave":"juego_libre_mm","tipo":"numero","min":0}]'),
       ('T-REV-CAR', 'Engrase y revisión de crucetas', 'transmision', 'CAR', 20000, 90, NULL, '[]'),
       ('T-INS-BOL', 'Inspección de bolsas de aire (fugas, roces, altura)', 'suspension', 'BOL', 30000, 90, NULL, '[]'),
       ('T-INS-AMO', 'Inspección de amortiguadores (fugas, bujes)', 'suspension', 'AMO', 40000, 180, NULL, '[]'),
       ('T-INS-BAN', 'Medición de bandas o pastillas', 'frenos', 'BAN', 20000, 60, NULL, '[{"clave":"espesor_mm","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, horas, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;
SELECT tt.catalogo_inicial(id) FROM tt.empresas;

-- Desgaste de repuestos (ADR 020). La empresa decide si sus datos entran en los promedios que Tractotag puede compartir.
ALTER TABLE tt.empresas
  ADD COLUMN comparte_desgaste boolean NOT NULL DEFAULT false,
  ADD COLUMN comparte_desgaste_en timestamptz,
  ADD COLUMN comparte_desgaste_por uuid REFERENCES tt.usuarios(id);

-- Cuánto duró cada repuesto que ya se retiró. Cada empresa ve lo suyo.
CREATE VIEW tt.desgaste_piezas WITH (security_invoker = true) AS
SELECT i.empresa_id, i.id AS instalacion_id, tp.codigo AS tipo, tp.nombre AS tipo_nombre,
       nullif(upper(btrim(p.marca)), '') AS marca, nullif(upper(btrim(p.referencia)), '') AS referencia,
       pos.tipo AS posicion, pos.eje, v.marca AS vehiculo_marca, v.modelo AS vehiculo_modelo, v.suspension, v.combustible,
       i.km_hasta - i.km_desde AS km, i.hasta::date - i.desde::date AS dias, i.motivo_retiro, p.costo_cop,
       (x.mediciones->>'remanente_mm')::numeric AS remanente_mm
FROM tt.instalaciones i
JOIN tt.piezas p ON p.id = i.pieza_id
JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
JOIN tt.posiciones pos ON pos.id = i.posicion_id
JOIN tt.vehiculos v ON v.id = pos.vehiculo_id
LEFT JOIN LATERAL (SELECT n.mediciones FROM tt.intervenciones n
                   WHERE n.pieza_sale_id = p.id AND n.posicion_id = i.posicion_id AND n.anulado_por IS NULL
                     AND jsonb_typeof(n.mediciones->'remanente_mm') = 'number'
                   ORDER BY n.realizado_en DESC LIMIT 1) x ON true
WHERE i.hasta IS NOT NULL AND NOT i.por_revisar AND i.km_hasta > i.km_desde;

-- Lo único que se podría compartir: promedios de empresas que aceptaron, sin planes individuales y nunca de menos de 5 empresas
-- ni de 30 repuestos. No sale placa, persona, empresa, costo ni proveedor. La API no puede llamarla: la corre quien administra la
-- base. Retirar el permiso saca los datos de la siguiente consulta.
CREATE FUNCTION tt.desgaste_agregado(p_min_empresas int DEFAULT 5, p_min_piezas int DEFAULT 30)
RETURNS TABLE (tipo text, marca text, referencia text, suspension text, empresas bigint, piezas bigint, km_mediana int, km_p25 int, km_p75 int)
LANGUAGE sql STABLE AS $$
  SELECT d.tipo, d.marca, d.referencia, d.suspension, count(DISTINCT d.empresa_id), count(*),
         percentile_cont(0.5) WITHIN GROUP (ORDER BY d.km)::int,
         percentile_cont(0.25) WITHIN GROUP (ORDER BY d.km)::int,
         percentile_cont(0.75) WITHIN GROUP (ORDER BY d.km)::int
  FROM tt.desgaste_piezas d JOIN tt.empresas e ON e.id = d.empresa_id
  WHERE e.comparte_desgaste AND e.plan = 'empresa' AND d.marca IS NOT NULL AND d.motivo_retiro = 'Desgaste'
  GROUP BY d.tipo, d.marca, d.referencia, d.suspension
  HAVING count(DISTINCT d.empresa_id) >= greatest(p_min_empresas, 5) AND count(*) >= greatest(p_min_piezas, 30)
$$;

REVOKE ALL ON FUNCTION tt.desgaste_agregado(int, int) FROM PUBLIC;

-- migrate:down
DROP FUNCTION tt.desgaste_agregado(int, int);
DROP VIEW tt.desgaste_piezas;
ALTER TABLE tt.empresas DROP COLUMN comparte_desgaste_por, DROP COLUMN comparte_desgaste_en, DROP COLUMN comparte_desgaste;
CREATE OR REPLACE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'MOT'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'MOT'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'MOT'),
             ('PLU', 'Plumilla', 'cabina', 'PLU')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;
UPDATE tt.tipos_pieza SET tipo_posicion = 'MOT' WHERE codigo IN ('FIL-ACE', 'FIL-COM', 'FIL-AIR') AND tipo_posicion IN ('FIA', 'FIC', 'FIR');
CREATE OR REPLACE FUNCTION tt.revertir_tareas() RETURNS trigger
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
DROP TRIGGER tareas_validar ON tt.tareas_programadas;
DROP FUNCTION tt.validar_tarea();
ALTER TABLE tt.tareas_programadas DROP COLUMN motivo_cancelacion;
DROP TRIGGER vehiculos_equipo ON tt.vehiculos;
DROP FUNCTION tt.al_cambiar_equipo();
DROP FUNCTION tt.ajustar_posiciones(uuid);
CREATE OR REPLACE FUNCTION tt.instanciar_posiciones(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
  v tt.vehiculos;
  unidad text;
  n int;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  IF v.id IS NULL OR v.configuracion IS NULL THEN
    RAISE EXCEPTION 'Vehículo % no existe o no tiene configuración', p_vehiculo;
  END IF;
  unidad := CASE v.tipo WHEN 'tractocamion' THEN 'T' ELSE 'R' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado)
  SELECT v.empresa_id, v.id, codigo, nombre, sistema, tipo, eje, lado FROM _pos WHERE padre IS NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado, padre_id)
  SELECT v.empresa_id, v.id, h.codigo, h.nombre, h.sistema, h.tipo, h.eje, h.lado, p.id
  FROM _pos h JOIN tt.posiciones p ON p.vehiculo_id = v.id AND p.codigo = h.padre
  WHERE h.padre IS NOT NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v.id;
  DROP TABLE _pos;
  RETURN n;
END $$;
ALTER TABLE tt.vehiculos DROP COLUMN combustible, DROP COLUMN suspension;
