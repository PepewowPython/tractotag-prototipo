-- Datos FICTICIOS para desarrollo y para la semana S0. No hay cliente todavía, así que nada aquí
-- es de una empresa real: nombres, NIT, placas y personas son inventados.
-- Nunca correr en producción. Requiere 00_configuraciones.sql antes.
--
-- Dos empresas para poder probar el aislamiento (Row Level Security):
--   Transportes Demo S.A.S.   ...0001   2 tractos 3S2, 2 remolques, 3 usuarios
--   Carga de Prueba Ltda.     ...0002   1 tracto 3S2, 1 usuario
-- Todos los usuarios ficticios tienen la clave de desarrollo  tractotag-dev  (hash Argon2id abajo).

BEGIN;
SET LOCAL search_path = tt, public;

INSERT INTO empresas (id, nombre, nit) VALUES
  ('00000000-0000-7000-8000-000000000001', 'Transportes Demo S.A.S.', '900000001-0'),
  ('00000000-0000-7000-8000-000000000002', 'Carga de Prueba Ltda.',   '900000002-0')
ON CONFLICT (id) DO NOTHING;

INSERT INTO usuarios (id, empresa_id, nombre, correo, telefono, rol) VALUES
  ('00000000-0000-7000-8000-000000000101', '00000000-0000-7000-8000-000000000001', 'Jefa de Taller Demo', 'jefe@demo.tractotag.test',      NULL,          'jefe_taller'),
  ('00000000-0000-7000-8000-000000000102', '00000000-0000-7000-8000-000000000001', 'Técnico Demo',        'tecnico@demo.tractotag.test',   NULL,          'tecnico'),
  ('00000000-0000-7000-8000-000000000103', '00000000-0000-7000-8000-000000000001', 'Conductor Demo',      NULL,                            '3000000001',  'conductor'),
  ('00000000-0000-7000-8000-000000000201', '00000000-0000-7000-8000-000000000002', 'Jefe de Taller Prueba','jefe@prueba.tractotag.test',   NULL,          'jefe_taller'),
  ('00000000-0000-7000-8000-000000000104', '00000000-0000-7000-8000-000000000001', 'Administrador Demo',    'admin@demo.tractotag.test',     NULL,          'administrador')
ON CONFLICT (id) DO NOTHING;

-- Clave de desarrollo "tractotag-dev" (Argon2id, m=19456, t=2, p=1). Solo datos ficticios.
UPDATE usuarios SET hash_clave = '$argon2id$v=19$m=19456,t=2,p=1$nFteQ9E42/tElMZxiQhKDQ$KtWgaRLvhywClKC/UMrKjsD2lOU58roEpS/8+boGmnM'
WHERE id IN ('00000000-0000-7000-8000-000000000101', '00000000-0000-7000-8000-000000000102',
             '00000000-0000-7000-8000-000000000103', '00000000-0000-7000-8000-000000000201',
             '00000000-0000-7000-8000-000000000104')
  AND hash_clave IS NULL;

INSERT INTO vehiculos (id, empresa_id, tipo, placa, marca, modelo, anio, configuracion, creado_por) VALUES
  ('00000000-0000-7000-8000-000000001001', '00000000-0000-7000-8000-000000000001', 'tractocamion', 'TDM101', 'Marca A', 'Modelo X', 2019, '3S2', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000001002', '00000000-0000-7000-8000-000000000001', 'tractocamion', 'TDM102', 'Marca B', 'Modelo Y', 2021, '3S2', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000001003', '00000000-0000-7000-8000-000000000001', 'remolque',     'R90001', 'Remolques Z', 'Plancha', 2018, '3S2', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000001004', '00000000-0000-7000-8000-000000000001', 'remolque',     'R90002', 'Remolques Z', 'Furgón',  2020, '3S2', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000002001', '00000000-0000-7000-8000-000000000002', 'tractocamion', 'TPR201', 'Marca A', 'Modelo X', 2017, '3S2', '00000000-0000-7000-8000-000000000201')
ON CONFLICT (id) DO NOTHING;

DO $$ BEGIN
  PERFORM tt.instanciar_posiciones(id) FROM tt.vehiculos WHERE id IN (
    '00000000-0000-7000-8000-000000001001', '00000000-0000-7000-8000-000000001002',
    '00000000-0000-7000-8000-000000001003', '00000000-0000-7000-8000-000000001004',
    '00000000-0000-7000-8000-000000002001');
END $$;

-- El conductor ficticio maneja el TDM101
UPDATE vehiculos SET conductor_id = '00000000-0000-7000-8000-000000000103'
WHERE id = '00000000-0000-7000-8000-000000001001' AND conductor_id IS NULL;

-- Cada tracto con su remolque
INSERT INTO acoples (id, empresa_id, tracto_id, remolque_id, creado_por) VALUES
  ('00000000-0000-7000-8000-000000003001', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000001001', '00000000-0000-7000-8000-000000001003', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000003002', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000001002', '00000000-0000-7000-8000-000000001004', '00000000-0000-7000-8000-000000000101')
ON CONFLICT (id) DO NOTHING;

-- Kilometraje inicial (el trigger actualiza vehiculos.km_actual)
INSERT INTO lecturas_km (id, empresa_id, vehiculo_id, km, leido_en, creado_por) VALUES
  ('00000000-0000-7000-8000-000000004001', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000001001', 412300, now() - interval '1 day', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000004002', '00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000001002', 158900, now() - interval '1 day', '00000000-0000-7000-8000-000000000101'),
  ('00000000-0000-7000-8000-000000004003', '00000000-0000-7000-8000-000000000002', '00000000-0000-7000-8000-000000002001', 603150, now() - interval '1 day', '00000000-0000-7000-8000-000000000201')
ON CONFLICT (id) DO NOTHING;

-- Catálogo inicial de las dos empresas: el mismo que recibe quien se registra con plan individual.
DO $$ BEGIN
  PERFORM tt.catalogo_inicial(id) FROM tt.empresas
  WHERE id IN ('00000000-0000-7000-8000-000000000001', '00000000-0000-7000-8000-000000000002');
END $$;

-- Unas tareas para que el diagrama no salga todo verde: una vencida (rojo) y una próxima (amarillo)
-- en el tracto TDM101, y una inspección con observación (amarillo).
INSERT INTO tareas_programadas (id, empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km)
SELECT '00000000-0000-7000-8000-000000005001'::uuid, p.empresa_id, p.vehiculo_id, p.id, pt.id, 412200
FROM posiciones p JOIN plantillas_tarea pt ON pt.empresa_id = p.empresa_id AND pt.codigo = 'T-REQ-TUE'
WHERE p.vehiculo_id = '00000000-0000-7000-8000-000000001001' AND p.codigo = 'T1-I-LLA'
ON CONFLICT (id) DO NOTHING;

INSERT INTO tareas_programadas (id, empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km)
SELECT '00000000-0000-7000-8000-000000005002'::uuid, p.empresa_id, p.vehiculo_id, p.id, pt.id, 413000
FROM posiciones p JOIN plantillas_tarea pt ON pt.empresa_id = p.empresa_id AND pt.codigo = 'T-INS-BAL'
WHERE p.vehiculo_id = '00000000-0000-7000-8000-000000001001' AND p.codigo = 'T2-D-BAL'
ON CONFLICT (id) DO NOTHING;

INSERT INTO intervenciones (id, empresa_id, vehiculo_id, posicion_id, tipo, km, realizado_en, realizado_por,
                            resultado, observaciones)
SELECT '00000000-0000-7000-8000-000000006001'::uuid, p.empresa_id, p.vehiculo_id, p.id, 'inspeccion', 412300,
       now() - interval '1 day', '00000000-0000-7000-8000-000000000102', 'observacion', 'Desgaste irregular (dato ficticio)'
FROM posiciones p
WHERE p.vehiculo_id = '00000000-0000-7000-8000-000000001001' AND p.codigo = 'T3-I-LLA-EXT'
ON CONFLICT (id) DO NOTHING;

COMMIT;
