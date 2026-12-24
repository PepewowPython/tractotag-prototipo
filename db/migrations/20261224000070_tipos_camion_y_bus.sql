-- migrate:up
-- Van en su propia migración: PostgreSQL no deja usar un valor nuevo de un enum en la misma transacción que lo agrega.
ALTER TYPE tt.tipo_unidad ADD VALUE IF NOT EXISTS 'camion';
ALTER TYPE tt.tipo_unidad ADD VALUE IF NOT EXISTS 'bus';

-- migrate:down
-- PostgreSQL no quita valores de un enum. Sobran sin estorbar.
SELECT 1;
