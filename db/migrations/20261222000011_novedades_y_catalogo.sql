-- migrate:up
-- El taller marca una novedad como atendida (tablero del jefe) y el catálogo llega a los vehículos que ya existen.

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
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
      CASE WHEN p_rol = 'administrador' THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

-- RN-09: de una novedad solo cambia su estado. Lo que reportó el conductor queda como lo escribió.
CREATE FUNCTION tt.proteger_novedad() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF to_jsonb(NEW) - ARRAY['estado', 'cerrada_por_intervencion', 'actualizado_en', 'seq']
     IS DISTINCT FROM to_jsonb(OLD) - ARRAY['estado', 'cerrada_por_intervencion', 'actualizado_en', 'seq'] THEN
    RAISE EXCEPTION 'RN-09: de una novedad solo se cambia el estado' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER novedades_proteger
  BEFORE UPDATE ON tt.novedades
  FOR EACH ROW EXECUTE FUNCTION tt.proteger_novedad();

-- RF-07: una tarea nueva del catálogo se programa en los vehículos que ya existen. Antes solo la recibían los que se
-- registraran después. Solo cuando la crea una persona: las semillas y las migraciones arman sus propias tareas.
CREATE FUNCTION tt.programar_plantilla() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() IS NOT NULL AND NEW.activo AND (TG_OP = 'INSERT' OR NOT OLD.activo) THEN
    PERFORM tt.programar_iniciales(v.id) FROM tt.vehiculos v WHERE v.empresa_id = NEW.empresa_id AND v.activo;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER plantillas_programar
  AFTER INSERT OR UPDATE ON tt.plantillas_tarea
  FOR EACH ROW EXECUTE FUNCTION tt.programar_plantilla();

-- migrate:down
DROP TRIGGER plantillas_programar ON tt.plantillas_tarea;
DROP FUNCTION tt.programar_plantilla();
DROP TRIGGER novedades_proteger ON tt.novedades;
DROP FUNCTION tt.proteger_novedad();

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla IN ('novedades', 'fotos') AND p_operacion <> 'insert'
      OR p_tabla IN ('vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;
