-- migrate:up
-- Borrar la cuenta (RF-42, RN-16, ADR 026).
ALTER TABLE tt.usuarios
  ADD COLUMN borrado_en timestamptz,
  DROP CONSTRAINT usuarios_check,
  ADD CONSTRAINT usuarios_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL OR borrado_en IS NOT NULL);

-- Los hechos no se borran, salvo con la cuenta completa. La marca sola no alcanza: la aplicación no tiene permiso de DELETE.
CREATE OR REPLACE FUNCTION tt.prohibir_borrado() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF current_setting('app.borrando_cuenta', true) = OLD.empresa_id::text THEN RETURN OLD; END IF;
  RAISE EXCEPTION 'Las filas de % no se borran; use anulado_por (RN-09)', TG_TABLE_NAME;
END $$;

-- 'cuenta' si al irse la persona de la sesión se borra todo; 'persona' si solo se quitan sus datos. NULL si ya no está activa.
CREATE FUNCTION tt.alcance_borrado() RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE WHEN e.plan = 'individual' OR (u.rol = 'administrador' AND NOT EXISTS (
                SELECT 1 FROM tt.usuarios o
                WHERE o.empresa_id = u.empresa_id AND o.id <> u.id AND o.rol = 'administrador' AND o.activo AND o.hash_clave IS NOT NULL))
              THEN 'cuenta' ELSE 'persona' END
  FROM tt.usuarios u JOIN tt.empresas e ON e.id = u.empresa_id
  WHERE u.id = tt.usuario_actual() AND u.empresa_id = tt.empresa_actual() AND u.activo
$$;

-- Borra a la persona de la sesión, o su cuenta completa. p_alcance es lo que ella vio antes de confirmar.
CREATE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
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
REVOKE EXECUTE ON FUNCTION tt.borrar_cuenta(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tt.borrar_cuenta(text) TO tt_app;

-- migrate:down
DROP FUNCTION tt.borrar_cuenta(text);
DROP FUNCTION tt.alcance_borrado();
CREATE OR REPLACE FUNCTION tt.prohibir_borrado() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Las filas de % no se borran; use anulado_por (RN-09)', TG_TABLE_NAME;
END $$;
ALTER TABLE tt.usuarios
  DROP CONSTRAINT usuarios_contacto,
  DROP COLUMN borrado_en,
  -- NOT VALID: quien ya borró su cuenta no tiene contacto, y no se recupera.
  ADD CONSTRAINT usuarios_check CHECK (correo IS NOT NULL OR telefono IS NOT NULL) NOT VALID;
