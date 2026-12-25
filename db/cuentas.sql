-- Cómo va cada cuenta: prueba, al día, por pagar o limitada (RF-44). La corre el dueño del proyecto. Deja fijos los cobros que falten.
-- Uso:  make cuentas   (o psql -v ON_ERROR_STOP=1 -f db/cuentas.sql)
BEGIN;
CREATE TEMP TABLE cuentas ON COMMIT DROP AS SELECT ''::text AS cuenta, ''::text AS documento, ''::text AS plan, c.* FROM tt.estado_cuenta() c WHERE false;
DO $$
DECLARE e record;
BEGIN
  FOR e IN SELECT * FROM tt.empresas LOOP
    PERFORM set_config('app.empresa_id', e.id::text, true);
    INSERT INTO cuentas SELECT e.nombre, coalesce(e.nit, e.documento), e.plan, c.* FROM tt.estado_cuenta() c;
  END LOOP;
END $$;
SELECT cuenta, documento, plan, estado, debe, pagar_hasta, prueba_hasta, ano_hasta FROM cuentas ORDER BY debe DESC, cuenta;
COMMIT;
