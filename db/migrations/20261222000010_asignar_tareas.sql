-- migrate:up
-- RF-16 sin señal: el jefe asigna desde el celular y el cambio llega por tt.sync_push. La regla vive aquí para que valga igual
-- por la sincronización y por POST /tareas/{id}/asignar. El celular solo envía asignada_a; el estado lo pone la base. Así una
-- asignación que llega tarde no reabre una tarea que el técnico ya cerró.
CREATE FUNCTION tt.validar_asignacion() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.asignada_a IS NOT DISTINCT FROM OLD.asignada_a THEN RETURN NEW; END IF;
    IF OLD.estado NOT IN ('pendiente', 'asignada') THEN
      RAISE EXCEPTION 'la tarea ya está cerrada' USING ERRCODE = 'TT422';
    END IF;
  ELSIF NEW.asignada_a IS NULL THEN
    RETURN NEW;
  END IF;
  IF NEW.asignada_a IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = NEW.asignada_a AND rol = 'tecnico' AND activo) THEN
    RAISE EXCEPTION 'solo se asignan tareas a técnicos activos' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado IN ('pendiente', 'asignada') THEN
    NEW.estado := CASE WHEN NEW.asignada_a IS NULL THEN 'pendiente' ELSE 'asignada' END;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER tareas_validar_asignacion
  BEFORE INSERT OR UPDATE ON tt.tareas_programadas
  FOR EACH ROW EXECUTE FUNCTION tt.validar_asignacion();

-- migrate:down
DROP TRIGGER tareas_validar_asignacion ON tt.tareas_programadas;
DROP FUNCTION tt.validar_asignacion();
