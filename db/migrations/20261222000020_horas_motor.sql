-- migrate:up
-- RF-13 y RN-04: vencimiento por horas de motor. Las horas llegan en la misma lectura que el kilometraje.
ALTER TABLE tt.lecturas_km ADD COLUMN horas int CHECK (horas >= 0);
ALTER TABLE tt.vehiculos ADD COLUMN horas_actual int CHECK (horas_actual >= 0); -- NULL: nunca se han leído
ALTER TABLE tt.tareas_programadas ADD COLUMN vence_horas int;
ALTER TABLE tt.tareas_programadas DROP CONSTRAINT tareas_programadas_check;
ALTER TABLE tt.tareas_programadas ADD CONSTRAINT tareas_programadas_check
  CHECK (vence_km IS NOT NULL OR vence_fecha IS NOT NULL OR vence_horas IS NOT NULL);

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

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'horas_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion']
$$;

CREATE OR REPLACE FUNCTION tt.cerrar_tarea() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE t tt.tareas_programadas;
BEGIN
  SELECT * INTO t FROM tt.tareas_programadas WHERE id = NEW.tarea_id FOR UPDATE;
  IF t.vehiculo_id <> NEW.vehiculo_id THEN
    RAISE EXCEPTION 'tarea_id es de otro vehículo' USING ERRCODE = 'TT422';
  END IF;
  IF t.estado NOT IN ('pendiente', 'asignada') THEN RETURN NEW; END IF;

  UPDATE tt.tareas_programadas SET estado = 'cerrada' WHERE id = t.id;
  -- Las horas se cuentan desde la última lectura del vehículo: el trabajo no las trae (ADR 013).
  -- Las plantillas sin intervalo (requinteos) no se repiten.
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas, origen_id)
  SELECT t.empresa_id, t.vehiculo_id, t.posicion_id, p.id, NEW.km + p.intervalo_km,
         NEW.realizado_en::date + p.intervalo_dias, v.horas_actual + p.intervalo_horas, NEW.id
  FROM tt.plantillas_tarea p JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  WHERE p.id = t.plantilla_id AND p.activo
    AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL OR v.horas_actual + p.intervalo_horas IS NOT NULL);
  RETURN NEW;
END $$;

DROP FUNCTION tt.programar_iniciales(uuid);
CREATE FUNCTION tt.programar_iniciales(p_vehiculo uuid, p_solo_horas boolean DEFAULT false) RETURNS int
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

-- La primera lectura de horas de un vehículo pone en marcha sus tareas por horas: completa las abiertas y crea las que
-- solo dependen de las horas, que antes no se podían programar.
CREATE FUNCTION tt.iniciar_horas() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.tareas_programadas t SET vence_horas = NEW.horas_actual + p.intervalo_horas
  FROM tt.plantillas_tarea p
  WHERE p.id = t.plantilla_id AND p.disparador IS NULL AND p.intervalo_horas IS NOT NULL
    AND t.vehiculo_id = NEW.id AND t.estado IN ('pendiente', 'asignada') AND t.vence_horas IS NULL;
  PERFORM tt.programar_iniciales(NEW.id, true);
  RETURN NEW;
END $$;

CREATE TRIGGER vehiculos_iniciar_horas
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (OLD.horas_actual IS NULL AND NEW.horas_actual IS NOT NULL)
  EXECUTE FUNCTION tt.iniciar_horas();

-- RN-09: al anular una lectura, las horas vigentes vuelven a ser las mayores de las válidas. El kilometraje lo corrige sync_push.
CREATE FUNCTION tt.anular_horas() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.vehiculos v
  SET horas_actual = (SELECT max(l.horas) FROM tt.lecturas_km l
                      WHERE l.vehiculo_id = v.id AND l.anulado_por IS NULL AND NOT l.por_revisar)
  WHERE v.id = NEW.vehiculo_id;
  RETURN NEW;
END $$;

CREATE TRIGGER lecturas_km_anular_horas
  AFTER UPDATE ON tt.lecturas_km
  FOR EACH ROW WHEN (OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL AND NEW.horas IS NOT NULL)
  EXECUTE FUNCTION tt.anular_horas();

-- RN-06: el color también mira las horas.
CREATE OR REPLACE VIEW tt.estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)
              OR (t.vence_horas IS NOT NULL AND v.horas_actual >= t.vence_horas)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND coalesce(p.intervalo_km, p.km_tras_disparo) IS NOT NULL
                   AND v.km_actual >= t.vence_km - coalesce(p.intervalo_km, p.km_tras_disparo) * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))
              OR (t.vence_horas IS NOT NULL AND p.intervalo_horas IS NOT NULL
                   AND v.horas_actual >= t.vence_horas - p.intervalo_horas * p.aviso_pct / 100)) AS proxima
  FROM tt.tareas_programadas t
  JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM tt.intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM tt.posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;

-- migrate:down
DROP TRIGGER lecturas_km_anular_horas ON tt.lecturas_km;
DROP FUNCTION tt.anular_horas();
DROP TRIGGER vehiculos_iniciar_horas ON tt.vehiculos;
DROP FUNCTION tt.iniciar_horas();
CREATE OR REPLACE VIEW tt.estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND coalesce(p.intervalo_km, p.km_tras_disparo) IS NOT NULL
                   AND v.km_actual >= t.vence_km - coalesce(p.intervalo_km, p.km_tras_disparo) * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))) AS proxima
  FROM tt.tareas_programadas t
  JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM tt.intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM tt.posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;

DROP FUNCTION tt.programar_iniciales(uuid, boolean);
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

CREATE OR REPLACE FUNCTION tt.aplicar_lectura_km() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE vigente int;
BEGIN
  SELECT km_actual INTO vigente FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.anulado_por IS NULL THEN
    IF NEW.km < vigente THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km WHERE id = NEW.vehiculo_id;
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion']
$$;

CREATE OR REPLACE FUNCTION tt.cerrar_tarea() RETURNS trigger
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

-- Las tareas que solo vencían por horas quedan para hoy: sin esa columna no tendrían vencimiento.
UPDATE tt.tareas_programadas SET vence_fecha = current_date WHERE vence_km IS NULL AND vence_fecha IS NULL;
ALTER TABLE tt.tareas_programadas DROP CONSTRAINT tareas_programadas_check;
ALTER TABLE tt.tareas_programadas DROP COLUMN vence_horas;
ALTER TABLE tt.tareas_programadas ADD CONSTRAINT tareas_programadas_check CHECK (vence_km IS NOT NULL OR vence_fecha IS NOT NULL);
ALTER TABLE tt.vehiculos DROP COLUMN horas_actual;
ALTER TABLE tt.lecturas_km DROP COLUMN horas;
