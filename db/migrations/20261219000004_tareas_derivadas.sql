-- migrate:up
-- S0 fase 1: RN-07. Un cambio de llanta o de ballesta crea la tarea de requinteo.
--
-- La regla no depende de la app: al insertar un cambio de pieza (intervención), se buscan las plantillas
-- de la empresa cuyo disparador coincide con el tipo de posición de la pieza que entra ("cambio:LLA").
-- Cada plantilla genera una tarea programada desde el kilometraje y la fecha reales del cambio (RN-05).
-- Corre dentro de la misma transacción que el hecho, así que si el cambio se aplica, la tarea también.

CREATE FUNCTION tt.crear_tareas_derivadas() RETURNS trigger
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

CREATE TRIGGER intervenciones_tareas_derivadas
  AFTER INSERT ON tt.intervenciones
  FOR EACH ROW
  WHEN (NEW.tipo = 'cambio_pieza' AND NEW.posicion_id IS NOT NULL AND NEW.pieza_entra_id IS NOT NULL)
  EXECUTE FUNCTION tt.crear_tareas_derivadas();

-- migrate:down
DROP TRIGGER intervenciones_tareas_derivadas ON tt.intervenciones;
DROP FUNCTION tt.crear_tareas_derivadas();
