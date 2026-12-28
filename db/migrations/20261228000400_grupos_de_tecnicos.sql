-- migrate:up
-- El grupo de técnicos de cada jefe de taller (RF-61). NULL: sin grupo, lo ven todos los jefes.
ALTER TABLE tt.usuarios ADD COLUMN jefe_id uuid REFERENCES tt.usuarios(id);

CREATE FUNCTION tt.validar_jefe() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Quien deja de ser técnico sale del grupo.
  IF NEW.rol <> 'tecnico' THEN NEW.jefe_id := NULL; END IF;
  IF NEW.jefe_id IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.jefe_id IS DISTINCT FROM OLD.jefe_id) AND NOT EXISTS (
       SELECT 1 FROM tt.usuarios WHERE id = NEW.jefe_id AND empresa_id = NEW.empresa_id AND rol = 'jefe_taller' AND activo) THEN
    RAISE EXCEPTION 'el grupo debe ser de un jefe de taller activo de la empresa' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_validar_jefe BEFORE INSERT OR UPDATE ON tt.usuarios FOR EACH ROW EXECUTE FUNCTION tt.validar_jefe();

-- Un jefe que se va, se desactiva o cambia de rol deja a sus técnicos sin grupo.
CREATE FUNCTION tt.soltar_grupo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET jefe_id = NULL WHERE jefe_id = NEW.id;
  RETURN NULL;
END $$;
CREATE TRIGGER usuarios_soltar_grupo AFTER UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.rol = 'jefe_taller' AND OLD.activo AND NOT (NEW.rol = 'jefe_taller' AND NEW.activo)) EXECUTE FUNCTION tt.soltar_grupo();

-- migrate:down
DROP TRIGGER usuarios_soltar_grupo ON tt.usuarios;
DROP TRIGGER usuarios_validar_jefe ON tt.usuarios;
DROP FUNCTION tt.soltar_grupo();
DROP FUNCTION tt.validar_jefe();
ALTER TABLE tt.usuarios DROP COLUMN jefe_id;
