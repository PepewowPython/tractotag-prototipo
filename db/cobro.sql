-- Cuánto paga cada cuenta el día 1 de un mes, en pesos y sin IVA (CAM-03). La corre el dueño del proyecto; no cambia nada.
-- Uso:  psql -v ON_ERROR_STOP=1 -v mes=2027-02-01 -f db/cobro.sql
BEGIN;
CREATE TEMP TABLE cobro (cuenta text, documento text, orden int, concepto text, cantidad int, precio int, valor int) ON COMMIT DROP;
SELECT set_config('cobro.mes', :'mes', true) \gset _
DO $$
DECLARE e record;
BEGIN
  FOR e IN SELECT id, nombre, coalesce(nit, documento) AS documento FROM tt.empresas LOOP
    PERFORM set_config('app.empresa_id', e.id::text, true);
    INSERT INTO cobro SELECT e.nombre, e.documento, row_number() OVER (), c.* FROM tt.cobro_del_mes(current_setting('cobro.mes')::date) c;
  END LOOP;
END $$;
SELECT cuenta, documento, coalesce(concepto, 'TOTAL') AS concepto, cantidad, precio, sum(valor) AS valor
FROM cobro GROUP BY GROUPING SETS ((cuenta, documento, orden, concepto, cantidad, precio), (cuenta, documento))
ORDER BY cuenta, documento, orden NULLS LAST;
ROLLBACK;
