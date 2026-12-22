-- migrate:up
-- Qué texto de la política aceptó cada usuario: la fecha sola no prueba qué se le informó (Ley 1581, art. 9 y 12).
ALTER TABLE tt.usuarios ADD COLUMN politica_version text;

-- migrate:down
ALTER TABLE tt.usuarios DROP COLUMN politica_version;
