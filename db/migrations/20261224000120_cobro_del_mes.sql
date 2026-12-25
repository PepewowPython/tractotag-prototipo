-- migrate:up
-- Lo que cuesta al mes, en pesos y sin IVA (CAM-03). Subir un precio es agregar una fila: no cambia lo ya cobrado.
CREATE TABLE tt.precios (
  desde       date PRIMARY KEY CHECK (extract(day FROM desde) = 1),
  motor       int NOT NULL CHECK (motor >= 0),       -- empresa: cada vehículo con motor
  remolque    int NOT NULL CHECK (remolque >= 0),    -- empresa: cada remolque
  individual  int NOT NULL CHECK (individual >= 0)   -- plan individual completo
);
INSERT INTO tt.precios (desde, motor, remolque, individual) VALUES ('2020-01-01', 60000, 15000, 60000);

-- Lo que la cuenta de la sesión paga el día 1 de p_mes: ese mes por adelantado y los días de lo que agregó en el anterior.
CREATE FUNCTION tt.cobro_del_mes(p_mes date) RETURNS TABLE (concepto text, cantidad int, precio int, valor int)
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

-- La aplicación consulta los precios; los cambia el dueño del proyecto.
REVOKE ALL ON tt.precios FROM tt_app;
GRANT SELECT ON tt.precios TO tt_app;

-- migrate:down
DROP FUNCTION tt.cobro_del_mes(date);
DROP TABLE tt.precios;
