-- Flota FICTICIA para mostrar y probar la app con volumen:  make demo
-- Se suma a 10_flota_ficticia.sql, en la misma empresa (Transportes Demo). Las pruebas automáticas NO la usan: cuentan
-- con la flota mínima. Placas, personas, marcas y fechas son inventadas. Nunca correr en producción.
-- Se puede repetir: no duplica nada.

BEGIN;
SET LOCAL search_path = tt, public;

CREATE FUNCTION pg_temp.demo(n int) RETURNS uuid LANGUAGE sql IMMUTABLE AS
  $$ SELECT ('00000000-0000-7000-8001-' || lpad(n::text, 12, '0'))::uuid $$;
CREATE TEMP TABLE e ON COMMIT DROP AS SELECT '00000000-0000-7000-8000-000000000001'::uuid AS id,
  '00000000-0000-7000-8000-000000000101'::uuid AS jefe, '00000000-0000-7000-8000-000000000102'::uuid AS tecnico;

-- Personas. La clave es la misma de los demás usuarios ficticios (tractotag-dev).
INSERT INTO usuarios (id, empresa_id, nombre, correo, telefono, rol, hash_clave)
SELECT pg_temp.demo(x.n), e.id, x.nombre, x.correo, x.telefono, x.rol::rol_usuario, u.hash_clave
FROM e JOIN usuarios u ON u.id = e.jefe,
     (VALUES (101, 'Camila Rojas (ficticia)',  'camila@demo.tractotag.test', NULL,         'tecnico'),
             (102, 'Andrés Peña (ficticio)',   'andres@demo.tractotag.test', NULL,         'tecnico'),
             (103, 'Hernán Díaz (ficticio)',   NULL,                         '3000000011', 'conductor'),
             (104, 'Rosa Medina (ficticia)',   NULL,                         '3000000012', 'conductor'),
             (105, 'Óscar Niño (ficticio)',    NULL,                         '3000000013', 'conductor')) AS x(n, nombre, correo, telefono, rol)
ON CONFLICT (id) DO NOTHING;

-- n, tipo, placa, marca, modelo, año, km, conductor, tracto que lo lleva
CREATE TEMP TABLE flota ON COMMIT DROP AS
SELECT * FROM (VALUES
  (201, 'tractocamion', 'TFA210', 'Marca A', 'Modelo X', 2016, 845200, 103, NULL::int),
  (202, 'tractocamion', 'TFB318', 'Marca B', 'Modelo Y', 2019, 512640, 104, NULL),
  (203, 'tractocamion', 'TFC427', 'Marca C', 'Modelo Z', 2022, 231900, 105, NULL),
  (204, 'tractocamion', 'TFD536', 'Marca A', 'Modelo W', 2014, 990310, NULL, NULL),
  (205, 'tractocamion', 'TFE645', 'Marca B', 'Modelo Y', 2024,  68450, NULL, NULL),
  (206, 'tractocamion', 'TFF754', 'Marca C', 'Modelo V', 2018, 604770, NULL, NULL),
  (211, 'remolque', 'R91001', 'Remolques Z', 'Plancha',    2015, 640000, NULL, 201),
  (212, 'remolque', 'R91002', 'Remolques Z', 'Furgón',     2019, 401000, NULL, 202),
  (213, 'remolque', 'R91003', 'Remolques Q', 'Estacas',    2021, 198000, NULL, 203),
  (214, 'remolque', 'R91004', 'Remolques Q', 'Cisterna',   2017, 555000, NULL, 206),
  (215, 'remolque', 'R91005', 'Remolques Q', 'Portacontenedor', 2023, 90500, NULL, 204),
  (221, 'camion', 'CMA110', 'Marca D', 'Modelo L', 2021, 128400, NULL, NULL),
  (222, 'camion', 'CMB220', 'Marca E', 'Modelo M', 2017, 356900, NULL, NULL),
  (223, 'camion', 'CMC330', 'Marca D', 'Modelo F', 2020, 198700, NULL, NULL),
  (231, 'bus', 'BSA310', 'Marca F', 'Modelo R', 2020, 287300, NULL, NULL),
  (232, 'bus', 'BSB420', 'Marca G', 'Modelo S', 2023,  74100, NULL, NULL),
  (233, 'bus', 'BSC530', 'Marca F', 'Modelo T', 2019, 498200, NULL, NULL)
) AS x(n, tipo, placa, marca, modelo, anio, km, conductor, tracto);

-- Ejes, suspensión, frenos y combustible de los que no son 3S2 de ballesta (RF-27, RF-37). Va desde el registro: cambiarlo
-- después programaría las tareas nuevas antes de tener kilometraje, y saldrían vencidas por todo lo rodado.
CREATE TEMP TABLE equipo ON COMMIT DROP AS
SELECT * FROM (VALUES (202, '3S2', 'neumatica', 'aire', 'diesel'), (203, '3S2', 'neumatica', 'aire', 'diesel'),
  (205, '3S2', 'neumatica', 'aire', 'gas'), (213, '3S2', 'neumatica', 'aire', 'diesel'), (215, 'S3', 'ballesta', 'aire', 'diesel'), (223, 'C2', 'ballesta', 'aire', 'diesel'), (233, 'B3', 'neumatica', 'aire', 'diesel'),
  (221, 'C2S', 'ballesta', 'hidraulico', 'diesel'), (222, 'C3', 'ballesta', 'aire', 'diesel'),
  (231, 'B2', 'neumatica', 'aire', 'gas'), (232, 'B2S', 'ballesta', 'hidraulico', 'gasolina')) AS x(n, ejes, suspension, frenos, combustible);

INSERT INTO vehiculos (id, empresa_id, tipo, placa, marca, modelo, anio, configuracion, suspension, frenos, combustible, conductor_id, creado_por)
SELECT pg_temp.demo(f.n), e.id, f.tipo::tipo_unidad, f.placa, f.marca, f.modelo, f.anio, coalesce(q.ejes, '3S2'), coalesce(q.suspension, 'ballesta'),
       coalesce(q.frenos, 'aire'), coalesce(q.combustible, 'diesel'), pg_temp.demo(f.conductor), e.jefe
FROM flota f LEFT JOIN equipo q ON q.n = f.n CROSS JOIN e ON CONFLICT (id) DO NOTHING;

-- El cambio de aceite también vence por horas de motor, para mostrarlo (RF-13). El número es de ejemplo: cada empresa pone el suyo.
UPDATE plantillas_tarea t SET intervalo_horas = 500 FROM e WHERE t.empresa_id = e.id AND t.codigo = 'T-ACE-MOT' AND t.intervalo_horas IS NULL;

-- Un año de kilometrajes, uno por mes. El último es el de hoy.
-- Cinco llevan también las horas del motor (RF-35).
INSERT INTO lecturas_km (id, empresa_id, vehiculo_id, km, horas, leido_en, creado_por)
SELECT pg_temp.demo(f.n * 100 + m), e.id, pg_temp.demo(f.n), f.km - m * 7300,
       CASE WHEN f.n IN (201, 202, 203, 206, 233) THEN (f.km - m * 7300) / 48 END, now() - make_interval(months => m), e.jefe
FROM flota f, e, generate_series(11, 0, -1) m WHERE f.km - m * 7300 > 0 ON CONFLICT (id) DO NOTHING;

DO $$ DECLARE v uuid; BEGIN
  FOR v IN SELECT pg_temp.demo(n) FROM flota WHERE NOT EXISTS (SELECT 1 FROM tt.posiciones p WHERE p.vehiculo_id = pg_temp.demo(n)) LOOP
    PERFORM tt.instanciar_posiciones(v);
    PERFORM tt.programar_iniciales(v);
  END LOOP;
END $$;

INSERT INTO acoples (id, empresa_id, tracto_id, remolque_id, desde, creado_por)
SELECT pg_temp.demo(1000 + f.n), e.id, pg_temp.demo(f.tracto), pg_temp.demo(f.n), now() - interval '40 days', e.jefe
FROM flota f, e WHERE f.tracto IS NOT NULL ON CONFLICT (id) DO NOTHING;

-- Todas las llantas y ballestas tienen pieza, puesta hace unos meses. Marcas inventadas.
CREATE TEMP TABLE puestas ON COMMIT DROP AS
SELECT row_number() OVER (ORDER BY f.n, p.codigo)::int AS k, p.id AS posicion, p.tipo, f.km, f.n AS vehiculo, tp.id AS tipo_pieza
FROM flota f JOIN posiciones p ON p.vehiculo_id = pg_temp.demo(f.n) AND p.tipo IN ('LLA', 'BAL') AND f.n < 220
JOIN e ON true JOIN tipos_pieza tp ON tp.empresa_id = e.id AND tp.codigo = p.tipo;

INSERT INTO piezas (id, empresa_id, tipo_pieza_id, codigo, marca, referencia, costo_cop, fecha_compra, creado_por)
SELECT pg_temp.demo(50000 + k), e.id, tipo_pieza, CASE tipo WHEN 'LLA' THEN 'LL-' ELSE 'BA-' END || (1000 + k),
       (ARRAY['Marca Norte', 'Marca Sur', 'Marca Andes'])[1 + k % 3], CASE tipo WHEN 'LLA' THEN '295/80 R22.5' ELSE '10 hojas' END,
       CASE tipo WHEN 'LLA' THEN 1650000 + (k % 5) * 90000 ELSE 1200000 END, current_date - 120 - k % 90, e.jefe
FROM puestas, e ON CONFLICT (id) DO NOTHING;
INSERT INTO instalaciones (id, empresa_id, pieza_id, posicion_id, desde, km_desde)
SELECT pg_temp.demo(60000 + k), e.id, pg_temp.demo(50000 + k), posicion, now() - make_interval(days => 60 + k % 90), greatest(km - 14000 - (k % 90) * 240, 0)
FROM puestas, e WHERE NOT EXISTS (SELECT 1 FROM instalaciones i WHERE i.posicion_id = puestas.posicion AND i.hasta IS NULL)
ON CONFLICT (id) DO NOTHING;

-- Repuestos de motor, frenos y suspensión de aire. Precios inventados; a uno de cada nueve le falta, para que se note.
CREATE TEMP TABLE otros ON COMMIT DROP AS
SELECT row_number() OVER (ORDER BY f.n, p.codigo)::int AS k, p.id AS posicion, p.tipo, f.km, f.n AS vehiculo, tp.id AS tipo_pieza, x.precio
FROM flota f JOIN posiciones p ON p.vehiculo_id = pg_temp.demo(f.n) AND p.activo
JOIN (VALUES ('EMB', 4800000), ('TUR', 9200000), ('FIA', 145000), ('FIC', 120000), ('FIR', 310000), ('ALT', 2100000), ('ARR', 2900000),
             ('BAT', 1250000), ('BOL', 890000), ('AMO', 420000), ('BAN', 380000), ('CHI', 1600000)) AS x(tipo, precio) ON x.tipo = p.tipo
JOIN e ON true JOIN tipos_pieza tp ON tp.empresa_id = e.id AND tp.tipo_posicion = p.tipo;
INSERT INTO piezas (id, empresa_id, tipo_pieza_id, codigo, marca, referencia, costo_cop, fecha_compra, creado_por)
SELECT pg_temp.demo(51000 + k), e.id, tipo_pieza, tipo || '-' || (2000 + k), (ARRAY['Marca Norte', 'Marca Sur', 'Marca Andes'])[1 + k % 3], NULL,
       CASE WHEN k % 9 = 0 THEN NULL ELSE precio + (k % 4) * 15000 END, current_date - 100 - k % 60, e.jefe
FROM otros, e ON CONFLICT (id) DO NOTHING;
INSERT INTO instalaciones (id, empresa_id, pieza_id, posicion_id, desde, km_desde)
SELECT pg_temp.demo(61000 + k), e.id, pg_temp.demo(51000 + k), posicion, now() - make_interval(days => 40 + k % 80), greatest(km - 9000 - (k % 80) * 240, 0)
FROM otros, e WHERE NOT EXISTS (SELECT 1 FROM instalaciones i WHERE i.posicion_id = otros.posicion AND i.hasta IS NULL)
ON CONFLICT (id) DO NOTHING;

-- Llantas y ballestas que ya se gastaron, para comparar cuánto dura cada marca.
INSERT INTO piezas (id, empresa_id, tipo_pieza_id, codigo, marca, costo_cop, creado_por)
SELECT pg_temp.demo(52000 + k), e.id, tipo_pieza, 'RET-' || (1000 + k), (ARRAY['Marca Norte', 'Marca Sur', 'Marca Andes'])[1 + k % 3],
       CASE tipo WHEN 'LLA' THEN 1600000 + (k % 3) * 110000 ELSE 1150000 END, e.jefe
FROM puestas, e WHERE k % 4 = 0 AND vehiculo <> 205 ON CONFLICT (id) DO NOTHING;
INSERT INTO instalaciones (id, empresa_id, pieza_id, posicion_id, desde, km_desde, hasta, km_hasta, motivo_retiro)
SELECT pg_temp.demo(62000 + k), e.id, pg_temp.demo(52000 + k), posicion, now() - make_interval(days => 330 + k % 30),
       km - 120000, now() - make_interval(days => 152), km - 120000 + 52000 + (k % 3) * 9000 + (k % 7) * 1100, 'Desgaste'
FROM puestas, e WHERE k % 4 = 0 AND vehiculo <> 205 AND km > 130000 ON CONFLICT (id) DO NOTHING;
-- Repuestos en bodega, para probar el cambio de pieza.
INSERT INTO piezas (id, empresa_id, tipo_pieza_id, codigo, marca, referencia, costo_cop, fecha_compra, creado_por)
SELECT pg_temp.demo(59000 + k), e.id, tp.id, 'LL-90' || lpad(k::text, 2, '0'), 'Marca Andes', '295/80 R22.5', 1800000, current_date - 10, e.jefe
FROM e JOIN tipos_pieza tp ON tp.empresa_id = e.id AND tp.codigo = 'LLA', generate_series(1, 8) k ON CONFLICT (id) DO NOTHING;

-- Algo vencido y algo próximo. Las demás tareas quedan al día. vehículo, posición, plantilla, km que faltan, técnico
INSERT INTO tareas_programadas (id, empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, asignada_a)
SELECT pg_temp.demo(70000 + x.k), e.id, pg_temp.demo(x.v), p.id, pt.id, f.km + x.falta, pg_temp.demo(x.tecnico)
FROM (VALUES (1, 201, 'T2-I-LLA-EXT', 'T-REQ-TUE',  -140, 101),
             (2, 201, 'T3-D-BAL-GRA', 'T-REQ-GRA',   120, NULL::int),
             (3, 202, 'T1-D-LLA',     'T-REQ-TUE',    15, 102),
             (4, 204, 'T1-I-LLA',     'T-REQ-TUE',  -320, NULL),
             (5, 204, 'T3-I-BAL-GRA', 'T-REQ-GRA',  -900, 101),
             (6, 206, 'T2-D-LLA-INT', 'T-REQ-TUE',    10, NULL),
             (7, 211, 'R1-I-LLA-EXT', 'T-REQ-TUE',   -60, 102),
             (8, 214, 'R2-D-BAL-GRA', 'T-REQ-GRA',   100, NULL),
             (9, 222, 'T2-I-LLA-EXT', 'T-REQ-LIG',   -45, 101),
             (10, 231, 'T-PUE',       'T-REV-PUE',  -600, NULL),
             (11, 221, 'T-HID',       'T-LIQ-FRE',   900, NULL)) AS x(k, v, posicion, plantilla, falta, tecnico)
JOIN e ON true JOIN flota f ON f.n = x.v
JOIN posiciones p ON p.vehiculo_id = pg_temp.demo(x.v) AND p.codigo = x.posicion
JOIN plantillas_tarea pt ON pt.empresa_id = e.id AND pt.codigo = x.plantilla
ON CONFLICT (id) DO NOTHING;
-- Dos cambios de aceite: uno pasado de kilómetros y otro cerca.
UPDATE tareas_programadas t SET vence_km = f.km + x.falta
FROM (VALUES (204, -1200), (206, 1800)) AS x(v, falta) JOIN flota f ON f.n = x.v, plantillas_tarea pt
WHERE t.vehiculo_id = pg_temp.demo(x.v) AND pt.id = t.plantilla_id AND pt.codigo = 'T-ACE-MOT' AND t.estado = 'pendiente' AND t.vence_km > f.km + 5000;

-- Trabajos de los últimos meses, para que las piezas y el reporte tengan historial.
INSERT INTO intervenciones (id, empresa_id, vehiculo_id, posicion_id, tipo, km, realizado_en, realizado_por, resultado, observaciones)
SELECT pg_temp.demo(80000 + pu.k), e.id, pg_temp.demo(pu.vehiculo), pu.posicion, 'inspeccion', greatest(pu.km - (pu.k % 6) * 2100, 0),
       now() - make_interval(days => 3 + (pu.k % 6) * 9), CASE pu.k % 2 WHEN 0 THEN e.tecnico ELSE pg_temp.demo(101) END,
       (CASE WHEN pu.k % 37 = 0 THEN 'observacion' ELSE 'aprobado' END)::resultado_insp,
       CASE WHEN pu.k % 37 = 0 THEN 'Desgaste disparejo, revisar alineación' END
FROM puestas pu, e WHERE pu.k % 2 = 0 OR pu.k % 37 = 0 ON CONFLICT (id) DO NOTHING;

INSERT INTO novedades (id, empresa_id, vehiculo_id, descripcion, km, reportado_en, reportado_por)
SELECT pg_temp.demo(90000 + x.k), e.id, pg_temp.demo(x.v), x.descripcion, f.km, now() - make_interval(hours => x.horas), pg_temp.demo(x.quien)
FROM (VALUES (1, 201, 'Suspensión: suena la trasera derecha al pasar policías acostados', 20, 103),
             (2, 202, 'Luces: stop izquierdo intermitente', 50, 104),
             (3, 203, 'Frenos: pierde aire cuando está parqueado', 5, 105),
             (4, 202, 'Luz del tablero: Revisar motor (ámbar). SPN 110 FMI 16, Temperatura del refrigerante: por encima de lo normal, nivel moderado', 3, 104)) AS x(k, v, descripcion, horas, quien)
JOIN e ON true JOIN flota f ON f.n = x.v ON CONFLICT (id) DO NOTHING;

COMMIT;
