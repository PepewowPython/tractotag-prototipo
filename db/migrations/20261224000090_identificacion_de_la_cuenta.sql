-- migrate:up
-- Cada cuenta tiene un identificador legal único y acorde con su plan: NIT la empresa, documento la persona (RF-40, ADR 024).
-- Puede faltar en las cuentas creadas antes; el registro lo exige.
ALTER TABLE tt.empresas
  ADD COLUMN documento_tipo text CHECK (documento_tipo IN ('CC', 'CE', 'PPT')),
  ADD COLUMN documento text CHECK (documento ~ '^[1-9][0-9]{3,9}$'),
  ADD CONSTRAINT empresas_documento_key UNIQUE (documento_tipo, documento),
  ADD CONSTRAINT empresas_documento_completo CHECK ((documento IS NULL) = (documento_tipo IS NULL)),
  ADD CONSTRAINT empresas_identificacion_del_plan CHECK (CASE plan WHEN 'individual' THEN nit IS NULL ELSE documento IS NULL END);

-- migrate:down
ALTER TABLE tt.empresas
  DROP CONSTRAINT empresas_identificacion_del_plan,
  DROP CONSTRAINT empresas_documento_completo,
  DROP CONSTRAINT empresas_documento_key,
  DROP COLUMN documento,
  DROP COLUMN documento_tipo;
