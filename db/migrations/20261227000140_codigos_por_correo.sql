-- migrate:up
-- Códigos que se envían al correo para recuperar la contraseña o crear una cuenta (RF-46, RF-47, ADR 029).
-- No guarda el correo ni el código: solo huellas que calcula la API con su clave. No es de una empresa: quien se registra aún no tiene.
CREATE TABLE tt.codigos_correo (
  id          uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  pedido      uuid NOT NULL,
  correo      text NOT NULL,
  motivo      text NOT NULL CHECK (motivo IN ('clave', 'registro')),
  usuario_id  uuid REFERENCES tt.usuarios(id) ON DELETE CASCADE,
  -- NULL: se pidió para un correo al que no le sirve ninguno. Cuenta para los límites, así la respuesta no delata quién tiene cuenta.
  codigo      text,
  fallos      int NOT NULL DEFAULT 0,
  creado_en   timestamptz NOT NULL DEFAULT now(),
  cerrado_en  timestamptz
);
CREATE INDEX codigos_correo_correo ON tt.codigos_correo (correo, creado_en);
CREATE INDEX codigos_correo_usuario ON tt.codigos_correo (usuario_id);
ALTER TABLE tt.codigos_correo ENABLE ROW LEVEL SECURITY;

-- Anota un pedido y anula los anteriores. Devuelve 0, o cuántos segundos faltan para poder pedir otro.
CREATE FUNCTION tt.pedir_codigo(p_correo text, p_motivo text, p_usuarios uuid[], p_codigos text[]) RETURNS int
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  libre timestamptz;
  este uuid := tt.uuid_v7();
BEGIN
  PERFORM pg_advisory_xact_lock(7476, hashtext(p_correo));
  DELETE FROM tt.codigos_correo WHERE creado_en < now() - interval '1 day';
  WITH p AS (SELECT min(creado_en) AS en FROM tt.codigos_correo WHERE correo = p_correo GROUP BY pedido),
       n AS (SELECT en, row_number() OVER (ORDER BY en DESC) AS puesto FROM p)
  SELECT max(en + CASE puesto WHEN 1 THEN interval '1 minute' WHEN 5 THEN interval '1 hour' ELSE interval '1 day' END) INTO libre
  FROM n WHERE puesto IN (1, 5, 10);
  IF libre > now() THEN RETURN ceil(extract(epoch FROM libre - now())); END IF;

  UPDATE tt.codigos_correo SET cerrado_en = now() WHERE correo = p_correo AND motivo = p_motivo AND cerrado_en IS NULL;
  INSERT INTO tt.codigos_correo (pedido, correo, motivo, usuario_id, codigo)
  SELECT este, p_correo, p_motivo, u, c FROM unnest(p_usuarios, p_codigos) AS x(u, c);
  RETURN 0;
END $$;

-- El código que coincide, si todavía sirve. Si no coincide ninguno cuenta un fallo; al quinto dejan de servir.
CREATE FUNCTION tt.probar_codigo(p_correo text, p_motivo text, p_codigo text) RETURNS TABLE (id uuid, usuario_id uuid)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
#variable_conflict use_column
BEGIN
  PERFORM pg_advisory_xact_lock(7476, hashtext(p_correo));
  RETURN QUERY SELECT c.id, c.usuario_id FROM tt.codigos_correo c
    WHERE c.correo = p_correo AND c.motivo = p_motivo AND c.codigo = p_codigo
      AND c.cerrado_en IS NULL AND c.fallos < 5 AND c.creado_en > now() - interval '15 minutes'
    LIMIT 1;
  IF NOT FOUND THEN
    UPDATE tt.codigos_correo c SET fallos = c.fallos + 1 WHERE c.correo = p_correo AND c.motivo = p_motivo AND c.cerrado_en IS NULL;
  END IF;
END $$;

-- Lo cierra al usarlo, en la misma transacción que crea la cuenta o cambia la contraseña. false si otro se adelantó.
CREATE FUNCTION tt.gastar_codigo(p_id uuid) RETURNS boolean
LANGUAGE sql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
  WITH g AS (UPDATE tt.codigos_correo SET cerrado_en = now() WHERE id = p_id AND cerrado_en IS NULL RETURNING pedido),
       -- Con varias empresas, usar el de una anula los demás.
       h AS (UPDATE tt.codigos_correo c SET cerrado_en = now() FROM g WHERE c.pedido = g.pedido AND c.id <> p_id)
  SELECT EXISTS (SELECT 1 FROM g)
$$;

-- Permisos (no van en db/schema.sql)
REVOKE ALL ON tt.codigos_correo FROM PUBLIC, tt_app;
REVOKE ALL ON FUNCTION tt.pedir_codigo(text, text, uuid[], text[]), tt.probar_codigo(text, text, text), tt.gastar_codigo(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tt.pedir_codigo(text, text, uuid[], text[]), tt.probar_codigo(text, text, text), tt.gastar_codigo(uuid) TO tt_app;

-- migrate:down
DROP FUNCTION tt.gastar_codigo(uuid);
DROP FUNCTION tt.probar_codigo(text, text, text);
DROP FUNCTION tt.pedir_codigo(text, text, uuid[], text[]);
DROP TABLE tt.codigos_correo;
