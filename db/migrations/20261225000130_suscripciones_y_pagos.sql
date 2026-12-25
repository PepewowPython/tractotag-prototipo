-- migrate:up
-- Prueba gratis, pago anual, cobros y pagos (RF-44, CAM-03). La aplicación solo lee estas tablas; las escribe la base o el dueño del proyecto.
CREATE TABLE tt.suscripciones (
  empresa_id    uuid PRIMARY KEY REFERENCES tt.empresas(id) ON DELETE CASCADE,
  prueba_hasta  date NOT NULL    -- último día gratis
);
-- Cada fila son 12 meses pagados por adelantado, al precio de 10.
CREATE TABLE tt.anos_pagados (
  empresa_id  uuid NOT NULL REFERENCES tt.empresas(id) ON DELETE CASCADE,
  desde       date NOT NULL CHECK (extract(day FROM desde) = 1),
  PRIMARY KEY (empresa_id, desde)
);
-- Lo que se le cobró a una cuenta el día 1 de cada mes. Queda fijo: un cambio posterior no lo altera.
CREATE TABLE tt.cobros (
  empresa_id  uuid NOT NULL REFERENCES tt.empresas(id) ON DELETE CASCADE,
  mes         date NOT NULL CHECK (extract(day FROM mes) = 1),
  valor       int NOT NULL CHECK (valor >= 0),
  lineas      jsonb NOT NULL,
  creado_en   timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (empresa_id, mes)
);
-- Sin datos bancarios: solo lo necesario para encontrar el pago en el banco o en la pasarela.
CREATE TABLE tt.pagos (
  id           uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id   uuid NOT NULL REFERENCES tt.empresas(id) ON DELETE CASCADE,
  valor        int NOT NULL CHECK (valor > 0),
  medio        text NOT NULL CHECK (medio IN ('transferencia', 'pse', 'otro')),
  referencia   text NOT NULL CHECK (referencia ~ '\S' AND length(referencia) <= 100),
  recibido_el  date NOT NULL,
  anotado_en   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (medio, referencia)     -- el mismo pago no se anota dos veces
);
CREATE INDEX pagos_empresa ON tt.pagos (empresa_id, recibido_el);
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['suscripciones', 'anos_pagados', 'cobros', 'pagos'] LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
    EXECUTE format('REVOKE ALL ON tt.%I FROM tt_app', t);
    EXECUTE format('GRANT SELECT ON tt.%I TO tt_app', t);
  END LOOP;
END $$;

-- 30 días gratis, contando el día en que se crea la cuenta.
CREATE FUNCTION tt.iniciar_prueba() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  INSERT INTO tt.suscripciones (empresa_id, prueba_hasta) VALUES (NEW.id, (NEW.creado_en AT TIME ZONE NEW.zona_horaria)::date + 29);
  RETURN NULL;
END $$;
CREATE TRIGGER empresas_iniciar_prueba AFTER INSERT ON tt.empresas FOR EACH ROW EXECUTE FUNCTION tt.iniciar_prueba();
-- A las cuentas que ya existían, la prueba les empieza hoy.
INSERT INTO tt.suscripciones (empresa_id, prueba_hasta) SELECT id, (now() AT TIME ZONE zona_horaria)::date + 29 FROM tt.empresas;

-- Lo que la cuenta de la sesión paga el día 1 de p_mes: ese mes (o el año) por adelantado y lo que agregó en el anterior.
CREATE OR REPLACE FUNCTION tt.cobro_del_mes(p_mes date) RETURNS TABLE (concepto text, cantidad int, precio int, valor int)
LANGUAGE plpgsql STABLE AS $$
#variable_conflict use_column
DECLARE
  mes date := date_trunc('month', p_mes)::date;
  previo date := (date_trunc('month', p_mes) - interval '1 month')::date;
  dias_previo int := date_trunc('month', p_mes)::date - (date_trunc('month', p_mes) - interval '1 month')::date;
  e tt.empresas; ahora tt.precios; antes tt.precios;
  cobra_desde date;   -- primer día que no es gratis
  ano date;           -- comienzo del año pagado que cubre este mes
  ano_previo date;    -- y el que cubre el anterior
  faltan int;         -- meses hasta renovar, contando este
BEGIN
  SELECT * INTO e FROM tt.empresas WHERE id = tt.empresa_actual();
  IF NOT FOUND THEN RETURN; END IF;
  IF mes > (now() AT TIME ZONE e.zona_horaria)::date THEN
    RAISE EXCEPTION 'ese mes todavía no empieza' USING ERRCODE = 'TT422';
  END IF;
  SELECT prueba_hasta + 1 INTO cobra_desde FROM tt.suscripciones WHERE empresa_id = e.id;
  IF cobra_desde >= mes THEN RETURN; END IF;
  SELECT * INTO ahora FROM tt.precios WHERE desde <= mes ORDER BY desde DESC LIMIT 1;
  SELECT * INTO antes FROM tt.precios WHERE desde <= previo ORDER BY desde DESC LIMIT 1;

  IF e.plan = 'individual' THEN
    RETURN QUERY SELECT 'Plan individual, mes'::text, 1, ahora.individual, ahora.individual;
    IF cobra_desde >= previo THEN
      RETURN QUERY SELECT 'Plan individual, días del mes anterior'::text, mes - cobra_desde, antes.individual,
                          round(antes.individual::numeric * (mes - cobra_desde) / dias_previo)::int;
    END IF;
    RETURN;
  END IF;

  SELECT max(desde) INTO ano FROM tt.anos_pagados WHERE empresa_id = e.id AND desde <= mes AND desde + interval '12 months' > mes;
  SELECT max(desde) INTO ano_previo FROM tt.anos_pagados WHERE empresa_id = e.id AND desde <= previo AND desde + interval '12 months' > previo;
  faltan := 12 - (extract(year FROM age(mes, ano)) * 12 + extract(month FROM age(mes, ano)))::int;

  RETURN QUERY
  WITH dias AS (SELECT dia, CASE WHEN dia >= cobra_desde THEN con_motor ELSE 0 END AS motor,
                       CASE WHEN dia >= cobra_desde THEN remolques ELSE 0 END AS remolque
                FROM tt.vehiculos_por_dia(coalesce(ano_previo, previo) - 1, mes - 1)),
  -- Los cupos ya pagados al empezar el mes anterior: los del día 1, o los que se fueron sumando desde que empezó el año.
  base AS (SELECT max(motor) AS motor, max(remolque) AS remolque FROM dias WHERE dia < previo),
  -- Los cupos no bajan: suben el día en que hay más vehículos que cupos.
  cupos AS (SELECT dia, greatest(base.motor, max(dias.motor) OVER w) - base.motor AS motor,
                   greatest(base.remolque, max(dias.remolque) OVER w) - base.remolque AS remolque
            FROM dias, base WHERE dia >= previo WINDOW w AS (ORDER BY dia)),
  mas AS (SELECT sum(motor)::int AS dias_motor, sum(remolque)::int AS dias_remolque, max(motor) AS motor, max(remolque) AS remolque FROM cupos),
  cierre AS (SELECT motor, remolque FROM dias WHERE dia = mes - 1),
  -- El año cuesta 10 meses de 12, también para lo que se agrega.
  f AS (SELECT CASE WHEN ano_previo IS NULL THEN 1 ELSE 10 / 12.0 END AS antes)
  SELECT l.concepto, l.cantidad, l.precio, l.valor FROM cierre, mas, f, LATERAL (VALUES
    (1, ano IS NULL, 'Vehículos con motor, mes', cierre.motor, ahora.motor, cierre.motor * ahora.motor),
    (2, ano IS NULL, 'Remolques, mes', cierre.remolque, ahora.remolque, cierre.remolque * ahora.remolque),
    (1, ano = mes, 'Vehículos con motor, año', cierre.motor, ahora.motor * 10, cierre.motor * ahora.motor * 10),
    (2, ano = mes, 'Remolques, año', cierre.remolque, ahora.remolque * 10, cierre.remolque * ahora.remolque * 10),
    (3, ano < mes, 'Vehículos con motor agregados, hasta renovar', mas.motor, round(ahora.motor * 10 * faltan / 12.0)::int,
        round(mas.motor * ahora.motor * 10 * faltan / 12.0)::int),
    (4, ano < mes, 'Remolques agregados, hasta renovar', mas.remolque, round(ahora.remolque * 10 * faltan / 12.0)::int,
        round(mas.remolque * ahora.remolque * 10 * faltan / 12.0)::int),
    (5, true, 'Vehículos con motor, días del mes anterior', mas.dias_motor, round(antes.motor * f.antes)::int,
        round(antes.motor * f.antes * mas.dias_motor / dias_previo)::int),
    (6, true, 'Remolques, días del mes anterior', mas.dias_remolque, round(antes.remolque * f.antes)::int,
        round(antes.remolque * f.antes * mas.dias_remolque / dias_previo)::int)
  ) l(orden, va, concepto, cantidad, precio, valor)
  WHERE l.va AND l.cantidad > 0 ORDER BY l.orden;
END $$;

-- Deja fijos los cobros que falten hasta p_mes. Corre como dueña porque la aplicación no escribe en cobros.
CREATE FUNCTION tt.generar_cobros(p_mes date) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
  INSERT INTO tt.cobros (empresa_id, mes, valor, lineas)
  SELECT s.empresa_id, m::date, c.valor, c.lineas
  FROM tt.suscripciones s
  CROSS JOIN LATERAL generate_series(
    coalesce((SELECT max(mes) FROM tt.cobros WHERE empresa_id = s.empresa_id), date_trunc('month', s.prueba_hasta + 1)::date) + interval '1 month',
    date_trunc('month', p_mes)::timestamp, interval '1 month') m
  CROSS JOIN LATERAL (SELECT coalesce(sum(valor), 0)::int AS valor,
                             coalesce(jsonb_agg(to_jsonb(x) - 'orden' ORDER BY orden), '[]') AS lineas
                      FROM tt.cobro_del_mes(m::date) WITH ORDINALITY x(concepto, cantidad, precio, valor, orden)) c
  WHERE s.empresa_id = tt.empresa_actual()
  ON CONFLICT DO NOTHING
$$;

-- Cómo va la cuenta de la sesión. Los pagos cubren primero el cobro más viejo; cada uno se puede pagar hasta el día 10 de su mes.
-- p_hoy solo lo usan las pruebas.
CREATE FUNCTION tt.estado_cuenta(p_hoy date DEFAULT NULL)
RETURNS TABLE (estado text, prueba_hasta date, primer_cobro date, debe int, pagar_hasta date, ano_hasta date)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
DECLARE hoy date; s tt.suscripciones; pagado bigint; total bigint; atrasado date; hasta date;
BEGIN
  SELECT coalesce(p_hoy, (now() AT TIME ZONE e.zona_horaria)::date) INTO hoy FROM tt.empresas e WHERE e.id = tt.empresa_actual();
  SELECT * INTO s FROM tt.suscripciones WHERE empresa_id = tt.empresa_actual();
  IF NOT FOUND THEN RETURN; END IF;
  -- Casi siempre ya están: así una consulta no pide permiso para escribir.
  IF NOT EXISTS (SELECT 1 FROM tt.cobros WHERE empresa_id = s.empresa_id AND mes = date_trunc('month', hoy)::date) THEN
    PERFORM tt.generar_cobros(hoy);
  END IF;
  SELECT coalesce(sum(valor), 0) INTO pagado FROM tt.pagos WHERE empresa_id = s.empresa_id;
  SELECT max(acumulado), min(mes) FILTER (WHERE acumulado > pagado) INTO total, atrasado
  FROM (SELECT mes, sum(valor) OVER (ORDER BY mes) AS acumulado FROM tt.cobros WHERE empresa_id = s.empresa_id AND mes <= hoy) c;
  SELECT max(desde + interval '12 months')::date - 1 INTO hasta FROM tt.anos_pagados
  WHERE empresa_id = s.empresa_id AND desde <= hoy AND desde + interval '12 months' > hoy;
  RETURN QUERY SELECT
    CASE WHEN atrasado IS NOT NULL AND hoy > atrasado + 9 THEN 'limitada'
         WHEN atrasado IS NOT NULL THEN 'por_pagar'
         WHEN hoy <= s.prueba_hasta THEN 'prueba'
         ELSE 'al_dia' END,
    s.prueba_hasta, (date_trunc('month', s.prueba_hasta + 1) + interval '1 month')::date,
    greatest(coalesce(total, 0) - pagado, 0)::int, atrasado + 9, hasta;
END $$;

-- La API la llama antes de guardar trabajo nuevo.
CREATE FUNCTION tt.exigir_al_dia() RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT estado FROM tt.estado_cuenta()) = 'limitada' THEN
    RAISE EXCEPTION 'La cuenta tiene un pago pendiente. Puede ver y descargar todo; para registrar hay que ponerse al día.' USING ERRCODE = 'TT402';
  END IF;
END $$;

-- Lo que hace el dueño del proyecto. La cuenta se busca por su NIT o documento y queda fijada para el resto de la transacción.
CREATE FUNCTION tt.elegir_cuenta(p_documento text) RETURNS tt.empresas
LANGUAGE plpgsql AS $$
DECLARE e tt.empresas; n int;
BEGIN
  SELECT count(*) INTO n FROM tt.empresas WHERE p_documento IN (nit, documento);
  IF n <> 1 THEN RAISE EXCEPTION 'hay % cuentas con el NIT o documento %', n, p_documento USING ERRCODE = 'TT422'; END IF;
  SELECT * INTO e FROM tt.empresas WHERE p_documento IN (nit, documento);
  PERFORM set_config('app.empresa_id', e.id::text, true);
  RETURN e;
END $$;

CREATE FUNCTION tt.anotar_pago(p_documento text, p_valor int, p_medio text, p_referencia text, p_recibido date) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE e tt.empresas := tt.elegir_cuenta(p_documento); c record;
BEGIN
  IF p_recibido > (now() AT TIME ZONE e.zona_horaria)::date THEN RAISE EXCEPTION 'la fecha del pago no ha llegado' USING ERRCODE = 'TT422'; END IF;
  INSERT INTO tt.pagos (empresa_id, valor, medio, referencia, recibido_el) VALUES (e.id, p_valor, p_medio, trim(p_referencia), p_recibido);
  SELECT * INTO c FROM tt.estado_cuenta();
  RETURN format('%s: pago de $ %s anotado. Debe $ %s (%s)', e.nombre, p_valor, c.debe, c.estado);
END $$;

CREATE FUNCTION tt.pagar_por_ano(p_documento text, p_desde date) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE
  e tt.empresas := tt.elegir_cuenta(p_documento);
  este date := date_trunc('month', now() AT TIME ZONE e.zona_horaria)::date;
BEGIN
  IF e.plan <> 'empresa' THEN RAISE EXCEPTION 'el pago anual es para empresas' USING ERRCODE = 'TT422'; END IF;
  IF p_desde NOT IN (este, (este + interval '1 month')::date) THEN
    RAISE EXCEPTION 'el año empieza el día 1 de este mes o del siguiente' USING ERRCODE = 'TT422';
  END IF;
  IF p_desde <= (SELECT prueba_hasta + 1 FROM tt.suscripciones WHERE empresa_id = e.id) THEN
    RAISE EXCEPTION 'todavía está en la prueba gratis' USING ERRCODE = 'TT422';
  END IF;
  IF EXISTS (SELECT 1 FROM tt.anos_pagados WHERE empresa_id = e.id AND desde + interval '12 months' > p_desde) THEN
    RAISE EXCEPTION 'ya tiene un año que cubre esa fecha' USING ERRCODE = 'TT422';
  END IF;
  -- Si el mes ya se había cobrado, se reemplaza por el año, siempre que no lo hayan pagado.
  IF EXISTS (SELECT 1 FROM tt.cobros WHERE empresa_id = e.id AND mes = p_desde AND valor > 0) THEN
    IF (SELECT debe FROM tt.estado_cuenta()) = 0 THEN
      RAISE EXCEPTION 'ese mes ya está pagado; el año puede empezar el siguiente' USING ERRCODE = 'TT422';
    END IF;
  END IF;
  DELETE FROM tt.cobros WHERE empresa_id = e.id AND mes = p_desde;
  INSERT INTO tt.anos_pagados VALUES (e.id, p_desde);
  RETURN format('%s: paga por año desde el %s. Debe $ %s', e.nombre, p_desde, (SELECT debe FROM tt.estado_cuenta()));
END $$;
REVOKE ALL ON FUNCTION tt.elegir_cuenta(text), tt.anotar_pago(text, int, text, text, date), tt.pagar_por_ano(text, date) FROM PUBLIC, tt_app;

-- migrate:down
DROP FUNCTION tt.pagar_por_ano(text, date);
DROP FUNCTION tt.anotar_pago(text, int, text, text, date);
DROP FUNCTION tt.elegir_cuenta(text);
DROP FUNCTION tt.exigir_al_dia();
DROP FUNCTION tt.estado_cuenta(date);
DROP FUNCTION tt.generar_cobros(date);
CREATE OR REPLACE FUNCTION tt.cobro_del_mes(p_mes date) RETURNS TABLE (concepto text, cantidad int, precio int, valor int)
LANGUAGE plpgsql STABLE AS $$
#variable_conflict use_column
DECLARE
  mes date := date_trunc('month', p_mes)::date;
  previo date := (date_trunc('month', p_mes) - interval '1 month')::date;
  dias_previo int := date_trunc('month', p_mes)::date - (date_trunc('month', p_mes) - interval '1 month')::date;
  e tt.empresas; ahora tt.precios; antes tt.precios; creada date;
BEGIN
  SELECT * INTO e FROM tt.empresas WHERE id = tt.empresa_actual();
  IF NOT FOUND THEN RETURN; END IF;
  IF mes > (now() AT TIME ZONE e.zona_horaria)::date THEN
    RAISE EXCEPTION 'ese mes todavía no empieza' USING ERRCODE = 'TT422';
  END IF;
  SELECT * INTO ahora FROM tt.precios WHERE desde <= mes ORDER BY desde DESC LIMIT 1;
  SELECT * INTO antes FROM tt.precios WHERE desde <= previo ORDER BY desde DESC LIMIT 1;

  IF e.plan = 'individual' THEN
    creada := (e.creado_en AT TIME ZONE e.zona_horaria)::date;
    IF creada >= mes THEN RETURN; END IF;
    RETURN QUERY SELECT 'Plan individual, mes'::text, 1, ahora.individual, ahora.individual;
    IF creada >= previo THEN
      RETURN QUERY SELECT 'Plan individual, días del mes anterior'::text, mes - creada, antes.individual,
                          round(antes.individual::numeric * (mes - creada) / dias_previo)::int;
    END IF;
    RETURN;
  END IF;

  RETURN QUERY
  WITH dias AS (SELECT * FROM tt.vehiculos_por_dia(previo - 1, mes - 1)),
  -- Los cupos de un mes no bajan: empiezan en lo pagado el día 1 y suben el día en que hay más.
  cupos AS (SELECT dia, max(con_motor) OVER w AS motor, max(remolques) OVER w AS remolque,
                   first_value(con_motor) OVER w AS motor_pagado, first_value(remolques) OVER w AS remolque_pagado
            FROM dias WINDOW w AS (ORDER BY dia)),
  suma AS (SELECT sum(motor - motor_pagado)::int AS motor, sum(remolque - remolque_pagado)::int AS remolque FROM cupos),
  cierre AS (SELECT con_motor, remolques FROM dias WHERE dia = mes - 1)
  SELECT l.concepto, l.cantidad, l.precio, l.valor FROM cierre, suma, LATERAL (VALUES
    (1, 'Vehículos con motor, mes', con_motor, ahora.motor, con_motor * ahora.motor),
    (2, 'Remolques, mes', remolques, ahora.remolque, remolques * ahora.remolque),
    (3, 'Vehículos con motor, días del mes anterior', suma.motor, antes.motor, round(antes.motor::numeric * suma.motor / dias_previo)::int),
    (4, 'Remolques, días del mes anterior', suma.remolque, antes.remolque, round(antes.remolque::numeric * suma.remolque / dias_previo)::int)
  ) l(orden, concepto, cantidad, precio, valor)
  WHERE l.cantidad > 0 ORDER BY l.orden;
END $$;
DROP TRIGGER empresas_iniciar_prueba ON tt.empresas;
DROP FUNCTION tt.iniciar_prueba();
DROP TABLE tt.pagos;
DROP TABLE tt.cobros;
DROP TABLE tt.anos_pagados;
DROP TABLE tt.suscripciones;
