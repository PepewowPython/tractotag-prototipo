-- migrate:up
-- RF-37: camiones y buses. Los frenos hidráulicos y la gasolina son comunes en los livianos.
ALTER TABLE tt.vehiculos
  ADD COLUMN frenos text NOT NULL DEFAULT 'aire' CHECK (frenos IN ('aire', 'hidraulico')),
  ADD COLUMN motor text, -- marca y modelo del motor: de él dependen filtros, aceite y válvulas (RF-38)
  DROP CONSTRAINT vehiculos_combustible_check,
  ADD CONSTRAINT vehiculos_combustible_check CHECK (combustible IN ('diesel', 'gas', 'gasolina'));

-- A qué tipos de vehículo se les programa una tarea. NULL: a todos los que tengan esa posición.
ALTER TABLE tt.plantillas_tarea ADD COLUMN aplica_a text[]
  CHECK (aplica_a <@ ARRAY['tractocamion', 'camion', 'bus', 'remolque'] AND aplica_a <> '{}');

-- Si una posición con "solo" le corresponde al vehículo. Cada condición es un valor o una lista de valores.
CREATE FUNCTION tt.le_toca(p_solo jsonb, v tt.vehiculos) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
  SELECT NOT EXISTS (SELECT 1 FROM jsonb_each(coalesce(p_solo, '{}')) s WHERE NOT s.value @> (to_jsonb(v)->s.key))
$$;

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
  IF NOT EXISTS (SELECT 1 FROM tt.configuraciones c WHERE c.codigo = v.configuracion AND coalesce(c.plantilla->'tipos', '["tractocamion", "remolque"]') ? v.tipo::text) THEN
    RAISE EXCEPTION 'la configuración % no es para este tipo de vehículo', v.configuracion USING ERRCODE = 'TT422';
  END IF;
  unidad := CASE v.tipo WHEN 'remolque' THEN 'R' ELSE 'T' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad
    AND tt.le_toca(x->'solo', v);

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

CREATE OR REPLACE FUNCTION tt.ajustar_posiciones(p_vehiculo uuid) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos; validas text[]; apagadas uuid[];
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  PERFORM tt.instanciar_posiciones(v.id);
  SELECT array_agg(x->>'codigo') INTO validas
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = CASE v.tipo WHEN 'remolque' THEN 'R' ELSE 'T' END AND tt.le_toca(x->'solo', v);

  UPDATE tt.posiciones SET activo = true WHERE vehiculo_id = v.id AND NOT activo AND codigo = ANY (validas);
  WITH x AS (UPDATE tt.posiciones SET activo = false
             WHERE vehiculo_id = v.id AND activo AND codigo <> ALL (validas) RETURNING id)
  SELECT array_agg(id) INTO apagadas FROM x;
  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'El vehículo cambió de equipo'
  WHERE posicion_id = ANY (apagadas) AND estado IN ('pendiente', 'asignada');
  UPDATE tt.instalaciones SET hasta = greatest(now(), desde), km_hasta = greatest(km_desde, v.km_actual),
                              motivo_retiro = 'Cambio de equipo del vehículo'
  WHERE posicion_id = ANY (apagadas) AND hasta IS NULL;
  PERFORM tt.programar_iniciales(v.id);
END $$;

DROP TRIGGER vehiculos_equipo ON tt.vehiculos;
CREATE TRIGGER vehiculos_equipo
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.configuracion IS NOT NULL
                     AND (OLD.suspension, OLD.combustible, OLD.frenos, OLD.configuracion)
                         IS DISTINCT FROM (NEW.suspension, NEW.combustible, NEW.frenos, NEW.configuracion))
  EXECUTE FUNCTION tt.al_cambiar_equipo();

CREATE OR REPLACE FUNCTION tt.programar_iniciales(p_vehiculo uuid, p_solo_horas boolean DEFAULT false) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE n int;
BEGIN
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas)
  SELECT v.empresa_id, v.id, pos.id, p.id, v.km_actual + p.intervalo_km, current_date + p.intervalo_dias,
         v.horas_actual + p.intervalo_horas
  FROM tt.vehiculos v
  JOIN tt.plantillas_tarea p ON p.empresa_id = v.empresa_id AND p.activo AND p.disparador IS NULL
                            AND (p.aplica_a IS NULL OR v.tipo::text = ANY (p.aplica_a))
                            AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL
                                 OR v.horas_actual + p.intervalo_horas IS NOT NULL)
                            AND (NOT p_solo_horas OR p.intervalo_horas IS NOT NULL)
  LEFT JOIN tt.posiciones pos ON pos.vehiculo_id = v.id AND pos.tipo = p.tipo_posicion AND pos.activo
  WHERE v.id = p_vehiculo AND (p.tipo_posicion IS NULL OR pos.id IS NOT NULL)
    AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t
                    WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      AND t.estado IN ('pendiente', 'asignada'))
    -- RF-26: si lo último que pasó con esa tarea es que alguien la canceló, no vuelve sola. Las que canceló el sistema, sí.
    AND NOT coalesce((SELECT t.estado = 'cancelada' AND t.motivo_cancelacion NOT LIKE 'El vehículo cambió de %'
                             AND t.motivo_cancelacion <> 'Se anuló el trabajo que la programó'
                      FROM tt.tareas_programadas t
                      WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      ORDER BY t.seq DESC LIMIT 1), false);
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

CREATE OR REPLACE FUNCTION tt.crear_tareas_derivadas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE tipo text;
BEGIN
  SELECT tp.tipo_posicion INTO tipo
  FROM tt.piezas p JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
  WHERE p.id = NEW.pieza_entra_id;

  IF tipo IS NOT NULL THEN
    INSERT INTO tt.tareas_programadas
      (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, origen_id)
    SELECT NEW.empresa_id, NEW.vehiculo_id, NEW.posicion_id, pl.id,
           CASE WHEN pl.km_tras_disparo IS NOT NULL THEN NEW.km + pl.km_tras_disparo END,
           CASE WHEN pl.intervalo_dias IS NOT NULL THEN (NEW.realizado_en::date + pl.intervalo_dias) END,
           NEW.id
    FROM tt.plantillas_tarea pl
    WHERE pl.empresa_id = NEW.empresa_id
      AND pl.activo
      AND (pl.aplica_a IS NULL OR (SELECT v.tipo::text FROM tt.vehiculos v WHERE v.id = NEW.vehiculo_id) = ANY (pl.aplica_a))
      AND pl.disparador = 'cambio:' || tipo
      AND (pl.km_tras_disparo IS NOT NULL OR pl.intervalo_dias IS NOT NULL);
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.aplicar_lectura_km() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.horas IS NOT NULL AND v.tipo = 'remolque' THEN
    RAISE EXCEPTION 'un remolque no tiene horas de motor' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.anulado_por IS NULL THEN
    -- Si uno de los dos números baja, la lectura completa queda por revisar: no se sabe cuál está mal.
    IF NEW.km < v.km_actual OR NEW.horas < v.horas_actual THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km, horas_actual = coalesce(NEW.horas, horas_actual) WHERE id = NEW.vehiculo_id;
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF FOUND AND EXISTS (SELECT 1 FROM tt.vehiculos
                       WHERE empresa_id = NEW.empresa_id AND tipo <> 'remolque' AND activo AND id <> NEW.id) THEN
    RAISE EXCEPTION 'el plan individual es para un solo vehículo con motor; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo AND NEW.tipo <> 'remolque') EXECUTE FUNCTION tt.limitar_plan();

-- Solo un tractocamión lleva remolque.
CREATE FUNCTION tt.validar_acople() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT tipo::text FROM tt.vehiculos WHERE id = NEW.tracto_id) IS DISTINCT FROM 'tractocamion'
     OR (SELECT tipo::text FROM tt.vehiculos WHERE id = NEW.remolque_id) IS DISTINCT FROM 'remolque' THEN
    RAISE EXCEPTION 'solo se engancha un remolque a un tractocamión' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER acoples_validar BEFORE INSERT ON tt.acoples FOR EACH ROW EXECUTE FUNCTION tt.validar_acople();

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
             ('QUI', 'Quinta rueda', 'acople', 'QUI'),
             ('HID', 'Bomba de frenos hidráulicos', 'frenos', 'HID'),
             ('PUE', 'Puerta', 'carroceria', 'PUE'),
             ('CLI', 'Compresor de aire acondicionado', 'carroceria', 'CLI'),
             ('SAL', 'Silla o cinturón', 'carroceria', 'SAL'),
             ('EQU', 'Extintor', 'carroceria', 'EQU')) AS x(codigo, nombre, sistema, tipo_posicion)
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

  -- Kilómetros que suele durar cada clase, según docs/repuestos-y-modelos.md. Son para comparar; el administrador los cambia.
  UPDATE tt.tipos_pieza t SET vida_util_km = x.km
  FROM (VALUES ('LLA', 240000), ('BAN', 160000), ('CAM', 400000), ('EMB', 400000), ('AMO', 240000)) AS x(codigo, km)
  WHERE t.empresa_id = p_empresa AND t.codigo = x.codigo AND t.vida_util_km IS NULL;
  -- Las grapas de un camión liviano llevan menos torque que las de un tractocamión.
  UPDATE tt.plantillas_tarea SET datos_requeridos = '[{"clave":"torque_nm","tipo":"numero","min":100}]'
  WHERE empresa_id = p_empresa AND codigo = 'T-REQ-GRA' AND datos_requeridos = '[{"clave":"torque_nm","tipo":"numero","min":300}]';

  -- Lo que solo aplica a algunos vehículos: un camión o un bus cambian el aceite antes y sus ruedas llevan menos torque.
  UPDATE tt.plantillas_tarea SET aplica_a = '{tractocamion,remolque}' WHERE empresa_id = p_empresa AND aplica_a IS NULL AND codigo IN ('T-ACE-MOT', 'T-REQ-TUE');
  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, aplica_a, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.aplica::text[], x.datos::jsonb
  FROM (VALUES
       ('T-ACE-LIG', 'Cambio de aceite de motor y filtro, camión o bus', 'motor', 'MOT', 10000, 180, NULL, NULL, 10, '{camion,bus}', '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-LIG', 'Requinteo de tuercas de rueda, camión o bus', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20, '{camion,bus}', '[{"clave":"torque_nm","tipo":"numero","min":100}]'),
       ('T-PUR-AIR', 'Purga de tanques de aire y revisión del secador', 'frenos', 'AIR', NULL, 7, NULL, NULL, 0, NULL, '[]'),
       ('T-REV-HID', 'Revisión de frenos hidráulicos (nivel, fugas, pedal)', 'frenos', 'HID', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-LIQ-FRE', 'Cambio de líquido de frenos', 'frenos', 'HID', 40000, 730, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-PUE', 'Revisión de puertas (cierre, sensores, apertura de emergencia)', 'carroceria', 'PUE', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-SAL', 'Revisión de sillas, cinturones y salidas de emergencia', 'carroceria', 'SAL', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-EQU', 'Revisión de extintor y botiquín', 'carroceria', 'EQU', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-CLI', 'Mantenimiento de aire acondicionado', 'carroceria', 'CLI', NULL, 180, NULL, NULL, 10, NULL, '[]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, aplica, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;
SELECT tt.catalogo_inicial(id) FROM tt.empresas;

-- migrate:down
DROP TRIGGER acoples_validar ON tt.acoples;
DROP FUNCTION tt.validar_acople();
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
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
CREATE OR REPLACE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF FOUND AND EXISTS (SELECT 1 FROM tt.vehiculos
                       WHERE empresa_id = NEW.empresa_id AND tipo = 'tractocamion' AND activo AND id <> NEW.id) THEN
    RAISE EXCEPTION 'el plan individual es para un solo tractocamión; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo AND NEW.tipo = 'tractocamion') EXECUTE FUNCTION tt.limitar_plan();
CREATE OR REPLACE FUNCTION tt.aplicar_lectura_km() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.horas IS NOT NULL AND v.tipo <> 'tractocamion' THEN
    RAISE EXCEPTION 'solo un tractocamión tiene horas de motor' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.anulado_por IS NULL THEN
    -- Si uno de los dos números baja, la lectura completa queda por revisar: no se sabe cuál está mal.
    IF NEW.km < v.km_actual OR NEW.horas < v.horas_actual THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km, horas_actual = coalesce(NEW.horas, horas_actual) WHERE id = NEW.vehiculo_id;
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE OR REPLACE FUNCTION tt.crear_tareas_derivadas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE tipo text;
BEGIN
  SELECT tp.tipo_posicion INTO tipo
  FROM tt.piezas p JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
  WHERE p.id = NEW.pieza_entra_id;

  IF tipo IS NOT NULL THEN
    INSERT INTO tt.tareas_programadas
      (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, origen_id)
    SELECT NEW.empresa_id, NEW.vehiculo_id, NEW.posicion_id, pl.id,
           CASE WHEN pl.km_tras_disparo IS NOT NULL THEN NEW.km + pl.km_tras_disparo END,
           CASE WHEN pl.intervalo_dias IS NOT NULL THEN (NEW.realizado_en::date + pl.intervalo_dias) END,
           NEW.id
    FROM tt.plantillas_tarea pl
    WHERE pl.empresa_id = NEW.empresa_id
      AND pl.activo
      AND pl.disparador = 'cambio:' || tipo
      AND (pl.km_tras_disparo IS NOT NULL OR pl.intervalo_dias IS NOT NULL);
  END IF;
  RETURN NEW;
END $$;
CREATE OR REPLACE FUNCTION tt.programar_iniciales(p_vehiculo uuid, p_solo_horas boolean DEFAULT false) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE n int;
BEGIN
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas)
  SELECT v.empresa_id, v.id, pos.id, p.id, v.km_actual + p.intervalo_km, current_date + p.intervalo_dias,
         v.horas_actual + p.intervalo_horas
  FROM tt.vehiculos v
  JOIN tt.plantillas_tarea p ON p.empresa_id = v.empresa_id AND p.activo AND p.disparador IS NULL
                            AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL
                                 OR v.horas_actual + p.intervalo_horas IS NOT NULL)
                            AND (NOT p_solo_horas OR p.intervalo_horas IS NOT NULL)
  LEFT JOIN tt.posiciones pos ON pos.vehiculo_id = v.id AND pos.tipo = p.tipo_posicion AND pos.activo
  WHERE v.id = p_vehiculo AND (p.tipo_posicion IS NULL OR pos.id IS NOT NULL)
    AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t
                    WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      AND t.estado IN ('pendiente', 'asignada'));
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;
DROP TRIGGER vehiculos_equipo ON tt.vehiculos;
CREATE TRIGGER vehiculos_equipo
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.configuracion IS NOT NULL
                     AND (OLD.suspension, OLD.combustible) IS DISTINCT FROM (NEW.suspension, NEW.combustible))
  EXECUTE FUNCTION tt.al_cambiar_equipo();
CREATE OR REPLACE FUNCTION tt.ajustar_posiciones(p_vehiculo uuid) RETURNS void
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
DROP FUNCTION tt.le_toca(jsonb, tt.vehiculos);
ALTER TABLE tt.plantillas_tarea DROP COLUMN aplica_a;
UPDATE tt.vehiculos SET combustible = 'diesel' WHERE combustible = 'gasolina';
ALTER TABLE tt.vehiculos
  DROP CONSTRAINT vehiculos_combustible_check,
  ADD CONSTRAINT vehiculos_combustible_check CHECK (combustible IN ('diesel', 'gas')),
  DROP COLUMN motor,
  DROP COLUMN frenos;
