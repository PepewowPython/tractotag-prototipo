-- migrate:up
-- RNF-03: segundos entre abrir el formulario y guardarlo. Los mide el celular; NULL si la app no los envió.
-- sync_push y sync_pull no cambian: aceptan y entregan las columnas que tenga la tabla.
ALTER TABLE tt.intervenciones ADD COLUMN segundos_registro int CHECK (segundos_registro >= 0);
ALTER TABLE tt.novedades ADD COLUMN segundos_registro int CHECK (segundos_registro >= 0);

-- migrate:down
ALTER TABLE tt.novedades DROP COLUMN segundos_registro;
ALTER TABLE tt.intervenciones DROP COLUMN segundos_registro;
