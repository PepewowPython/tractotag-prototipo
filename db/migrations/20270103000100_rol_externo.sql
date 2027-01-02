-- migrate:up
-- Mecánico externo (CAM-30). Va en su propia migración: PostgreSQL no deja usar un valor nuevo de un enum en la misma
-- transacción que lo agrega.
ALTER TYPE tt.rol_usuario ADD VALUE IF NOT EXISTS 'externo';

-- migrate:down
-- PostgreSQL no quita valores de un enum. Sobra sin estorbar: la migración siguiente, al deshacerse, desactiva a los externos.
SELECT 1;
