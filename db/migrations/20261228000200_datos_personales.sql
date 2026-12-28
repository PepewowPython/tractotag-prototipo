-- migrate:up
-- Datos personales (RNF-12, CAM-18): qué términos aceptó quien creó la cuenta, y que el administrador pueda suprimir los datos de
-- quien ya no puede entrar a hacerlo.
ALTER TABLE tt.usuarios ADD COLUMN acepto_terminos timestamptz, ADD COLUMN terminos_version text;

-- Quita nombre, contacto y clave de una persona. Sus trabajos quedan sin su nombre (RN-16). Solo la llaman las dos de abajo.
CREATE FUNCTION tt.quitar_datos(p_empresa uuid, p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = p_empresa AND asignada_a = p_usuario AND estado IN ('pendiente', 'asignada');
  UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = p_empresa AND conductor_id = p_usuario;
  DELETE FROM tt.refresh_tokens WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
  WHERE empresa_id = p_empresa AND id = p_usuario;
  -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
  UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
  WHERE empresa_id = p_empresa AND tabla = 'usuarios' AND fila_id = p_usuario;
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
  WITH a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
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

-- El administrador suprime los datos de otra persona de su empresa (Ley 1581 de 2012, artículo 15). La suya la borra con borrar_cuenta.
CREATE FUNCTION tt.suprimir_persona(p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE e uuid := tt.empresa_actual();
BEGIN
  PERFORM tt.bloquear_escritura();
  IF NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = tt.usuario_actual() AND empresa_id = e AND rol = 'administrador' AND activo) THEN
    RAISE EXCEPTION 'Solo el administrador puede borrar los datos de otra persona' USING ERRCODE = 'TT403';
  END IF;
  IF p_usuario = tt.usuario_actual() THEN
    RAISE EXCEPTION 'Para borrar sus propios datos use Perfil, Borrar mi cuenta' USING ERRCODE = 'TT400';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = p_usuario AND empresa_id = e AND borrado_en IS NULL) THEN
    RAISE EXCEPTION 'La persona no existe en su empresa o ya no tiene datos' USING ERRCODE = 'TT409';
  END IF;
  PERFORM tt.quitar_datos(e, p_usuario);
END $$;
REVOKE EXECUTE ON FUNCTION tt.quitar_datos(uuid, uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION tt.suprimir_persona(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tt.suprimir_persona(uuid) TO tt_app;

-- migrate:down
DROP FUNCTION tt.suprimir_persona(uuid);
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
    UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = e AND asignada_a = yo AND estado IN ('pendiente', 'asignada');
    UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = e AND conductor_id = yo;
    DELETE FROM tt.refresh_tokens WHERE empresa_id = e AND usuario_id = yo;
    UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = e AND usuario_id = yo;
    UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
    WHERE empresa_id = e AND id = yo;
    -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
    UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
    WHERE empresa_id = e AND tabla = 'usuarios' AND fila_id = yo;
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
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
DROP FUNCTION tt.quitar_datos(uuid, uuid);
ALTER TABLE tt.usuarios DROP COLUMN acepto_terminos, DROP COLUMN terminos_version;
