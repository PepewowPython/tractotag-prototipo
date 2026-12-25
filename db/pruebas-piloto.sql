-- Pruebas de las consultas del piloto (db/consultas): se envían registros como los envía un celular y se compara lo que cuentan.
-- Uso: desde la raíz del repositorio, con la base migrada y las semillas:  psql -v ON_ERROR_STOP=1 -f db/pruebas-piloto.sql
-- No deja datos: todo se deshace al final.

\set tiempo `cat db/consultas/tiempo-de-registro.sql`
\set errores `cat db/consultas/errores-de-sincronizacion.sql`

BEGIN;
INSERT INTO tt.empresas (id, nombre) VALUES ('00000000-0000-7000-8009-000000000001', 'Taller del piloto');
INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol, hash_clave)
VALUES ('00000000-0000-7000-8009-000000000101', '00000000-0000-7000-8009-000000000001', 'Jefa del piloto', 'piloto@demo.tractotag.test', 'jefe_taller', 'x');
INSERT INTO tt.dispositivos (id, empresa_id, usuario_id)
VALUES ('00000000-0000-7000-8009-00000000d001', '00000000-0000-7000-8009-000000000001', '00000000-0000-7000-8009-000000000101');
INSERT INTO tt.vehiculos (id, empresa_id, tipo, placa, configuracion)
VALUES ('00000000-0000-7000-8009-000000001001', '00000000-0000-7000-8009-000000000001', 'tractocamion', 'PIL001', '3S2');
SELECT tt.instanciar_posiciones('00000000-0000-7000-8009-000000001001') > 0 AS con_posiciones;
SELECT tt.catalogo_inicial('00000000-0000-7000-8009-000000000001');

SELECT set_config('app.empresa_id', '00000000-0000-7000-8009-000000000001', true),
       set_config('app.usuario_id', '00000000-0000-7000-8009-000000000101', true),
       set_config('app.rol', 'jefe_taller', true);
SET LOCAL ROLE tt_app;
DO $$
DECLARE
  veh uuid := '00000000-0000-7000-8009-000000001001';
  yo uuid := '00000000-0000-7000-8009-000000000101';
  pos uuid; cambios jsonb; r jsonb; lote jsonb; fila jsonb;
BEGIN
  SELECT id INTO pos FROM tt.posiciones WHERE vehiculo_id = veh AND codigo = 'T2-I-LLA-EXT';
  -- Intervenciones de 60, 120 y 240 segundos, una sin medir (app anterior) y una con un tiempo imposible.
  SELECT jsonb_agg(jsonb_build_object('tabla', 'intervenciones', 'operacion', 'insert', 'id', tt.uuid_v7(), 'hecho_en', now(),
           'datos', jsonb_strip_nulls(jsonb_build_object('vehiculo_id', veh, 'tipo', 'inspeccion', 'km', 100, 'realizado_en', now(),
             'realizado_por', yo, 'resultado', 'aprobado', 'segundos_registro', s))))
    INTO cambios FROM unnest(ARRAY[60, 120, 240, NULL, -1]) s;
  cambios := cambios
    || jsonb_build_object('tabla', 'novedades', 'operacion', 'insert', 'id', tt.uuid_v7(), 'hecho_en', now(),
         'datos', jsonb_build_object('vehiculo_id', veh, 'descripcion', 'x', 'reportado_en', now(), 'reportado_por', yo, 'segundos_registro', 30))
    -- El segundo kilometraje es menor que el vigente.
    || jsonb_build_object('tabla', 'lecturas_km', 'operacion', 'insert', 'id', tt.uuid_v7(), 'hecho_en', now(),
         'datos', jsonb_build_object('vehiculo_id', veh, 'km', 500, 'leido_en', now()))
    || jsonb_build_object('tabla', 'lecturas_km', 'operacion', 'insert', 'id', tt.uuid_v7(), 'hecho_en', now(),
         'datos', jsonb_build_object('vehiculo_id', veh, 'km', 400, 'leido_en', now()))
    -- Dos llantas en la misma posición.
    || (SELECT jsonb_agg(x) FROM (
          SELECT jsonb_build_object('tabla', 'piezas', 'operacion', 'insert', 'id', p, 'hecho_en', now(),
                   'datos', jsonb_build_object('codigo', p, 'tipo_pieza_id', (SELECT id FROM tt.tipos_pieza WHERE codigo = 'LLA'))) AS x
          FROM unnest(ARRAY['00000000-0000-7000-8009-00000000a001', '00000000-0000-7000-8009-00000000a002']) p
          UNION ALL
          SELECT jsonb_build_object('tabla', 'instalaciones', 'operacion', 'insert', 'id', tt.uuid_v7(), 'hecho_en', now(),
                   'datos', jsonb_build_object('pieza_id', p, 'posicion_id', pos, 'desde', now(), 'km_desde', 500))
          FROM unnest(ARRAY['00000000-0000-7000-8009-00000000a001', '00000000-0000-7000-8009-00000000a002']) p) t);
  lote := jsonb_build_object('lote_id', '00000000-0000-7000-8009-00000000e001',
                             'dispositivo_id', '00000000-0000-7000-8009-00000000d001', 'cambios', cambios);
  r := tt.sync_push(lote);
  IF (r->>'aplicados')::int <> 11 OR jsonb_array_length(r->'rechazados') <> 1 THEN RAISE EXCEPTION 'PILOTO: push %', r; END IF;
  PERFORM tt.sync_push(lote); -- el reenvío no cuenta dos veces

  -- El tiempo también baja en la descarga.
  SELECT x INTO fila FROM jsonb_array_elements(tt.sync_pull(0, 2000)->'cambios'->'novedades') x;
  IF (fila->>'segundos_registro')::int IS DISTINCT FROM 30 THEN RAISE EXCEPTION 'PILOTO: el pull no trae el tiempo: %', fila; END IF;
  -- Un cambio que perdió contra otro más reciente.
  PERFORM tt.sync_push(jsonb_build_object('lote_id', l, 'dispositivo_id', '00000000-0000-7000-8009-00000000d001',
    'cambios', jsonb_build_array(jsonb_build_object('tabla', 'vehiculos', 'operacion', 'update', 'id', veh, 'hecho_en', cuando,
      'datos', jsonb_build_object('marca', marca)))))
  FROM (VALUES (1, tt.uuid_v7(), now(), 'Nueva'), (2, tt.uuid_v7(), now() - interval '1 hour', 'Vieja')) v(n, l, cuando, marca);
END $$;
RESET ROLE;

-- Dos semanas antes: otro lote con dos rechazos.
INSERT INTO tt.lotes_sync (id, empresa_id, dispositivo_id, recibido_en, cambios, rechazados)
VALUES (tt.uuid_v7(), '00000000-0000-7000-8009-000000000001', '00000000-0000-7000-8009-00000000d001', now() - interval '14 days', 5, 2);

CREATE TEMP TABLE tiempo AS :tiempo
CREATE TEMP TABLE errores AS :errores

DO $$
DECLARE r text;
BEGIN
  SELECT string_agg(concat_ws('/', registro, medidos, sin_medir, promedio_segundos, mediana_segundos, pasan_de_2_min, pct_en_2_min), ' ' ORDER BY registro)
    INTO r FROM tiempo WHERE empresa = 'Taller del piloto';
  IF r IS DISTINCT FROM 'intervenciones/3/1/140/120/1/67 novedades/1/0/30/30/0/100' THEN RAISE EXCEPTION 'PILOTO: tiempo %', r; END IF;

  SELECT string_agg(concat_ws('/', lotes, cambios, rechazados, instalaciones_por_revisar, lecturas_por_revisar, cambios_superados), ' ' ORDER BY semana)
    INTO r FROM errores WHERE empresa = 'Taller del piloto';
  IF r IS DISTINCT FROM '1/5/2/0/0/0 3/14/1/1/1/1' THEN RAISE EXCEPTION 'PILOTO: errores %', r; END IF;
  IF (SELECT max(semana) FROM errores) <> date_trunc('week', now() AT TIME ZONE 'America/Bogota')::date THEN
    RAISE EXCEPTION 'PILOTO: la semana no empieza el lunes en hora de Colombia';
  END IF;
END $$;
ROLLBACK;

SELECT 'PILOTO OK' AS resultado;
