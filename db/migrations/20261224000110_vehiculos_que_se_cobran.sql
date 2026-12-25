-- migrate:up
-- Plan individual: un vehículo con motor y hasta 5 remolques activos (RF-34, CAM-03).
CREATE OR REPLACE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE otros int;
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF NOT FOUND THEN RETURN NEW; END IF;
  SELECT count(*) INTO otros FROM tt.vehiculos
  WHERE empresa_id = NEW.empresa_id AND activo AND id <> NEW.id AND (tipo = 'remolque') = (NEW.tipo = 'remolque');
  IF NEW.tipo = 'remolque' AND otros >= 5 THEN
    RAISE EXCEPTION 'el plan individual permite hasta 5 remolques; dé de baja uno o pase al plan de empresa' USING ERRCODE = 'TT422';
  ELSIF NEW.tipo <> 'remolque' AND otros >= 1 THEN
    RAISE EXCEPTION 'el plan individual es para un solo vehículo con motor; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo) EXECUTE FUNCTION tt.limitar_plan();

-- Cuándo estuvo activo cada vehículo (RF-43). De aquí sale lo que se cobra: la aplicación solo lo lee.
CREATE TABLE tt.periodos_vehiculo (
  id           uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id   uuid NOT NULL REFERENCES tt.empresas(id) ON DELETE CASCADE,
  vehiculo_id  uuid NOT NULL REFERENCES tt.vehiculos(id) ON DELETE CASCADE,
  desde        timestamptz NOT NULL,
  hasta        timestamptz CHECK (hasta >= desde)
);
CREATE UNIQUE INDEX periodos_vehiculo_abierto ON tt.periodos_vehiculo (vehiculo_id) WHERE hasta IS NULL;
CREATE INDEX periodos_vehiculo_empresa ON tt.periodos_vehiculo (empresa_id, desde);
ALTER TABLE tt.periodos_vehiculo ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.periodos_vehiculo FORCE ROW LEVEL SECURITY;
CREATE POLICY periodos_vehiculo_empresa ON tt.periodos_vehiculo
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());

-- Con la hora del servidor: la del celular la puede cambiar cualquiera. Corre como dueña porque la aplicación no escribe aquí.
CREATE FUNCTION tt.anotar_periodo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  IF NEW.activo THEN
    INSERT INTO tt.periodos_vehiculo (empresa_id, vehiculo_id, desde) VALUES (NEW.empresa_id, NEW.id, now())
    ON CONFLICT (vehiculo_id) WHERE hasta IS NULL DO NOTHING;
  ELSE
    UPDATE tt.periodos_vehiculo SET hasta = now() WHERE vehiculo_id = NEW.id AND hasta IS NULL;
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER vehiculos_anotar_periodo
  AFTER INSERT OR UPDATE OF activo ON tt.vehiculos
  FOR EACH ROW EXECUTE FUNCTION tt.anotar_periodo();

-- Vehículos activos al terminar cada día, con la hora de la empresa de la sesión. Hoy cuenta hasta este momento.
CREATE FUNCTION tt.vehiculos_por_dia(p_desde date, p_hasta date) RETURNS TABLE (dia date, con_motor int, remolques int)
LANGUAGE sql STABLE AS $$
  SELECT d.dia, (count(v.id) FILTER (WHERE v.tipo <> 'remolque'))::int, (count(v.id) FILTER (WHERE v.tipo = 'remolque'))::int
  FROM tt.empresas e
  CROSS JOIN LATERAL (SELECT g::date AS dia, least((g::date + 1)::timestamp AT TIME ZONE e.zona_horaria, now()) AS cierre
                      FROM generate_series(p_desde::timestamp, least(p_hasta, (now() AT TIME ZONE e.zona_horaria)::date)::timestamp, interval '1 day') g) d
  LEFT JOIN tt.periodos_vehiculo p ON p.empresa_id = e.id AND p.desde <= d.cierre AND (p.hasta IS NULL OR p.hasta > d.cierre)
  LEFT JOIN tt.vehiculos v ON v.id = p.vehiculo_id
  WHERE e.id = tt.empresa_actual()
  GROUP BY d.dia ORDER BY d.dia
$$;

-- Los que ya estaban activos cuentan desde que se registraron. De los dados de baja antes no se sabe la fecha.
INSERT INTO tt.periodos_vehiculo (empresa_id, vehiculo_id, desde) SELECT empresa_id, id, creado_en FROM tt.vehiculos WHERE activo;

REVOKE ALL ON tt.periodos_vehiculo FROM tt_app;
GRANT SELECT ON tt.periodos_vehiculo TO tt_app;

-- migrate:down
DROP FUNCTION tt.vehiculos_por_dia(date, date);
DROP TRIGGER vehiculos_anotar_periodo ON tt.vehiculos;
DROP FUNCTION tt.anotar_periodo();
DROP TABLE tt.periodos_vehiculo;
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
