-- Pruebas de los permisos que da la migración 20261129000002_rol_aplicacion.
-- Corre en su propia base recién migrada con dbmate: db/pruebas.sql concede permisos de más a
-- tt_app para probar los triggers, así que no pueden compartir base.
-- Uso:  psql -v ON_ERROR_STOP=1 -v plantilla="$(cat plantillas/3s2.json)" -f db/pruebas-permisos.sql

SET search_path = tt, public;

INSERT INTO configuraciones (codigo, nombre, plantilla)
VALUES ('3S2', 'Tractocamión de 3 ejes con semirremolque de 2 ejes', :'plantilla'::jsonb);
INSERT INTO empresas (id, nombre) VALUES ('00000000-0000-7000-8000-000000000009', 'Permisos S.A.S.');
INSERT INTO usuarios (id, empresa_id, nombre, correo, rol) VALUES
  ('00000000-0000-7000-8000-0000000000a9', '00000000-0000-7000-8000-000000000009', 'Jefe', 'jefe@permisos.co', 'jefe_taller');
INSERT INTO vehiculos (id, empresa_id, tipo, placa, configuracion, km_actual) VALUES
  ('00000000-0000-7000-8000-0000000000c9', '00000000-0000-7000-8000-000000000009', 'tractocamion', 'PER001', '3S2', 1000);

SET ROLE tt_app;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000009', false);
SELECT set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a9', false);

DO $$
DECLARE iid uuid := '00000000-0000-7000-8000-0000000001a9';
BEGIN
  -- La app puede crear las posiciones y registrar hechos con solo los permisos de la migración.
  IF tt.instanciar_posiciones('00000000-0000-7000-8000-0000000000c9') <> 77 THEN
    RAISE EXCEPTION 'PERMISOS: el tracto 3S2 debería tener 77 posiciones';
  END IF;
  INSERT INTO tt.intervenciones (id, empresa_id, vehiculo_id, tipo, km, realizado_en, realizado_por, resultado)
  VALUES (iid, '00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9',
          'inspeccion', 1000, now(), '00000000-0000-7000-8000-0000000000a9', 'aprobado');
  INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, leido_en)
  VALUES ('00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9', 1200, now());
  IF (SELECT km_actual FROM tt.vehiculos WHERE id = '00000000-0000-7000-8000-0000000000c9') <> 1200 THEN
    RAISE EXCEPTION 'PERMISOS: la lectura de km no actualizó el vehículo';
  END IF;
  IF (SELECT count(*) FROM tt.bitacora) = 0 THEN
    RAISE EXCEPTION 'PERMISOS: la bitácora no se llenó';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM tt.estado_posiciones) THEN
    RAISE EXCEPTION 'PERMISOS: tt_app no ve el estado de las posiciones';
  END IF;

  -- Sin DELETE sobre hechos, ni siquiera llega al trigger.
  BEGIN
    DELETE FROM tt.intervenciones WHERE id = iid;
    RAISE EXCEPTION 'PERMISOS: tt_app pudo borrar una intervención';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- El catálogo global de configuraciones es de solo lectura.
  BEGIN
    UPDATE tt.configuraciones SET nombre = 'x' WHERE codigo = '3S2';
    RAISE EXCEPTION 'PERMISOS: tt_app pudo modificar configuraciones';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Lo que se cobra lo anota la base, y la app solo lo lee (RF-43).
  IF (SELECT count(*) FROM tt.periodos_vehiculo WHERE hasta IS NULL) <> 1 THEN RAISE EXCEPTION 'PERMISOS: el vehículo no quedó contado'; END IF;
  UPDATE tt.vehiculos SET activo = false WHERE id = '00000000-0000-7000-8000-0000000000c9';
  UPDATE tt.vehiculos SET activo = true WHERE id = '00000000-0000-7000-8000-0000000000c9';
  IF (SELECT count(*) FROM tt.periodos_vehiculo) <> 2 THEN RAISE EXCEPTION 'PERMISOS: la app no pudo dar de baja y reactivar'; END IF;
  BEGIN
    UPDATE tt.periodos_vehiculo SET hasta = now();
    RAISE EXCEPTION 'PERMISOS: tt_app cambió lo que se cobra';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO tt.periodos_vehiculo (empresa_id, vehiculo_id, desde) VALUES ('00000000-0000-7000-8000-000000000009', '00000000-0000-7000-8000-0000000000c9', now());
    RAISE EXCEPTION 'PERMISOS: tt_app agregó un período';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Los códigos de correo solo pasan por sus funciones (RF-46).
  BEGIN
    PERFORM 1 FROM tt.codigos_correo;
    RAISE EXCEPTION 'PERMISOS: tt_app pudo leer los códigos de correo';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF tt.pedir_codigo('a', 'registro', '{NULL}', '{uno}') <> 0 THEN RAISE EXCEPTION 'CORREO: no aceptó el primer pedido'; END IF;
  IF tt.pedir_codigo('a', 'registro', '{NULL}', '{dos}') NOT BETWEEN 1 AND 60 THEN RAISE EXCEPTION 'CORREO: dejó pedir dos seguidos'; END IF;
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('a', 'clave', 'uno')) OR EXISTS (SELECT 1 FROM tt.probar_codigo('b', 'registro', 'uno')) THEN
    RAISE EXCEPTION 'CORREO: un código sirvió para otro motivo u otro correo';
  END IF;
  IF NOT tt.gastar_codigo((SELECT id FROM tt.probar_codigo('a', 'registro', 'uno'))) THEN RAISE EXCEPTION 'CORREO: el código no sirvió'; END IF;
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('a', 'registro', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió dos veces'; END IF;
  PERFORM tt.pedir_codigo('c', 'registro', '{NULL}', '{uno}');
  PERFORM tt.probar_codigo('c', 'registro', 'mal') FROM generate_series(1, 5);
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('c', 'registro', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió después de 5 fallos'; END IF;
  PERFORM tt.pedir_codigo('d', 'registro', '{NULL}', '{NULL}');
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('d', 'registro', NULL)) THEN RAISE EXCEPTION 'CORREO: sirvió uno vacío'; END IF;

  -- La bitácora no se edita.
  BEGIN
    UPDATE tt.bitacora SET operacion = 'x';
    RAISE EXCEPTION 'PERMISOS: tt_app pudo editar la bitácora';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

RESET ROLE;

-- Vencimiento y límites de los códigos: mover la hora solo lo puede el dueño de la base.
DO $$
DECLARE atras interval;
BEGIN
  PERFORM tt.pedir_codigo('v', 'clave', '{NULL}', '{uno}');
  UPDATE tt.codigos_correo SET creado_en = now() - interval '14 minutes' WHERE correo = 'v';
  IF NOT EXISTS (SELECT 1 FROM tt.probar_codigo('v', 'clave', 'uno')) THEN RAISE EXCEPTION 'CORREO: venció antes de tiempo'; END IF;
  UPDATE tt.codigos_correo SET creado_en = now() - interval '16 minutes' WHERE correo = 'v';
  IF EXISTS (SELECT 1 FROM tt.probar_codigo('v', 'clave', 'uno')) THEN RAISE EXCEPTION 'CORREO: sirvió vencido'; END IF;
  -- Con 4 más en la hora ya son 5.
  FOREACH atras IN ARRAY ARRAY['12 minutes', '9 minutes', '6 minutes', '3 minutes']::interval[] LOOP
    IF tt.pedir_codigo('v', 'clave', '{NULL}', '{x}') <> 0 THEN RAISE EXCEPTION 'CORREO: frenó antes de 5'; END IF;
    UPDATE tt.codigos_correo SET creado_en = now() - atras WHERE correo = 'v' AND creado_en = now();
  END LOOP;
  IF tt.pedir_codigo('v', 'clave', '{NULL}', '{x}') NOT BETWEEN 2600 AND 2641 THEN RAISE EXCEPTION 'CORREO: dejó pasar 5 por hora'; END IF;
  INSERT INTO tt.codigos_correo (pedido, correo, motivo, creado_en)
  SELECT tt.uuid_v7(), 'w', 'clave', now() - make_interval(hours => 2 * n) FROM generate_series(1, 10) n;
  IF tt.pedir_codigo('w', 'clave', '{NULL}', '{x}') < 3000 THEN RAISE EXCEPTION 'CORREO: dejó pasar 10 al día'; END IF;
  UPDATE tt.codigos_correo SET creado_en = now() - interval '25 hours' WHERE correo = 'w';
  PERFORM tt.pedir_codigo('otro', 'clave', '{NULL}', '{x}');
  IF EXISTS (SELECT 1 FROM tt.codigos_correo WHERE correo = 'w') THEN RAISE EXCEPTION 'CORREO: no se borraron solos'; END IF;
END $$;

-- Mecánico externo por trabajo (CAM-30): ve solo su vehículo, no sincroniza, y su acceso vence con el trabajo.
SET ROLE tt_app;
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000009', false),
       set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a9', false), set_config('app.rol', 'jefe_taller', false);
CREATE TEMP TABLE externo_prueba (trabajo uuid, usuario uuid);

DO $$
DECLARE
  veh uuid := '00000000-0000-7000-8000-0000000000c9';
  jefe text := '00000000-0000-7000-8000-0000000000a9';
  emp text := '00000000-0000-7000-8000-000000000009';
  t uuid; u uuid; a record; n int; estado_ text;
  f1 uuid := '00000000-0000-7000-8000-0000000003a9';
  c1 uuid := '00000000-0000-7000-8000-0000000004a9';
  c2 uuid := '00000000-0000-7000-8000-0000000004b9';
BEGIN
  t := tt.crear_trabajo_externo(veh, 'Revisar caja, se salen los cambios', 'Taller Caja Fuerte', '3001234567', 3, 'huella-uno');

  -- Solo el jefe de taller o el administrador lo llaman.
  PERFORM set_config('app.rol', 'tecnico', true);
  BEGIN
    PERFORM tt.crear_trabajo_externo(veh, 'Otra cosa', 'Otro', '3007654321', 3, 'huella-tecnico');
    RAISE EXCEPTION 'EXTERNO: un técnico llamó a un externo';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT403' THEN RAISE; END IF;
  END;

  -- El código sirve una sola vez y crea su usuario.
  SELECT * INTO a FROM tt.activar_trabajo_externo('huella-uno');
  IF a.usuario_id IS NULL THEN RAISE EXCEPTION 'EXTERNO: el código no sirvió'; END IF;
  u := a.usuario_id;
  IF EXISTS (SELECT 1 FROM tt.activar_trabajo_externo('huella-uno')) THEN RAISE EXCEPTION 'EXTERNO: el código sirvió dos veces'; END IF;
  IF EXISTS (SELECT 1 FROM tt.activar_trabajo_externo('huella-que-no-existe')) THEN RAISE EXCEPTION 'EXTERNO: sirvió un código inventado'; END IF;
  IF a.vence_en NOT BETWEEN now() + interval '71 hours' AND now() + interval '73 hours' THEN
    RAISE EXCEPTION 'EXTERNO: debería vencer a los tres días';
  END IF;
  INSERT INTO externo_prueba VALUES (t, u);

  -- Como el externo: no sincroniza ni escribe por sincronización.
  PERFORM set_config('app.empresa_id', emp, true), set_config('app.usuario_id', u::text, true), set_config('app.rol', 'externo', true);
  BEGIN
    PERFORM tt.sync_pull(0, 100);
    RAISE EXCEPTION 'EXTERNO: recibió la sincronización';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT403' THEN RAISE; END IF;
  END;
  IF tt.sync_regla('fotos', 'insert', 'externo') IS NULL OR tt.sync_regla('lecturas_km', 'insert', 'externo') IS NULL
     OR tt.sync_regla('novedades', 'insert', 'externo') IS NULL THEN
    RAISE EXCEPTION 'EXTERNO: sync_regla le deja escribir';
  END IF;
  IF ARRAY(SELECT tt.vehiculos_de_externo(u)) <> ARRAY[veh] THEN RAISE EXCEPTION 'EXTERNO: no ve su vehículo'; END IF;
  IF (tt.trabajo_de_externo()).id <> t THEN RAISE EXCEPTION 'EXTERNO: no encuentra su trabajo'; END IF;

  -- Manda su cotización con una foto y una novedad.
  IF tt.foto_externa(f1) NOT LIKE emp || '/externos/' || t || '/%.jpg' THEN RAISE EXCEPTION 'EXTERNO: ruta de foto rara'; END IF;
  BEGIN
    PERFORM tt.enviar_cotizacion(c1, 200000, 350000, 'Sincronizador de tercera', 2, ARRAY['Se sale la tercera'], ARRAY[f1]);
    RAISE EXCEPTION 'EXTERNO: aceptó una foto sin subir';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT409' THEN RAISE; END IF;
  END;
  UPDATE tt.fotos_externas SET subida = true, bytes = 1000 WHERE id = f1; -- lo hace la API al recibir el archivo
  PERFORM tt.enviar_cotizacion(c1, 200000, 350000, 'Sincronizador de tercera', 2, ARRAY['Se sale la tercera', '  '], ARRAY[f1]);
  PERFORM tt.enviar_cotizacion(c1, 200000, 350000, 'Sincronizador de tercera', 2, ARRAY['Se sale la tercera'], ARRAY[f1]); -- repetido
  SELECT count(*) INTO n FROM tt.novedades WHERE reportado_por = u AND vehiculo_id = veh AND descripcion = 'Se sale la tercera';
  IF n <> 1 THEN RAISE EXCEPTION 'EXTERNO: la novedad quedó % veces', n; END IF;
  IF (SELECT cotizacion_id FROM tt.fotos_externas WHERE id = f1) IS DISTINCT FROM c1 THEN RAISE EXCEPTION 'EXTERNO: la foto no quedó con la cotización'; END IF;
  BEGIN
    PERFORM tt.decidir_cotizacion(c1, true, NULL);
    RAISE EXCEPTION 'EXTERNO: el mecánico aprobó su propia cotización';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT403' THEN RAISE; END IF;
  END;

  -- El jefe la rechaza con motivo; el mecánico manda otra y el jefe la aprueba.
  PERFORM set_config('app.usuario_id', jefe, true), set_config('app.rol', 'jefe_taller', true);
  BEGIN
    PERFORM tt.decidir_cotizacion(c1, false, ' ');
    RAISE EXCEPTION 'EXTERNO: rechazó sin motivo';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT400' THEN RAISE; END IF;
  END;
  PERFORM tt.decidir_cotizacion(c1, false, 'La mano de obra está alta');
  BEGIN
    PERFORM tt.decidir_cotizacion(c1, true, NULL);
    RAISE EXCEPTION 'EXTERNO: se decidió dos veces';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT409' THEN RAISE; END IF;
  END;
  PERFORM set_config('app.usuario_id', u::text, true), set_config('app.rol', 'externo', true);
  PERFORM tt.enviar_cotizacion(c2, 150000, 350000, NULL, NULL, NULL, NULL);
  PERFORM tt.avisar_externo_termino();
  PERFORM set_config('app.usuario_id', jefe, true), set_config('app.rol', 'jefe_taller', true);
  PERFORM tt.decidir_cotizacion(c2, true, NULL);
  SELECT string_agg(estado, ',' ORDER BY id) INTO estado_ FROM tt.cotizaciones_externas WHERE trabajo_id = t;
  IF estado_ <> 'rechazada,aprobada' THEN RAISE EXCEPTION 'EXTERNO: estados %', estado_; END IF;

  -- Un código vencido no sirve.
  PERFORM tt.crear_trabajo_externo(veh, 'Aire acondicionado', 'Frío Total', '+573001112233', 1, 'huella-dos');

  -- Tope de 20 trabajos abiertos.
  SELECT count(*) INTO n FROM tt.trabajos_externos WHERE estado IN ('invitado', 'activo');
  FOR i IN n + 1 .. 20 LOOP
    PERFORM tt.crear_trabajo_externo(veh, 'Relleno ' || i, 'Taller ' || i, '30000000' || lpad(i::text, 2, '0'), 1, 'huella-r' || i);
  END LOOP;
  BEGIN
    PERFORM tt.crear_trabajo_externo(veh, 'Uno de más', 'Taller 21', '3000000021', 1, 'huella-21');
    RAISE EXCEPTION 'EXTERNO: dejó abrir 21 trabajos';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT422' THEN RAISE; END IF;
  END;
  -- Quitar una invitación la deja sin código.
  PERFORM tt.terminar_trabajo_externo((SELECT id FROM tt.trabajos_externos WHERE codigo_huella = 'huella-r20'), NULL);
  IF EXISTS (SELECT 1 FROM tt.activar_trabajo_externo('huella-r20')) THEN RAISE EXCEPTION 'EXTERNO: sirvió el código de una invitación quitada'; END IF;
END $$;

RESET ROLE;

-- Vencimiento: mover la hora solo lo puede el dueño de la base.
UPDATE tt.trabajos_externos SET codigo_vence_en = now() - interval '1 second' WHERE codigo_huella = 'huella-dos';
UPDATE tt.trabajos_externos SET vence_en = now() - interval '1 second', activado_en = now() - interval '3 days'
WHERE id = (SELECT trabajo FROM externo_prueba);
INSERT INTO tt.dispositivos (id, empresa_id, usuario_id) SELECT '00000000-0000-7000-8000-0000000005a9', '00000000-0000-7000-8000-000000000009', usuario FROM externo_prueba;
INSERT INTO tt.refresh_tokens (id, empresa_id, usuario_id, dispositivo_id, familia, vence_en)
SELECT gen_random_uuid(), '00000000-0000-7000-8000-000000000009', usuario, '00000000-0000-7000-8000-0000000005a9', gen_random_uuid(), now() + interval '1 day'
FROM externo_prueba;

SET ROLE tt_app;
DO $$
DECLARE t uuid := (SELECT trabajo FROM externo_prueba); u uuid := (SELECT usuario FROM externo_prueba);
BEGIN
  IF EXISTS (SELECT 1 FROM tt.activar_trabajo_externo('huella-dos')) THEN RAISE EXCEPTION 'EXTERNO: sirvió un código vencido'; END IF;
  PERFORM set_config('app.usuario_id', u::text, true), set_config('app.rol', 'externo', true);
  IF EXISTS (SELECT tt.vehiculos_de_externo(u)) THEN RAISE EXCEPTION 'EXTERNO: ve el vehículo con el trabajo vencido'; END IF;
  BEGIN
    PERFORM tt.trabajo_de_externo();
    RAISE EXCEPTION 'EXTERNO: trabaja con el trabajo vencido';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT401' THEN RAISE; END IF;
  END;
  -- El jefe lo alarga y vuelve a servir; al terminarlo se apaga el usuario y se cierran sus sesiones.
  PERFORM set_config('app.usuario_id', '00000000-0000-7000-8000-0000000000a9', true), set_config('app.rol', 'jefe_taller', true);
  IF tt.alargar_trabajo_externo(t, 2) < now() + interval '47 hours' THEN RAISE EXCEPTION 'EXTERNO: no se alargó'; END IF;
  IF NOT EXISTS (SELECT tt.vehiculos_de_externo(u)) THEN RAISE EXCEPTION 'EXTERNO: alargado no ve su vehículo'; END IF;
  PERFORM tt.terminar_trabajo_externo(t, 'Listo');
  IF (SELECT activo FROM tt.usuarios WHERE id = u) THEN RAISE EXCEPTION 'EXTERNO: el usuario siguió activo'; END IF;
  IF EXISTS (SELECT 1 FROM tt.refresh_tokens WHERE usuario_id = u AND revocado_en IS NULL) THEN RAISE EXCEPTION 'EXTERNO: quedó una sesión abierta'; END IF;
  IF EXISTS (SELECT tt.vehiculos_de_externo(u)) THEN RAISE EXCEPTION 'EXTERNO: terminado ve su vehículo'; END IF;
  BEGIN
    PERFORM tt.alargar_trabajo_externo(t, 2);
    RAISE EXCEPTION 'EXTERNO: se alargó un trabajo terminado';
  EXCEPTION WHEN OTHERS THEN IF SQLSTATE <> 'TT409' THEN RAISE; END IF;
  END;
END $$;
RESET ROLE;

SELECT 'PERMISOS OK' AS resultado;
