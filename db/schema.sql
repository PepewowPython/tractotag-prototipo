-- Tractotag: esquema de base de datos (PostgreSQL 16)
-- Versión 0.5 · 2026-12-20 (conductor por vehículo, sesiones revocables, reportes y carga de 12 meses)
--
-- Principios (ver documento de arquitectura):
--  * Llaves primarias UUIDv7 generadas en el celular (el servidor también puede generarlas).
--  * Todas las tablas de negocio llevan empresa_id y Row Level Security.
--  * Los hechos (intervenciones, inspecciones, novedades, lecturas de km) no se borran: se anulan.
--  * Cada fila lleva seq, una secuencia global del servidor que usa /sync/pull como cursor.
--  * La aplicación fija la empresa de la sesión con:  SELECT set_config('app.empresa_id', '<uuid>', true);

BEGIN;

CREATE EXTENSION IF NOT EXISTS citext;

CREATE SCHEMA IF NOT EXISTS tt;
SET search_path = tt, public;

-- ---------------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------------

CREATE SEQUENCE sync_seq;

-- UUIDv7 en SQL (PostgreSQL 16 no lo trae nativo; PostgreSQL 18 sí: uuidv7()).
CREATE OR REPLACE FUNCTION uuid_v7() RETURNS uuid
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  ts_ms bigint := floor(extract(epoch FROM clock_timestamp()) * 1000);
  b bytea := uuid_send(gen_random_uuid());
BEGIN
  b := set_byte(b, 0, ((ts_ms >> 40) & 255)::int);
  b := set_byte(b, 1, ((ts_ms >> 32) & 255)::int);
  b := set_byte(b, 2, ((ts_ms >> 24) & 255)::int);
  b := set_byte(b, 3, ((ts_ms >> 16) & 255)::int);
  b := set_byte(b, 4, ((ts_ms >> 8) & 255)::int);
  b := set_byte(b, 5, (ts_ms & 255)::int);
  b := set_byte(b, 6, (get_byte(b, 6) & 15) | 112);   -- versión 7
  b := set_byte(b, 8, (get_byte(b, 8) & 63) | 128);   -- variante RFC 4122
  RETURN encode(b, 'hex')::uuid;
END $$;

-- Asigna seq y actualizado_en en cada inserción o actualización.
CREATE OR REPLACE FUNCTION tocar_fila() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.seq := nextval('tt.sync_seq');
  NEW.actualizado_en := now();
  RETURN NEW;
END $$;

-- Empresa de la sesión actual (NULL si no se fijó).
CREATE OR REPLACE FUNCTION empresa_actual() RETURNS uuid
LANGUAGE sql STABLE AS $$
  SELECT nullif(current_setting('app.empresa_id', true), '')::uuid
$$;

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------

CREATE TYPE rol_usuario       AS ENUM ('conductor', 'tecnico', 'jefe_taller', 'administrador', 'externo');
CREATE TYPE tipo_unidad       AS ENUM ('tractocamion', 'remolque', 'camion', 'bus');
CREATE TYPE estado_pieza      AS ENUM ('en_bodega', 'instalada', 'retirada', 'desechada');
CREATE TYPE fuente_km         AS ENUM ('manual', 'gps', 'intervencion');
CREATE TYPE tipo_intervencion AS ENUM ('cambio_pieza', 'tarea', 'inspeccion');
CREATE TYPE resultado_insp    AS ENUM ('aprobado', 'observacion', 'rechazado');
CREATE TYPE estado_tarea      AS ENUM ('pendiente', 'asignada', 'cerrada', 'cancelada');
CREATE TYPE estado_novedad    AS ENUM ('abierta', 'en_proceso', 'cerrada');

-- ---------------------------------------------------------------------------
-- Organización
-- ---------------------------------------------------------------------------

CREATE TABLE empresas (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  nombre          text NOT NULL,
  nit             text UNIQUE,
  zona_horaria    text NOT NULL DEFAULT 'America/Bogota',
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq')
);

CREATE TABLE usuarios (
  id               uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES empresas(id),
  nombre           text NOT NULL,
  correo           citext,
  telefono         text,
  rol              rol_usuario NOT NULL,
  hash_clave       text,                         -- Argon2id; NULL mientras la invitación está pendiente
  activo           boolean NOT NULL DEFAULT true,
  acepto_politica  timestamptz,                  -- aceptación de la política de tratamiento de datos
  creado_en        timestamptz NOT NULL DEFAULT now(),
  actualizado_en   timestamptz NOT NULL DEFAULT now(),
  seq              bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (empresa_id, correo),
  CHECK (correo IS NOT NULL OR telefono IS NOT NULL)
);

CREATE TABLE dispositivos (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  usuario_id      uuid NOT NULL REFERENCES usuarios(id),
  token_push      text,                          -- token de Firebase Cloud Messaging
  plataforma      text NOT NULL DEFAULT 'android',
  version_app     text,
  ultimo_pull_seq bigint NOT NULL DEFAULT 0,     -- último cursor sincronizado (diagnóstico)
  ultimo_contacto timestamptz,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq')
);

-- ---------------------------------------------------------------------------
-- Flota
-- ---------------------------------------------------------------------------

-- Plantillas de configuración de ejes (globales, no por empresa). La plantilla es el JSON
-- de /plantillas (por ejemplo 3s2.json): posiciones, coordenadas y jerarquía.
CREATE TABLE configuraciones (
  codigo          text PRIMARY KEY,              -- '3S2', '3S3', '2S2'
  nombre          text NOT NULL,
  version         int  NOT NULL DEFAULT 1,
  plantilla       jsonb NOT NULL,
  actualizado_en  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE vehiculos (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  tipo            tipo_unidad NOT NULL,
  placa           text NOT NULL,
  marca           text,
  modelo          text,
  anio            int CHECK (anio BETWEEN 1950 AND 2100),
  vin             text,
  configuracion   text REFERENCES configuraciones(codigo),
  km_actual       int NOT NULL DEFAULT 0 CHECK (km_actual >= 0),   -- cache del máximo de lecturas_km
  activo          boolean NOT NULL DEFAULT true,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  creado_por      uuid REFERENCES usuarios(id),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (empresa_id, placa)
);

-- Enganche de un remolque a un tractocamión (RF-02). Abierto mientras hasta IS NULL.
CREATE TABLE acoples (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  tracto_id       uuid NOT NULL REFERENCES vehiculos(id),
  remolque_id     uuid NOT NULL REFERENCES vehiculos(id),
  desde           timestamptz NOT NULL DEFAULT now(),
  hasta           timestamptz,
  creado_por      uuid REFERENCES usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  CHECK (hasta IS NULL OR hasta > desde)
);
CREATE UNIQUE INDEX acoples_tracto_abierto   ON acoples (tracto_id)   WHERE hasta IS NULL;
CREATE UNIQUE INDEX acoples_remolque_abierto ON acoples (remolque_id) WHERE hasta IS NULL;

-- Posiciones concretas de cada vehículo, creadas a partir de la plantilla de su configuración.
CREATE TABLE posiciones (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES vehiculos(id),
  codigo          text NOT NULL,                 -- p. ej. 'T2-I-LLA-EXT', 'R1-D-BAL-GRA'
  nombre          text NOT NULL,
  sistema         text NOT NULL,
  tipo            text NOT NULL,                 -- tipo de posición de la plantilla: LLA, BAL, GRA, FRE, MOT, ...
  eje             int,
  lado            char(1) CHECK (lado IN ('I', 'D')),
  padre_id        uuid REFERENCES posiciones(id),
  activo          boolean NOT NULL DEFAULT true,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (vehiculo_id, codigo)
);

-- Lecturas de kilometraje: solo se agregan. El vigente es el máximo no anulado (RN-03).
CREATE TABLE lecturas_km (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES vehiculos(id),
  km              int NOT NULL CHECK (km >= 0),
  fuente          fuente_km NOT NULL DEFAULT 'manual',
  leido_en        timestamptz NOT NULL,          -- hora del dispositivo
  por_revisar     boolean NOT NULL DEFAULT false, -- true si es menor que el vigente al recibirla
  anulado_por     uuid REFERENCES usuarios(id),
  motivo_anulacion text,
  creado_por      uuid REFERENCES usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq')
);

-- ---------------------------------------------------------------------------
-- Catálogo y piezas
-- ---------------------------------------------------------------------------

CREATE TABLE tipos_pieza (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  codigo          text NOT NULL,                 -- 'LLA', 'BAL', 'GRA', 'FIL-ACE', ...
  nombre          text NOT NULL,
  sistema         text NOT NULL,
  tipo_posicion   text,                          -- posiciones.tipo donde se instala (LLA, BAL, GRA, ...)
  vida_util_km    int CHECK (vida_util_km > 0),  -- referencia para alertas de cambio
  vida_util_dias  int CHECK (vida_util_dias > 0),
  activo          boolean NOT NULL DEFAULT true,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (empresa_id, codigo)
);

-- Plantillas de tareas recurrentes (requinteo, cambio de aceite, revisión de bujes, ...).
CREATE TABLE plantillas_tarea (
  id                 uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id         uuid NOT NULL REFERENCES empresas(id),
  codigo             text NOT NULL,
  nombre             text NOT NULL,
  sistema            text NOT NULL,
  tipo_posicion      text,                       -- NULL = aplica al vehículo completo
  intervalo_km       int CHECK (intervalo_km > 0),
  intervalo_dias     int CHECK (intervalo_dias > 0),
  intervalo_horas    int CHECK (intervalo_horas > 0),
  aviso_pct          int NOT NULL DEFAULT 10 CHECK (aviso_pct BETWEEN 0 AND 100), -- umbral amarillo
  disparador         text,                       -- evento que la crea, p. ej. 'cambio:LLA'
  km_tras_disparo    int CHECK (km_tras_disparo > 0), -- p. ej. requinteo a los 100 km del cambio
  datos_requeridos   jsonb NOT NULL DEFAULT '[]', -- [{"clave":"torque_nm","tipo":"numero","min":400}]
  activo             boolean NOT NULL DEFAULT true,
  creado_en          timestamptz NOT NULL DEFAULT now(),
  actualizado_en     timestamptz NOT NULL DEFAULT now(),
  seq                bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (empresa_id, codigo),
  CHECK (intervalo_km IS NOT NULL OR intervalo_dias IS NOT NULL OR intervalo_horas IS NOT NULL
         OR disparador IS NOT NULL)
);

CREATE TABLE proveedores (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  nombre          text NOT NULL,
  nit             text,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  UNIQUE (empresa_id, nombre)
);

CREATE TABLE piezas (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  tipo_pieza_id   uuid NOT NULL REFERENCES tipos_pieza(id),
  codigo          text,                          -- serial, código interno o QR
  marca           text,
  referencia      text,
  proveedor_id    uuid REFERENCES proveedores(id),
  lote            text,
  costo_cop       numeric(14, 2) CHECK (costo_cop >= 0),
  fecha_compra    date,
  estado          estado_pieza NOT NULL DEFAULT 'en_bodega',
  creado_por      uuid REFERENCES usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq')
);
CREATE UNIQUE INDEX piezas_codigo ON piezas (empresa_id, codigo) WHERE codigo IS NOT NULL;

-- Una pieza estuvo en una posición desde/hasta. RN-01 y RN-02: una sola instalación abierta
-- por posición y por pieza.
CREATE TABLE instalaciones (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  pieza_id        uuid NOT NULL REFERENCES piezas(id),
  posicion_id     uuid NOT NULL REFERENCES posiciones(id),
  desde           timestamptz NOT NULL,
  km_desde        int NOT NULL CHECK (km_desde >= 0),
  hasta           timestamptz,
  km_hasta        int CHECK (km_hasta >= km_desde),
  motivo_retiro   text,
  por_revisar     boolean NOT NULL DEFAULT false, -- conflicto de sincronización (dos piezas, una posición)
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  CHECK (hasta IS NULL OR hasta >= desde)
);
CREATE UNIQUE INDEX instalaciones_posicion_abierta ON instalaciones (posicion_id)
  WHERE hasta IS NULL AND NOT por_revisar;
CREATE UNIQUE INDEX instalaciones_pieza_abierta ON instalaciones (pieza_id)
  WHERE hasta IS NULL AND NOT por_revisar;

-- ---------------------------------------------------------------------------
-- Mantenimiento
-- ---------------------------------------------------------------------------

CREATE TABLE tareas_programadas (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES vehiculos(id),
  posicion_id     uuid REFERENCES posiciones(id), -- NULL = vehículo completo (p. ej. aceite de motor)
  plantilla_id    uuid NOT NULL REFERENCES plantillas_tarea(id),
  vence_km        int,
  vence_fecha     date,
  estado          estado_tarea NOT NULL DEFAULT 'pendiente',
  asignada_a      uuid REFERENCES usuarios(id),
  origen_id       uuid,                          -- intervención que la generó (tarea derivada, RN-07)
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  CHECK (vence_km IS NOT NULL OR vence_fecha IS NOT NULL)
);
CREATE INDEX tareas_vencimiento ON tareas_programadas (empresa_id, vehiculo_id, estado, vence_fecha, vence_km);

-- Hechos: cambios de pieza, tareas ejecutadas e inspecciones. Solo se agregan; se anulan (RN-09).
CREATE TABLE intervenciones (
  id                uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id        uuid NOT NULL REFERENCES empresas(id),
  vehiculo_id       uuid NOT NULL REFERENCES vehiculos(id),
  posicion_id       uuid REFERENCES posiciones(id),
  tarea_id          uuid REFERENCES tareas_programadas(id),
  tipo              tipo_intervencion NOT NULL,
  pieza_sale_id     uuid REFERENCES piezas(id),
  pieza_entra_id    uuid REFERENCES piezas(id),
  km                int NOT NULL CHECK (km >= 0),
  realizado_en      timestamptz NOT NULL,        -- hora del dispositivo
  realizado_por     uuid NOT NULL REFERENCES usuarios(id),
  resultado         resultado_insp,
  mediciones        jsonb NOT NULL DEFAULT '{}', -- {"torque_nm": 610, "litros": 38}
  observaciones     text,
  anulado_por       uuid REFERENCES usuarios(id),
  motivo_anulacion  text,
  creado_en         timestamptz NOT NULL DEFAULT now(),
  actualizado_en    timestamptz NOT NULL DEFAULT now(),
  seq               bigint NOT NULL DEFAULT nextval('sync_seq'),
  CHECK (tipo <> 'cambio_pieza' OR pieza_entra_id IS NOT NULL),
  CHECK (tipo <> 'inspeccion' OR resultado IS NOT NULL),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL)
);
CREATE INDEX intervenciones_vehiculo ON intervenciones (vehiculo_id, realizado_en DESC);
CREATE INDEX intervenciones_posicion ON intervenciones (posicion_id, realizado_en DESC);

-- Novedades reportadas por conductores u otros usuarios.
CREATE TABLE novedades (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES vehiculos(id),
  posicion_id     uuid REFERENCES posiciones(id),
  descripcion     text NOT NULL,
  km              int CHECK (km >= 0),
  reportado_en    timestamptz NOT NULL,
  reportado_por   uuid NOT NULL REFERENCES usuarios(id),
  estado          estado_novedad NOT NULL DEFAULT 'abierta',
  cerrada_por_intervencion uuid REFERENCES intervenciones(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq')
);

-- Fotos de intervenciones o novedades. El archivo vive en el bucket; aquí va su ruta.
CREATE TABLE fotos (
  id              uuid PRIMARY KEY DEFAULT uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  intervencion_id uuid REFERENCES intervenciones(id),
  novedad_id      uuid REFERENCES novedades(id),
  ruta            text NOT NULL,                 -- '<empresa_id>/<año>/<mes>/<foto_id>.jpg'
  bytes           int CHECK (bytes > 0),
  subida          boolean NOT NULL DEFAULT false, -- true cuando el archivo llegó al bucket
  tomada_en       timestamptz NOT NULL,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('sync_seq'),
  CHECK ((intervencion_id IS NULL) <> (novedad_id IS NULL))
);

-- ---------------------------------------------------------------------------
-- Bitácora y sincronización
-- ---------------------------------------------------------------------------

CREATE TABLE bitacora (
  id              bigserial PRIMARY KEY,
  empresa_id      uuid NOT NULL,
  tabla           text NOT NULL,
  fila_id         uuid NOT NULL,
  operacion       text NOT NULL,                 -- INSERT | UPDATE
  usuario_id      uuid,
  antes           jsonb,
  despues         jsonb,
  en              timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX bitacora_fila ON bitacora (tabla, fila_id, en);

-- Lotes de /sync/push ya aplicados (idempotencia a nivel de lote; cada fila además es idempotente por id).
CREATE TABLE lotes_sync (
  id              uuid PRIMARY KEY,
  empresa_id      uuid NOT NULL REFERENCES empresas(id),
  dispositivo_id  uuid NOT NULL REFERENCES dispositivos(id),
  recibido_en     timestamptz NOT NULL DEFAULT now(),
  cambios         int NOT NULL,
  rechazados      int NOT NULL DEFAULT 0
);

CREATE OR REPLACE FUNCTION registrar_bitacora() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tt.bitacora (empresa_id, tabla, fila_id, operacion, usuario_id, antes, despues)
  VALUES (NEW.empresa_id, TG_TABLE_NAME, NEW.id, TG_OP,
          nullif(current_setting('app.usuario_id', true), '')::uuid,
          CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) - ARRAY['hash_clave', 'token_push'] END,
          to_jsonb(NEW) - ARRAY['hash_clave', 'token_push']);
  RETURN NEW;
END $$;

-- Los hechos no se borran.
CREATE OR REPLACE FUNCTION prohibir_borrado() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Las filas de % no se borran; use anulado_por (RN-09)', TG_TABLE_NAME;
END $$;

-- Mantiene vehiculos.km_actual y marca lecturas menores para revisión (RN-03).
CREATE OR REPLACE FUNCTION aplicar_lectura_km() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.horas IS NOT NULL AND v.tipo <> 'tractocamion' THEN
    RAISE EXCEPTION 'solo un tractocamión tiene horas de motor' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.anulado_por IS NULL THEN
    -- Si uno de los dos números baja, la lectura completa queda por revisar: no se sabe cuál está mal.
    IF NEW.km < v.km_actual OR NEW.horas < v.horas_actual THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km, horas_actual = coalesce(NEW.horas, horas_actual) WHERE id = NEW.vehiculo_id;
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER lecturas_km_aplicar BEFORE INSERT ON lecturas_km
  FOR EACH ROW EXECUTE FUNCTION aplicar_lectura_km();

-- Triggers comunes por tabla
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['empresas','usuarios','dispositivos','vehiculos','acoples','posiciones',
                           'lecturas_km','tipos_pieza','plantillas_tarea','proveedores','piezas',
                           'instalaciones','tareas_programadas','intervenciones','novedades','fotos']
  LOOP
    EXECUTE format('CREATE TRIGGER %I_tocar BEFORE UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila()', t, t);
    IF t <> 'empresas' THEN
      EXECUTE format('CREATE TRIGGER %I_bitacora AFTER INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora()', t, t);
      EXECUTE format('CREATE INDEX %I_sync ON tt.%I (empresa_id, seq)', t, t);
    END IF;
  END LOOP;

  FOREACH t IN ARRAY ARRAY['lecturas_km','intervenciones','novedades','fotos','instalaciones']
  LOOP
    EXECUTE format('CREATE TRIGGER %I_sin_borrado BEFORE DELETE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado()', t, t);
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- Row Level Security: cada empresa ve solo sus filas
-- ---------------------------------------------------------------------------

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['usuarios','dispositivos','vehiculos','acoples','posiciones','lecturas_km',
                           'tipos_pieza','plantillas_tarea','proveedores','piezas','instalaciones',
                           'tareas_programadas','intervenciones','novedades','fotos','bitacora','lotes_sync']
  LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
  END LOOP;
END $$;

ALTER TABLE empresas ENABLE ROW LEVEL SECURITY;
ALTER TABLE empresas FORCE ROW LEVEL SECURITY;
CREATE POLICY empresas_propia ON empresas USING (id = empresa_actual()) WITH CHECK (id = empresa_actual());

-- ---------------------------------------------------------------------------
-- Crear las posiciones de un vehículo a partir de la plantilla de su configuración.
-- Un tractocamión toma las posiciones de la unidad 'T'; un remolque, las de la unidad 'R'.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION instanciar_posiciones(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
  v tt.vehiculos;
  unidad text;
  n int;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  IF v.id IS NULL OR v.configuracion IS NULL THEN
    RAISE EXCEPTION 'Vehículo % no existe o no tiene configuración', p_vehiculo;
  END IF;
  unidad := CASE v.tipo WHEN 'tractocamion' THEN 'T' ELSE 'R' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado)
  SELECT v.empresa_id, v.id, codigo, nombre, sistema, tipo, eje, lado FROM _pos WHERE padre IS NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado, padre_id)
  SELECT v.empresa_id, v.id, h.codigo, h.nombre, h.sistema, h.tipo, h.eje, h.lado, p.id
  FROM _pos h JOIN tt.posiciones p ON p.vehiculo_id = v.id AND p.codigo = h.padre
  WHERE h.padre IS NOT NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v.id;
  DROP TABLE _pos;
  RETURN n;
END $$;

-- ---------------------------------------------------------------------------
-- Vista de estado por posición (RN-06): rojo, amarillo o verde
-- ---------------------------------------------------------------------------

-- La vista está al final, en v0.6: usa columnas que se agregan después.

-- ===========================================================================
-- v0.2 (2026-11-30): inicio de sesión y sincronización. Igual a la migración
-- 20261130000003_sincronizacion_y_login.sql (los permisos van solo en la migración).
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Orden de la sincronización
-- ---------------------------------------------------------------------------
-- /sync/pull usa seq como cursor. Si una transacción toma seq = 5 y confirma después de otra que tomó
-- seq = 7, un celular que ya leyó hasta 7 nunca vería la fila 5. Para evitarlo, cada escritura toma un
-- candado compartido de su empresa y recién entonces su seq; /sync/pull toma el mismo candado en modo
-- exclusivo, así que espera a que terminen las escrituras en curso y lee un estado sin huecos.
-- Los escritores no se bloquean entre sí; solo esperan mientras un pull está leyendo (milisegundos).

CREATE FUNCTION llave_candado_sync(p_empresa uuid) RETURNS int
LANGUAGE sql IMMUTABLE AS $$ SELECT hashtext(p_empresa::text) $$;

CREATE FUNCTION ordenar_sync() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE empresa uuid := coalesce(to_jsonb(NEW)->>'empresa_id', to_jsonb(NEW)->>'id')::uuid;
BEGIN
  PERFORM pg_advisory_xact_lock_shared(7474, tt.llave_candado_sync(empresa));
  NEW.seq := nextval('tt.sync_seq');
  RETURN NEW;
END $$;

-- Toma el candado compartido al comienzo de la transacción. Todo camino que escriba (sync_push, el
-- login) debe llamarla ANTES de tocar filas: un UPDATE bloquea la fila antes de correr su trigger, y si
-- en ese momento hay un pull esperando el candado exclusivo, dos escritores podrían bloquearse entre sí.
CREATE FUNCTION bloquear_escritura() RETURNS void
LANGUAGE sql VOLATILE AS $$
  SELECT pg_advisory_xact_lock_shared(7474, tt.llave_candado_sync(tt.empresa_actual()))
$$;

DO $$
DECLARE t text;
BEGIN
  -- El nombre empieza por a0_ para que corra antes que los demás triggers BEFORE (van en orden alfabético).
  FOREACH t IN ARRAY ARRAY['empresas','usuarios','dispositivos','vehiculos','acoples','posiciones',
                           'lecturas_km','tipos_pieza','plantillas_tarea','proveedores','piezas',
                           'instalaciones','tareas_programadas','intervenciones','novedades','fotos']
  LOOP
    EXECUTE format('CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync()', t);
  END LOOP;
END $$;

-- ---------------------------------------------------------------------------
-- Sesión
-- ---------------------------------------------------------------------------

CREATE FUNCTION usuario_actual() RETURNS uuid
LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('app.usuario_id', true), '')::uuid $$;

CREATE FUNCTION rol_actual() RETURNS text
LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('app.rol', true), '') $$;

-- Para el login todavía no se sabe la empresa, así que RLS no deja ver al usuario. Esta función es la
-- única puerta: corre como el dueño de las tablas (la política usuarios_login solo aplica a él) y
-- devuelve lo mínimo para verificar la clave. Un correo puede repetirse entre empresas: devuelve todas.
CREATE POLICY usuarios_login ON usuarios FOR SELECT TO CURRENT_USER USING (true);

CREATE FUNCTION usuario_para_login(p_usuario text)
RETURNS TABLE (id uuid, empresa_id uuid, nombre text, correo text, telefono text, rol text, hash_clave text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
  SELECT u.id, u.empresa_id, u.nombre, u.correo::text, u.telefono, u.rol::text, u.hash_clave
  FROM tt.usuarios u
  WHERE u.activo AND u.hash_clave IS NOT NULL
    AND (u.correo = p_usuario::citext OR u.telefono = p_usuario)
$$;

-- ---------------------------------------------------------------------------
-- /sync/push
-- ---------------------------------------------------------------------------

ALTER TABLE lotes_sync ADD COLUMN resultado jsonb;

-- Qué operaciones acepta cada tabla (reglas del contrato) y quién puede escribirla.
CREATE FUNCTION sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

-- Columnas que el celular no puede fijar: las pone el servidor o una operación específica.
CREATE FUNCTION sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'horas_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion']
$$;

-- Comprueba que cada llave foránea enviada apunte a una fila visible (de la misma empresa).
-- Las llaves foráneas de PostgreSQL no pasan por RLS: sin esto, un celular podría colgar una
-- intervención de un vehículo de otra empresa con solo conocer su id.
CREATE FUNCTION sync_validar_referencias(p_tabla text, p_datos jsonb) RETURNS text
LANGUAGE plpgsql STABLE AS $$
DECLARE r record; existe boolean;
BEGIN
  FOR r IN
    SELECT a.attname AS columna, c.confrelid::regclass AS destino, af.attname AS columna_destino,
           format_type(af.atttypid, af.atttypmod) AS tipo
    FROM pg_constraint c
    JOIN pg_attribute a  ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
    JOIN pg_attribute af ON af.attrelid = c.confrelid AND af.attnum = c.confkey[1]
    WHERE c.contype = 'f' AND c.conrelid = format('tt.%I', p_tabla)::regclass AND cardinality(c.conkey) = 1
  LOOP
    CONTINUE WHEN p_datos->>r.columna IS NULL;
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM %s WHERE %I = CAST($1 AS %s))', r.destino, r.columna_destino, r.tipo)
      INTO existe USING p_datos->>r.columna;
    IF NOT existe THEN
      RETURN format('%s apunta a un registro que no existe o es de otra empresa', r.columna);
    END IF;
  END LOOP;
  RETURN NULL;
END $$;

-- Aplica un lote de la cola de salida del celular. Idempotente por lote_id y por id de fila.
-- Devuelve el PushResponse del contrato. Requiere app.empresa_id, app.usuario_id y app.rol.
CREATE FUNCTION sync_push(p_lote jsonb) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  usuario uuid := tt.usuario_actual();
  rol text := tt.rol_actual();
  lote uuid := (p_lote->>'lote_id')::uuid;
  dispositivo uuid := (p_lote->>'dispositivo_id')::uuid;
  cambios jsonb := coalesce(p_lote->'cambios', '[]');
  c jsonb; tabla text; op text; fila uuid; datos jsonb; motivo text; regla text;
  columnas text[]; desconocidas text[]; lista text; n int; restriccion text;
  aplicados int := 0; duplicados int := 0;
  rechazados jsonb := '[]'; conflictos jsonb := '[]';
  previo jsonb; respuesta jsonb; autor text;
  hecho timestamptz; superados jsonb;
  indice int := -1;
BEGIN
  IF empresa IS NULL OR usuario IS NULL OR rol IS NULL THEN
    RAISE EXCEPTION 'sesión sin empresa, usuario o rol' USING ERRCODE = 'TT401';
  END IF;
  IF jsonb_typeof(cambios) <> 'array' OR jsonb_array_length(cambios) > 500 THEN
    RAISE EXCEPTION 'el lote debe ser una lista de máximo 500 cambios' USING ERRCODE = 'TT413';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.dispositivos WHERE id = dispositivo AND usuario_id = usuario) THEN
    RAISE EXCEPTION 'dispositivo % no registrado para este usuario', dispositivo USING ERRCODE = 'TT403';
  END IF;

  PERFORM tt.bloquear_escritura();

  -- Idempotencia del lote: si otra petición con el mismo lote_id está en curso, esta espera aquí
  -- (llave primaria) y luego devuelve el mismo resultado.
  INSERT INTO tt.lotes_sync (id, empresa_id, dispositivo_id, cambios)
  VALUES (lote, empresa, dispositivo, jsonb_array_length(cambios))
  ON CONFLICT (id) DO NOTHING;
  IF NOT FOUND THEN
    SELECT l.resultado INTO previo FROM tt.lotes_sync l WHERE l.id = lote;
    IF previo IS NULL THEN
      RAISE EXCEPTION 'lote_id % ya está en uso', lote USING ERRCODE = 'TT409';
    END IF;
    RETURN previo;
  END IF;

  FOR c IN SELECT x FROM jsonb_array_elements(cambios) x LOOP
    indice := indice + 1;
    tabla := c->>'tabla'; op := c->>'operacion'; datos := coalesce(c->'datos', '{}');
    motivo := NULL; regla := NULL;
    BEGIN
      fila := (c->>'id')::uuid;
      IF fila IS NULL THEN motivo := 'falta el id'; END IF;
      IF motivo IS NULL AND jsonb_typeof(datos) <> 'object' THEN motivo := 'datos debe ser un objeto'; END IF;
      IF motivo IS NULL THEN
        motivo := tt.sync_regla(tabla, op, rol);
        -- HU-09: el técnico registra la pieza que está instalando. Suelta, en bodega, no.
        IF tabla = 'piezas' AND op = 'insert' AND rol = 'tecnico' THEN
          motivo := CASE WHEN EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) i
                                      WHERE i->>'tabla' = 'instalaciones' AND i->>'operacion' = 'insert'
                                        AND lower(i->'datos'->>'pieza_id') = fila::text)
                         THEN NULL ELSE 'el técnico solo registra una pieza junto con su instalación' END;
        END IF;
        IF motivo LIKE 'RN-%' THEN regla := split_part(motivo, ':', 1); END IF;
      END IF;

      IF motivo IS NULL THEN
        SELECT array_agg(attname::text) INTO columnas FROM pg_attribute
        WHERE attrelid = format('tt.%I', tabla)::regclass AND attnum > 0 AND NOT attisdropped;
        SELECT array_agg(k) INTO desconocidas FROM jsonb_object_keys(datos) k WHERE k <> ALL (columnas);
        IF desconocidas IS NOT NULL THEN
          motivo := 'campos desconocidos: ' || array_to_string(desconocidas, ', ');
        END IF;
      END IF;

      IF motivo IS NULL AND op IN ('insert', 'update') THEN
        SELECT array_agg(k) INTO desconocidas FROM jsonb_object_keys(datos) k WHERE k = ANY (tt.sync_columnas_protegidas());
        IF desconocidas IS NOT NULL THEN
          motivo := 'campos que fija el servidor: ' || array_to_string(desconocidas, ', ');
        ELSE
          motivo := tt.sync_validar_referencias(tabla, datos);
        END IF;
      END IF;

      -- Autoría: conductor y técnico registran y anulan solo lo propio. El jefe puede hacerlo por otros
      -- (la bitácora guarda quién lo envió).
      IF motivo IS NULL AND rol IN ('conductor', 'tecnico') THEN
        autor := CASE tabla WHEN 'intervenciones' THEN 'realizado_por' WHEN 'novedades' THEN 'reportado_por'
                            WHEN 'lecturas_km' THEN 'creado_por' END;
        IF op = 'insert' AND tabla IN ('intervenciones', 'novedades') AND lower(datos->>autor) IS DISTINCT FROM usuario::text THEN
          motivo := autor || ' debe ser el usuario que envía';
        ELSIF op = 'anular' THEN
          EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1 AND %I IS DISTINCT FROM $2', tabla, autor)
            INTO n USING fila, usuario;
          IF n > 0 THEN motivo := 'solo puedes anular tus propios registros'; END IF;
        ELSIF tabla = 'fotos' AND rol = 'conductor' AND datos->>'intervencion_id' IS NOT NULL THEN
          motivo := 'el conductor solo adjunta fotos a novedades';
        ELSIF tabla = 'fotos' AND rol = 'conductor'
              AND NOT EXISTS (SELECT 1 FROM tt.novedades v WHERE v.id = (datos->>'novedad_id')::uuid AND v.reportado_por = usuario) THEN
          motivo := 'el conductor solo adjunta fotos a sus novedades';
        END IF;
      END IF;
      IF motivo IS NULL AND tabla = 'tareas_programadas' AND datos ? 'asignada_a' AND rol <> 'jefe_taller' THEN
        motivo := 'solo el jefe de taller asigna tareas';
      END IF;

      -- RN-08: un resultado rechazado exige observación y una foto en el mismo lote. La foto llega
      -- con id de intervención y se revisa contra todo el lote, no contra la base.
      IF motivo IS NULL AND op = 'insert' AND tabla = 'intervenciones' AND datos->>'resultado' = 'rechazado' THEN
        IF coalesce(btrim(datos->>'observaciones'), '') = '' THEN
          motivo := 'RN-08: un resultado rechazado exige observaciones'; regla := 'RN-08';
        ELSIF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(cambios) f
                          WHERE f->>'tabla' = 'fotos' AND f->>'operacion' = 'insert'
                            AND lower(f->'datos'->>'intervencion_id') = fila::text) THEN
          motivo := 'RN-08: un resultado rechazado exige una foto en el mismo lote'; regla := 'RN-08';
        END IF;
      END IF;

      IF motivo IS NULL AND op = 'insert' THEN
        datos := datos || jsonb_build_object('id', fila, 'empresa_id', empresa);
        IF 'creado_por' = ANY (columnas) THEN datos := datos || jsonb_build_object('creado_por', usuario); END IF;
        SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k;
        BEGIN
          EXECUTE format('INSERT INTO tt.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1) ON CONFLICT (id) DO NOTHING',
                         tabla, lista, lista, tabla) USING datos;
          GET DIAGNOSTICS n = ROW_COUNT;
        EXCEPTION WHEN unique_violation THEN
          GET STACKED DIAGNOSTICS restriccion = CONSTRAINT_NAME;
          IF restriccion NOT IN ('instalaciones_posicion_abierta', 'instalaciones_pieza_abierta') THEN RAISE; END IF;
          -- Dos piezas en una posición (o una pieza en dos): se acepta y queda para revisión.
          EXECUTE format('INSERT INTO tt.%I (%s, por_revisar) SELECT %s, true FROM jsonb_populate_record(NULL::tt.%I, $1)',
                         tabla, lista, lista, tabla) USING datos;
          n := 1;
          conflictos := conflictos || jsonb_build_object('id', fila, 'tabla', tabla,
                          'motivo', 'ya hay una instalación abierta (' || restriccion || ')');
        END;
        IF n = 1 THEN
          aplicados := aplicados + 1;
        ELSE
          EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
          IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'el id ya está en uso'; END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'update' THEN
        IF datos = '{}' THEN
          motivo := 'update sin campos';
        ELSE
          -- RNF-02: por cada campo gana el cambio que se hizo más tarde, no el que llegó más tarde. Un reloj adelantado
          -- cuenta como ahora. La fila se bloquea primero para que dos lotes no comparen a la vez.
          hecho := least(coalesce((c->>'hecho_en')::timestamptz, now()), now());
          EXECUTE format('SELECT 1 FROM tt.%I WHERE id = $1 FOR UPDATE', tabla) USING fila;
          superados := tt.campos_superados(tabla, fila, datos, hecho);
          datos := datos - ARRAY(SELECT jsonb_object_keys(superados));
          PERFORM set_config('app.hecho_en', hecho::text, true);
          IF datos = '{}' THEN
            -- Nada que cambiar, pero la fila avanza su seq: así el celular que perdió recibe el valor vigente.
            EXECUTE format('UPDATE tt.%I SET actualizado_en = now() WHERE id = $1', tabla) USING fila;
          ELSE
            SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k;
            EXECUTE format('UPDATE tt.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1)) WHERE id = $2',
                           tabla, lista, lista, tabla) USING datos, fila;
          END IF;
          GET DIAGNOSTICS n = ROW_COUNT;
          PERFORM set_config('app.hecho_en', '', true);
          IF n = 1 AND superados <> '{}' THEN
            INSERT INTO tt.bitacora (empresa_id, tabla, fila_id, operacion, usuario_id, despues)
            VALUES (empresa, tabla, fila, 'DESCARTADO', usuario, superados);
            conflictos := conflictos || jsonb_build_object('id', fila, 'tabla', tabla, 'motivo',
              'hay un cambio más reciente en: ' || (SELECT string_agg(k, ', ' ORDER BY k) FROM jsonb_object_keys(superados) k));
          END IF;
          IF n = 1 THEN aplicados := aplicados + 1; ELSE motivo := 'no existe'; END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'anular' THEN
        IF coalesce(datos->>'motivo_anulacion', '') = '' THEN
          motivo := 'anular requiere motivo_anulacion';
        ELSE
          EXECUTE format('UPDATE tt.%I SET anulado_por = $1, motivo_anulacion = $2 WHERE id = $3 AND anulado_por IS NULL', tabla)
            USING usuario, datos->>'motivo_anulacion', fila;
          GET DIAGNOSTICS n = ROW_COUNT;
          IF n = 1 THEN
            aplicados := aplicados + 1;
            IF tabla = 'lecturas_km' THEN
              -- El kilometraje vigente vuelve a ser el mayor de las lecturas válidas.
              UPDATE tt.vehiculos v
              SET km_actual = coalesce((SELECT max(l.km) FROM tt.lecturas_km l
                                        WHERE l.vehiculo_id = v.id AND l.anulado_por IS NULL AND NOT l.por_revisar), 0)
              WHERE v.id = (SELECT l.vehiculo_id FROM tt.lecturas_km l WHERE l.id = fila);
            END IF;
          ELSE
            EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
            IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'no existe'; END IF;
          END IF;
        END IF;

      ELSIF motivo IS NULL AND op = 'cerrar' THEN
        IF datos->>'hasta' IS NULL OR (tabla = 'instalaciones' AND datos->>'km_hasta' IS NULL) THEN
          motivo := CASE tabla WHEN 'instalaciones' THEN 'cerrar requiere hasta y km_hasta' ELSE 'cerrar requiere hasta' END;
        ELSE
          SELECT string_agg(format('%I', k), ', ') INTO lista FROM jsonb_object_keys(datos) k
          WHERE k IN ('hasta', 'km_hasta', 'motivo_retiro');
          EXECUTE format('UPDATE tt.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::tt.%I, $1)) WHERE id = $2 AND hasta IS NULL',
                         tabla, lista, lista, tabla) USING datos, fila;
          GET DIAGNOSTICS n = ROW_COUNT;
          IF n = 1 THEN
            aplicados := aplicados + 1;
          ELSE
            EXECUTE format('SELECT count(*) FROM tt.%I WHERE id = $1', tabla) INTO n USING fila;
            IF n = 1 THEN duplicados := duplicados + 1; ELSE motivo := 'no existe'; END IF;
          END IF;
        END IF;
      END IF;

      IF motivo IS NOT NULL THEN
        -- Fuerza el rollback de lo que alcanzó a hacer este cambio (subtransacción del bloque).
        RAISE EXCEPTION USING ERRCODE = 'TT422', MESSAGE = motivo;
      END IF;
    EXCEPTION
    -- Fallas pasajeras: se cae el lote completo y la app lo reenvía. Como rechazo se perdería el cambio.
    WHEN deadlock_detected OR serialization_failure THEN RAISE;
    WHEN OTHERS THEN
      rechazados := rechazados || jsonb_strip_nulls(jsonb_build_object(
        'indice', indice, 'id', c->>'id', 'motivo', SQLERRM, 'regla', regla));
    END;
  END LOOP;

  respuesta := jsonb_build_object(
    'lote_id', lote, 'aplicados', aplicados, 'duplicados', duplicados,
    'rechazados', rechazados, 'conflictos', conflictos,
    'cursor_servidor', pg_sequence_last_value('tt.sync_seq'));
  UPDATE tt.lotes_sync SET resultado = respuesta, rechazados = jsonb_array_length(respuesta->'rechazados')
  WHERE id = lote;
  RETURN respuesta;
END $$;

-- ---------------------------------------------------------------------------
-- /sync/pull
-- ---------------------------------------------------------------------------

-- Filas de la empresa con seq > cursor, en orden, agrupadas por tabla (PullResponse del contrato).
-- No envía hash_clave de usuarios ni dispositivos, lotes_sync o bitácora.
CREATE FUNCTION sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

-- v0.3 (fase 1): tareas derivadas (RN-07)
-- S0 fase 1: RN-07. Un cambio de llanta o de ballesta crea la tarea de requinteo.
--
-- La regla no depende de la app: al insertar un cambio de pieza (intervención), se buscan las plantillas
-- de la empresa cuyo disparador coincide con el tipo de posición de la pieza que entra ("cambio:LLA").
-- Cada plantilla genera una tarea programada desde el kilometraje y la fecha reales del cambio (RN-05).
-- Corre dentro de la misma transacción que el hecho, así que si el cambio se aplica, la tarea también.

CREATE FUNCTION tt.crear_tareas_derivadas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE tipo text;
BEGIN
  SELECT tp.tipo_posicion INTO tipo
  FROM tt.piezas p JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
  WHERE p.id = NEW.pieza_entra_id;

  IF tipo IS NOT NULL THEN
    INSERT INTO tt.tareas_programadas
      (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, origen_id)
    SELECT NEW.empresa_id, NEW.vehiculo_id, NEW.posicion_id, pl.id,
           CASE WHEN pl.km_tras_disparo IS NOT NULL THEN NEW.km + pl.km_tras_disparo END,
           CASE WHEN pl.intervalo_dias IS NOT NULL THEN (NEW.realizado_en::date + pl.intervalo_dias) END,
           NEW.id
    FROM tt.plantillas_tarea pl
    WHERE pl.empresa_id = NEW.empresa_id
      AND pl.activo
      AND pl.disparador = 'cambio:' || tipo
      AND (pl.km_tras_disparo IS NOT NULL OR pl.intervalo_dias IS NOT NULL);
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER intervenciones_tareas_derivadas
  AFTER INSERT ON tt.intervenciones
  FOR EACH ROW
  WHEN (NEW.tipo = 'cambio_pieza' AND NEW.posicion_id IS NOT NULL AND NEW.pieza_entra_id IS NOT NULL)
  EXECUTE FUNCTION tt.crear_tareas_derivadas();

-- v0.4: cierre de tareas, anulaciones y estado de piezas (RF-10, RF-11, RN-05)
-- RF-11 y RN-05: registrar el trabajo de una tarea la cierra y programa la siguiente desde el kilometraje
-- y la fecha reales. Si dos técnicos registran la misma tarea sin señal, quedan los dos hechos, pero solo
-- el primero la cierra y programa la siguiente. Un trabajo "rechazado" no cuenta como hecho.
CREATE FUNCTION tt.cerrar_tarea() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE t tt.tareas_programadas;
BEGIN
  SELECT * INTO t FROM tt.tareas_programadas WHERE id = NEW.tarea_id FOR UPDATE;
  IF t.vehiculo_id <> NEW.vehiculo_id THEN
    RAISE EXCEPTION 'tarea_id es de otro vehículo' USING ERRCODE = 'TT422';
  END IF;
  IF t.estado NOT IN ('pendiente', 'asignada') THEN RETURN NEW; END IF;

  UPDATE tt.tareas_programadas SET estado = 'cerrada' WHERE id = t.id;
  -- Las horas se cuentan desde la última lectura del vehículo: el trabajo no las trae (ADR 013).
  -- Las plantillas sin intervalo (requinteos) no se repiten.
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas, origen_id)
  SELECT t.empresa_id, t.vehiculo_id, t.posicion_id, p.id, NEW.km + p.intervalo_km,
         NEW.realizado_en::date + p.intervalo_dias, v.horas_actual + p.intervalo_horas, NEW.id
  FROM tt.plantillas_tarea p JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  WHERE p.id = t.plantilla_id AND p.activo
    AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL OR v.horas_actual + p.intervalo_horas IS NOT NULL);
  RETURN NEW;
END $$;

CREATE TRIGGER intervenciones_cerrar_tarea
  AFTER INSERT ON tt.intervenciones
  FOR EACH ROW
  WHEN (NEW.tarea_id IS NOT NULL AND NOT (NEW.tipo = 'tarea' AND NEW.resultado IS NOT DISTINCT FROM 'rechazado'))
  EXECUTE FUNCTION tt.cerrar_tarea();

-- RN-09: anular un trabajo deshace sus efectos: cancela las tareas que generó y reabre la que cerró.
-- Si otro registro válido respalda la misma tarea, esta sigue cerrada y conserva su siguiente ejecución.
CREATE FUNCTION tt.revertir_tareas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE respaldada boolean; plantilla uuid;
BEGIN
  SELECT t.plantilla_id INTO plantilla FROM tt.tareas_programadas t WHERE t.id = NEW.tarea_id FOR UPDATE;
  respaldada := EXISTS (SELECT 1 FROM tt.intervenciones i
                        WHERE i.tarea_id = NEW.tarea_id AND i.id <> NEW.id AND i.anulado_por IS NULL
                          AND NOT (i.tipo = 'tarea' AND i.resultado IS NOT DISTINCT FROM 'rechazado'));

  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'Se anuló el trabajo que la programó'
  WHERE origen_id = NEW.id AND estado IN ('pendiente', 'asignada')
    AND NOT (respaldada AND plantilla_id = plantilla);

  -- Si la siguiente ejecución ya se hizo, reabrir la anterior no tendría sentido.
  IF NEW.tarea_id IS NOT NULL AND NOT respaldada
     AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas
                     WHERE origen_id = NEW.id AND plantilla_id = plantilla AND estado = 'cerrada') THEN
    UPDATE tt.tareas_programadas
    SET estado = CASE WHEN asignada_a IS NULL THEN 'pendiente' ELSE 'asignada' END::tt.estado_tarea
    WHERE id = NEW.tarea_id AND estado = 'cerrada';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER intervenciones_revertir_tareas
  AFTER UPDATE ON tt.intervenciones
  FOR EACH ROW
  WHEN (OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL)
  EXECUTE FUNCTION tt.revertir_tareas();

-- RF-10 y RN-02: el estado de la pieza sale de sus instalaciones, no de lo que diga el celular.
-- Una instalación por revisar no lo cambia hasta que se resuelva.
CREATE FUNCTION tt.actualizar_estado_pieza() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.hasta IS NULL AND NOT NEW.por_revisar THEN
    -- Se actualiza aunque ya diga instalada: avanza su seq y así la recibe el conductor del vehículo.
    UPDATE tt.piezas SET estado = 'instalada' WHERE id = NEW.pieza_id;
  ELSIF NEW.hasta IS NOT NULL THEN
    UPDATE tt.piezas SET estado = 'retirada'
    WHERE id = NEW.pieza_id AND estado IN ('instalada', 'en_bodega')
      AND NOT EXISTS (SELECT 1 FROM tt.instalaciones i WHERE i.pieza_id = NEW.pieza_id AND i.hasta IS NULL AND NOT i.por_revisar);
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER instalaciones_estado_pieza
  AFTER INSERT OR UPDATE ON tt.instalaciones
  FOR EACH ROW EXECUTE FUNCTION tt.actualizar_estado_pieza();

-- v0.5: conductor por vehículo, sesiones, reportes y primeras tareas
ALTER TABLE tt.vehiculos ADD COLUMN conductor_id uuid REFERENCES tt.usuarios(id);
ALTER TABLE tt.usuarios ADD COLUMN acceso_seq bigint NOT NULL DEFAULT 0;
ALTER TABLE tt.dispositivos ADD COLUMN carga_seq bigint NOT NULL DEFAULT 0;
CREATE INDEX vehiculos_conductor ON tt.vehiculos (conductor_id) WHERE conductor_id IS NOT NULL;
CREATE UNIQUE INDEX usuarios_telefono ON tt.usuarios (empresa_id, telefono) WHERE telefono IS NOT NULL;

-- Refresh tokens emitidos. La familia une los que salieron del mismo inicio de sesión: si alguien
-- reutiliza uno ya cambiado, se revoca la familia completa.
CREATE TABLE tt.refresh_tokens (
  id              uuid PRIMARY KEY,
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  usuario_id      uuid NOT NULL REFERENCES tt.usuarios(id),
  dispositivo_id  uuid REFERENCES tt.dispositivos(id),
  familia         uuid NOT NULL,
  vence_en        timestamptz NOT NULL,
  usado_en        timestamptz,
  revocado_en     timestamptz,
  creado_en       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX refresh_tokens_familia ON tt.refresh_tokens (familia);
CREATE INDEX refresh_tokens_usuario ON tt.refresh_tokens (usuario_id, dispositivo_id) WHERE revocado_en IS NULL;

-- Reportes del historial de un vehículo (RF-21).
CREATE TABLE tt.reportes (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid NOT NULL REFERENCES tt.vehiculos(id),
  formato         text NOT NULL CHECK (formato IN ('pdf', 'xlsx')),
  desde           date,
  hasta           date,
  incluir_fotos   boolean NOT NULL DEFAULT false,
  estado          text NOT NULL DEFAULT 'en_cola' CHECK (estado IN ('en_cola', 'procesando', 'listo', 'fallido')),
  pedido_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  terminado_en    timestamptz
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['refresh_tokens','reportes'] LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
  END LOOP;
END $$;

-- Lo que ve un conductor: sus vehículos y los remolques que llevan enganchados.
CREATE FUNCTION tt.vehiculos_de_conductor(p_usuario uuid) RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
  SELECT v.id FROM tt.vehiculos v WHERE v.conductor_id = p_usuario
  UNION
  SELECT a.remolque_id FROM tt.acoples a JOIN tt.vehiculos v ON v.id = a.tracto_id
  WHERE v.conductor_id = p_usuario AND a.hasta IS NULL
$$;

-- Cuando cambia lo que un usuario puede ver, su siguiente pull responde 410 y la app recarga.
CREATE FUNCTION tt.cambio_conductor() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE previo uuid;
BEGIN
  IF TG_OP = 'UPDATE' THEN previo := OLD.conductor_id; END IF;
  IF NEW.conductor_id IS NOT DISTINCT FROM previo THEN RETURN NEW; END IF;
  IF NEW.conductor_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM tt.usuarios u WHERE u.id = NEW.conductor_id AND u.empresa_id = NEW.empresa_id
                                     AND u.rol = 'conductor' AND u.activo) THEN
    RAISE EXCEPTION 'conductor_id debe ser un conductor activo de la empresa' USING ERRCODE = 'TT400';
  END IF;
  UPDATE tt.usuarios SET acceso_seq = nextval('tt.sync_seq') WHERE id IN (previo, NEW.conductor_id);
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_conductor AFTER INSERT OR UPDATE ON tt.vehiculos
  FOR EACH ROW EXECUTE FUNCTION tt.cambio_conductor();

CREATE FUNCTION tt.cambio_acople() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET acceso_seq = nextval('tt.sync_seq')
  WHERE id = (SELECT v.conductor_id FROM tt.vehiculos v WHERE v.id = NEW.tracto_id);
  RETURN NEW;
END $$;
CREATE TRIGGER acoples_conductor AFTER INSERT OR UPDATE ON tt.acoples
  FOR EACH ROW EXECUTE FUNCTION tt.cambio_acople();

CREATE FUNCTION tt.cambio_rol() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.acceso_seq := nextval('tt.sync_seq');
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_cambio_rol BEFORE UPDATE ON tt.usuarios
  FOR EACH ROW WHEN (OLD.rol IS DISTINCT FROM NEW.rol) EXECUTE FUNCTION tt.cambio_rol();

-- RF-13: al registrar un vehículo quedan programadas sus tareas recurrentes desde el kilometraje de hoy.
-- Las que nacen de un cambio de pieza (disparador) no se programan aquí.
CREATE FUNCTION tt.programar_iniciales(p_vehiculo uuid, p_solo_horas boolean DEFAULT false) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE n int;
BEGIN
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas)
  SELECT v.empresa_id, v.id, pos.id, p.id, v.km_actual + p.intervalo_km, current_date + p.intervalo_dias,
         v.horas_actual + p.intervalo_horas
  FROM tt.vehiculos v
  JOIN tt.plantillas_tarea p ON p.empresa_id = v.empresa_id AND p.activo AND p.disparador IS NULL
                            AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL
                                 OR v.horas_actual + p.intervalo_horas IS NOT NULL)
                            AND (NOT p_solo_horas OR p.intervalo_horas IS NOT NULL)
  LEFT JOIN tt.posiciones pos ON pos.vehiculo_id = v.id AND pos.tipo = p.tipo_posicion AND pos.activo
  WHERE v.id = p_vehiculo AND (p.tipo_posicion IS NULL OR pos.id IS NOT NULL)
    AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t
                    WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      AND t.estado IN ('pendiente', 'asignada'));
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;


-- RF-16: quién puede recibir una tarea y en qué estado queda.
CREATE FUNCTION tt.validar_asignacion() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.asignada_a IS NOT DISTINCT FROM OLD.asignada_a THEN RETURN NEW; END IF;
    IF OLD.estado NOT IN ('pendiente', 'asignada') THEN
      RAISE EXCEPTION 'la tarea ya está cerrada' USING ERRCODE = 'TT422';
    END IF;
  ELSIF NEW.asignada_a IS NULL THEN
    RETURN NEW;
  END IF;
  IF NEW.asignada_a IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = NEW.asignada_a AND rol = 'tecnico' AND activo) THEN
    RAISE EXCEPTION 'solo se asignan tareas a técnicos activos' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado IN ('pendiente', 'asignada') THEN
    NEW.estado := CASE WHEN NEW.asignada_a IS NULL THEN 'pendiente' ELSE 'asignada' END;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER tareas_validar_asignacion
  BEFORE INSERT OR UPDATE ON tt.tareas_programadas
  FOR EACH ROW EXECUTE FUNCTION tt.validar_asignacion();

-- RN-09: de una novedad solo cambia su estado. Lo que reportó el conductor queda como lo escribió.
CREATE FUNCTION tt.proteger_novedad() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF to_jsonb(NEW) - ARRAY['estado', 'cerrada_por_intervencion', 'actualizado_en', 'seq']
     IS DISTINCT FROM to_jsonb(OLD) - ARRAY['estado', 'cerrada_por_intervencion', 'actualizado_en', 'seq'] THEN
    RAISE EXCEPTION 'RN-09: de una novedad solo se cambia el estado' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER novedades_proteger
  BEFORE UPDATE ON tt.novedades
  FOR EACH ROW EXECUTE FUNCTION tt.proteger_novedad();

-- RF-07: una tarea nueva del catálogo se programa en los vehículos que ya existen. Antes solo la recibían los que se
-- registraran después. Solo cuando la crea una persona: las semillas y las migraciones arman sus propias tareas.
CREATE FUNCTION tt.programar_plantilla() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() IS NOT NULL AND NEW.activo AND (TG_OP = 'INSERT' OR NOT OLD.activo) THEN
    PERFORM tt.programar_iniciales(v.id) FROM tt.vehiculos v WHERE v.empresa_id = NEW.empresa_id AND v.activo;
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER plantillas_programar
  AFTER INSERT OR UPDATE ON tt.plantillas_tarea
  FOR EACH ROW EXECUTE FUNCTION tt.programar_plantilla();

-- v0.6: horas de motor
-- RF-13 y RN-04: vencimiento por horas de motor. Las horas llegan en la misma lectura que el kilometraje.
ALTER TABLE tt.lecturas_km ADD COLUMN horas int CHECK (horas >= 0);
ALTER TABLE tt.vehiculos ADD COLUMN horas_actual int CHECK (horas_actual >= 0); -- NULL: nunca se han leído
ALTER TABLE tt.tareas_programadas ADD COLUMN vence_horas int;
ALTER TABLE tt.tareas_programadas DROP CONSTRAINT tareas_programadas_check;
ALTER TABLE tt.tareas_programadas ADD CONSTRAINT tareas_programadas_check
  CHECK (vence_km IS NOT NULL OR vence_fecha IS NOT NULL OR vence_horas IS NOT NULL);

-- La primera lectura de horas de un vehículo pone en marcha sus tareas por horas: completa las abiertas y crea las que
-- solo dependen de las horas, que antes no se podían programar.
CREATE FUNCTION tt.iniciar_horas() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.tareas_programadas t SET vence_horas = NEW.horas_actual + p.intervalo_horas
  FROM tt.plantillas_tarea p
  WHERE p.id = t.plantilla_id AND p.disparador IS NULL AND p.intervalo_horas IS NOT NULL
    AND t.vehiculo_id = NEW.id AND t.estado IN ('pendiente', 'asignada') AND t.vence_horas IS NULL;
  PERFORM tt.programar_iniciales(NEW.id, true);
  RETURN NEW;
END $$;

CREATE TRIGGER vehiculos_iniciar_horas
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (OLD.horas_actual IS NULL AND NEW.horas_actual IS NOT NULL)
  EXECUTE FUNCTION tt.iniciar_horas();

-- RN-09: al anular una lectura, las horas vigentes vuelven a ser las mayores de las válidas. El kilometraje lo corrige sync_push.
CREATE FUNCTION tt.anular_horas() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.vehiculos v
  SET horas_actual = (SELECT max(l.horas) FROM tt.lecturas_km l
                      WHERE l.vehiculo_id = v.id AND l.anulado_por IS NULL AND NOT l.por_revisar)
  WHERE v.id = NEW.vehiculo_id;
  RETURN NEW;
END $$;

CREATE TRIGGER lecturas_km_anular_horas
  AFTER UPDATE ON tt.lecturas_km
  FOR EACH ROW WHEN (OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL AND NEW.horas IS NOT NULL)
  EXECUTE FUNCTION tt.anular_horas();

-- RN-06: rojo, amarillo o verde por posición.
CREATE OR REPLACE VIEW tt.estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)
              OR (t.vence_horas IS NOT NULL AND v.horas_actual >= t.vence_horas)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND coalesce(p.intervalo_km, p.km_tras_disparo) IS NOT NULL
                   AND v.km_actual >= t.vence_km - coalesce(p.intervalo_km, p.km_tras_disparo) * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))
              OR (t.vence_horas IS NOT NULL AND p.intervalo_horas IS NOT NULL
                   AND v.horas_actual >= t.vence_horas - p.intervalo_horas * p.aviso_pct / 100)) AS proxima
  FROM tt.tareas_programadas t
  JOIN tt.vehiculos v ON v.id = t.vehiculo_id
  JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM tt.intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM tt.posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;

-- v0.7: conflictos de edición por la hora del cambio
-- RNF-02: cuándo se hizo el último cambio de cada campo editable, para comparar con los que llegan tarde.
CREATE TABLE tt.ediciones_campo (
  empresa_id  uuid NOT NULL REFERENCES tt.empresas(id),
  tabla       text NOT NULL,
  fila_id     uuid NOT NULL,
  campo       text NOT NULL,
  hecho_en    timestamptz NOT NULL,
  PRIMARY KEY (tabla, fila_id, campo)
);
ALTER TABLE tt.ediciones_campo ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.ediciones_campo FORCE ROW LEVEL SECURITY;
CREATE POLICY ediciones_campo_empresa ON tt.ediciones_campo
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());

-- Anota los campos que cambiaron. app.hecho_en la fija sync_push con la hora del celular; en línea vale la de ahora.
CREATE FUNCTION tt.anotar_ediciones() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tt.ediciones_campo (empresa_id, tabla, fila_id, campo, hecho_en)
  SELECT NEW.empresa_id, TG_TABLE_NAME, NEW.id, x.key,
         coalesce(nullif(current_setting('app.hecho_en', true), '')::timestamptz, now())
  FROM jsonb_each(to_jsonb(NEW)) x
  WHERE x.value IS DISTINCT FROM to_jsonb(OLD)->x.key
    AND x.key <> ALL (tt.sync_columnas_protegidas())
  ON CONFLICT (tabla, fila_id, campo) DO UPDATE SET hecho_en = excluded.hecho_en;
  RETURN NEW;
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['vehiculos','piezas','proveedores','tareas_programadas','tipos_pieza','plantillas_tarea'] LOOP
    EXECUTE format('CREATE TRIGGER %I_ediciones AFTER UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones()', t, t);
  END LOOP;
END $$;

-- De los campos que llegan, los que ya tienen un cambio hecho después.
CREATE FUNCTION tt.campos_superados(p_tabla text, p_fila uuid, p_datos jsonb, p_hecho timestamptz) RETURNS jsonb
LANGUAGE sql STABLE AS $$
  SELECT coalesce(jsonb_object_agg(x.key, x.value), '{}')
  FROM jsonb_each(p_datos) x
  JOIN tt.ediciones_campo e ON e.tabla = p_tabla AND e.fila_id = p_fila AND e.campo = x.key
  WHERE e.hecho_en > p_hecho
$$;

-- v0.8: qué texto de la política aceptó cada usuario
ALTER TABLE tt.usuarios ADD COLUMN politica_version text;

-- v0.9: plan individual (una empresa de una sola persona, dueña de su camión)
ALTER TABLE tt.empresas ADD COLUMN plan text NOT NULL DEFAULT 'empresa' CHECK (plan IN ('empresa', 'individual'));

CREATE FUNCTION tt.es_individual() RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tt.empresas WHERE id = tt.empresa_actual() AND plan = 'individual')
$$;

-- El dueño no tiene administrador: edita su propio catálogo.
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'precios_repuesto', 'tipos_pieza', 'plantillas_tarea')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'precios_repuesto', 'tareas_programadas') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

-- Un tractocamión activo por plan individual. Los remolques no cuentan.
CREATE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF FOUND AND EXISTS (SELECT 1 FROM tt.vehiculos
                       WHERE empresa_id = NEW.empresa_id AND tipo = 'tractocamion' AND activo AND id <> NEW.id) THEN
    RAISE EXCEPTION 'el plan individual es para un solo tractocamión; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo AND NEW.tipo = 'tractocamion') EXECUTE FUNCTION tt.limitar_plan();

-- Catálogo con el que empieza una cuenta. Es un subconjunto de "planeacion/Tractotag - Catalogo, backlog y precios.xlsx".
-- Pendiente: validar los intervalos con un taller real antes del piloto.
CREATE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'MOT'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'MOT'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'MOT'),
             ('PLU', 'Plumilla', 'cabina', 'PLU')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;

-- Suspensión y combustible del vehículo. No todos llevan ballesta atrás ni todos son diésel, y de eso depende qué posiciones tienen.
ALTER TABLE tt.vehiculos
  ADD COLUMN suspension text NOT NULL DEFAULT 'ballesta' CHECK (suspension IN ('ballesta', 'neumatica')),
  ADD COLUMN combustible text NOT NULL DEFAULT 'diesel' CHECK (combustible IN ('diesel', 'gas'));

-- Una posición de la plantilla con "solo" existe únicamente en los vehículos que cumplen esa condición.
CREATE OR REPLACE FUNCTION tt.instanciar_posiciones(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
  v tt.vehiculos;
  unidad text;
  n int;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  IF v.id IS NULL OR v.configuracion IS NULL THEN
    RAISE EXCEPTION 'Vehículo % no existe o no tiene configuración', p_vehiculo;
  END IF;
  unidad := CASE v.tipo WHEN 'tractocamion' THEN 'T' ELSE 'R' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad
    AND coalesce(x->'solo', '{}') <@ jsonb_build_object('suspension', v.suspension, 'combustible', v.combustible);

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado)
  SELECT v.empresa_id, v.id, codigo, nombre, sistema, tipo, eje, lado FROM _pos WHERE padre IS NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado, padre_id)
  SELECT v.empresa_id, v.id, h.codigo, h.nombre, h.sistema, h.tipo, h.eje, h.lado, p.id
  FROM _pos h JOIN tt.posiciones p ON p.vehiculo_id = v.id AND p.codigo = h.padre
  WHERE h.padre IS NOT NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v.id;
  DROP TABLE _pos;
  RETURN n;
END $$;

-- Deja el vehículo con las posiciones que le tocan: crea las que falten y apaga las que sobren. Las que se apagan conservan su
-- historial; lo que tenían abierto se cierra. Se puede correr las veces que haga falta.
CREATE FUNCTION tt.ajustar_posiciones(p_vehiculo uuid) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos; validas text[]; plantilla text[]; apagadas uuid[];
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  PERFORM tt.instanciar_posiciones(v.id);
  SELECT array_agg(x->>'codigo'),
         array_agg(x->>'codigo') FILTER (WHERE coalesce(x->'solo', '{}')
           <@ jsonb_build_object('suspension', v.suspension, 'combustible', v.combustible))
  INTO plantilla, validas
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x WHERE c.codigo = v.configuracion;

  UPDATE tt.posiciones SET activo = true WHERE vehiculo_id = v.id AND NOT activo AND codigo = ANY (validas);
  WITH x AS (UPDATE tt.posiciones SET activo = false
             WHERE vehiculo_id = v.id AND activo AND codigo = ANY (plantilla) AND codigo <> ALL (validas) RETURNING id)
  SELECT array_agg(id) INTO apagadas FROM x;
  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'El vehículo cambió de suspensión o de combustible'
  WHERE posicion_id = ANY (apagadas) AND estado IN ('pendiente', 'asignada');
  UPDATE tt.instalaciones SET hasta = greatest(now(), desde), km_hasta = greatest(km_desde, v.km_actual),
                              motivo_retiro = 'Cambio de suspensión o de combustible'
  WHERE posicion_id = ANY (apagadas) AND hasta IS NULL;
  PERFORM tt.programar_iniciales(v.id);
END $$;

CREATE FUNCTION tt.al_cambiar_equipo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.ajustar_posiciones(NEW.id);
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_equipo
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.configuracion IS NOT NULL
                     AND (OLD.suspension, OLD.combustible) IS DISTINCT FROM (NEW.suspension, NEW.combustible))
  EXECUTE FUNCTION tt.al_cambiar_equipo();

-- RF-26: el jefe crea, corrige y cancela tareas. Cancelar no borra (RN-09): queda quién, cuándo y por qué.
ALTER TABLE tt.tareas_programadas ADD COLUMN motivo_cancelacion text;
CREATE FUNCTION tt.validar_tarea() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    -- Anular un trabajo reabre la tarea que cerró; eso lo hace otro trigger (revertir_tareas), nunca un usuario.
    IF pg_trigger_depth() = 1 AND OLD.estado NOT IN ('pendiente', 'asignada')
       AND (NEW.estado, NEW.vence_km, NEW.vence_fecha, NEW.vence_horas) IS DISTINCT FROM (OLD.estado, OLD.vence_km, OLD.vence_fecha, OLD.vence_horas) THEN
      RAISE EXCEPTION 'la tarea ya está cerrada' USING ERRCODE = 'TT422';
    END IF;
  END IF;
  IF NEW.estado = 'cancelada' AND coalesce(btrim(NEW.motivo_cancelacion), '') = '' THEN
    RAISE EXCEPTION 'cancelar una tarea exige el motivo' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado IN ('pendiente', 'asignada') THEN
    IF num_nonnulls(NEW.vence_km, NEW.vence_fecha, NEW.vence_horas) = 0 THEN
      RAISE EXCEPTION 'la tarea necesita un vencimiento' USING ERRCODE = 'TT422';
    END IF;
    IF NEW.posicion_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM tt.posiciones WHERE id = NEW.posicion_id AND vehiculo_id = NEW.vehiculo_id) THEN
      RAISE EXCEPTION 'la posición es de otro vehículo' USING ERRCODE = 'TT422';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tareas_validar
  BEFORE INSERT OR UPDATE ON tt.tareas_programadas
  FOR EACH ROW EXECUTE FUNCTION tt.validar_tarea();

-- Los filtros dejan de compartir la posición del motor: cada uno tiene la suya y se cambia sin retirar los otros.
UPDATE tt.tipos_pieza SET tipo_posicion = CASE codigo WHEN 'FIL-ACE' THEN 'FIA' WHEN 'FIL-COM' THEN 'FIC' ELSE 'FIR' END
WHERE codigo IN ('FIL-ACE', 'FIL-COM', 'FIL-AIR') AND tipo_posicion = 'MOT';

-- Intervalos: referencia de fabricante donde la hay (docs/repuestos-y-modelos.md); todos por validar con un taller.
CREATE OR REPLACE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'FIA'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'FIC'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'FIR'),
             ('PLU', 'Plumilla', 'cabina', 'PLU'),
             ('BOL', 'Bolsa de aire', 'suspension', 'BOL'),
             ('VAL', 'Válvula niveladora', 'suspension', 'VAL'),
             ('AMO', 'Amortiguador hidráulico', 'suspension', 'AMO'),
             ('PAS', 'Pasadores y gemelos (juego)', 'suspension', 'PAS'),
             ('BAN', 'Bandas o pastillas (juego)', 'frenos', 'BAN'),
             ('CAM', 'Campana o disco', 'frenos', 'CAM'),
             ('EMB', 'Embrague (clutch)', 'transmision', 'EMB'),
             ('CAR', 'Cruceta de cardán', 'transmision', 'CAR'),
             ('COR', 'Correa y tensor', 'motor', 'COR'),
             ('BOM', 'Bomba de agua', 'motor', 'BOM'),
             ('RAD', 'Radiador', 'motor', 'RAD'),
             ('TUR', 'Turbo', 'motor', 'TUR'),
             ('INY', 'Inyector', 'motor', 'INY'),
             ('CHI', 'Bujías (juego, motor a gas)', 'motor', 'CHI'),
             ('POS', 'Filtro de partículas', 'motor', 'POS'),
             ('SOP', 'Soporte de motor', 'motor', 'SOP'),
             ('ALT', 'Alternador', 'electrico', 'ALT'),
             ('ARR', 'Motor de arranque', 'electrico', 'ARR'),
             ('BAT', 'Batería', 'electrico', 'BAT'),
             ('QUI', 'Quinta rueda', 'acople', 'QUI')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   intervalo_horas, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.horas, x.datos::jsonb
  FROM (VALUES
       ('T-REV-NIV', 'Revisión de niveles y fugas (aceite, refrigerante)', 'motor', 'MOT', NULL, 7, NULL, '[]'),
       ('T-ACE-CAJ', 'Cambio de aceite de caja', 'transmision', 'CAJ', 95000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-ACE-DIF', 'Cambio de aceite de diferencial', 'transmision', 'DIF', 160000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-CAM-REF', 'Cambio de refrigerante', 'motor', 'RAD', 400000, 1460, NULL, '[{"clave":"litros","tipo":"numero","min":1}]'),
       ('T-FIL-COM', 'Cambio de filtro de combustible', 'motor', 'FIC', 40000, NULL, NULL, '[]'),
       ('T-FIL-AIR', 'Revisión de filtro de aire', 'motor', 'FIR', 40000, 180, NULL, '[]'),
       ('T-REV-COR', 'Revisión de correa y tensor', 'motor', 'COR', 40000, 180, NULL, '[]'),
       ('T-REV-REF', 'Revisión de refrigerante, mangueras y termostato', 'motor', 'RAD', NULL, 180, NULL, '[]'),
       ('T-REV-TUR', 'Revisión de turbo (juego del eje, fugas)', 'motor', 'TUR', 80000, 365, NULL, '[]'),
       ('T-CAL-VAL', 'Calibración de válvulas', 'motor', 'MOT', 800000, NULL, NULL, '[]'),
       ('T-CAM-CHI', 'Cambio de bujías (motor a gas)', 'motor', 'CHI', NULL, NULL, 1500, '[]'),
       ('T-REV-EMB', 'Revisión de embrague (juego libre, engrase)', 'transmision', 'EMB', 30000, 180, NULL, '[{"clave":"juego_libre_mm","tipo":"numero","min":0}]'),
       ('T-REV-CAR', 'Engrase y revisión de crucetas', 'transmision', 'CAR', 20000, 90, NULL, '[]'),
       ('T-INS-BOL', 'Inspección de bolsas de aire (fugas, roces, altura)', 'suspension', 'BOL', 30000, 90, NULL, '[]'),
       ('T-INS-AMO', 'Inspección de amortiguadores (fugas, bujes)', 'suspension', 'AMO', 40000, 180, NULL, '[]'),
       ('T-INS-BAN', 'Medición de bandas o pastillas', 'frenos', 'BAN', 20000, 60, NULL, '[{"clave":"espesor_mm","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, horas, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;
SELECT tt.catalogo_inicial(id) FROM tt.empresas;

-- Desgaste de repuestos (ADR 020). La empresa decide si sus datos entran en los promedios que Tractotag puede compartir.
ALTER TABLE tt.empresas
  ADD COLUMN comparte_desgaste boolean NOT NULL DEFAULT false,
  ADD COLUMN comparte_desgaste_en timestamptz,
  ADD COLUMN comparte_desgaste_por uuid REFERENCES tt.usuarios(id);

-- Cuánto duró cada repuesto que ya se retiró. Cada empresa ve lo suyo.
CREATE VIEW tt.desgaste_piezas WITH (security_invoker = true) AS
SELECT i.empresa_id, i.id AS instalacion_id, tp.codigo AS tipo, tp.nombre AS tipo_nombre,
       nullif(upper(btrim(p.marca)), '') AS marca, nullif(upper(btrim(p.referencia)), '') AS referencia,
       pos.tipo AS posicion, pos.eje, v.marca AS vehiculo_marca, v.modelo AS vehiculo_modelo, v.suspension, v.combustible,
       i.km_hasta - i.km_desde AS km, i.hasta::date - i.desde::date AS dias, i.motivo_retiro, p.costo_cop,
       (x.mediciones->>'remanente_mm')::numeric AS remanente_mm
FROM tt.instalaciones i
JOIN tt.piezas p ON p.id = i.pieza_id
JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
JOIN tt.posiciones pos ON pos.id = i.posicion_id
JOIN tt.vehiculos v ON v.id = pos.vehiculo_id
LEFT JOIN LATERAL (SELECT n.mediciones FROM tt.intervenciones n
                   WHERE n.pieza_sale_id = p.id AND n.posicion_id = i.posicion_id AND n.anulado_por IS NULL
                     AND jsonb_typeof(n.mediciones->'remanente_mm') = 'number'
                   ORDER BY n.realizado_en DESC LIMIT 1) x ON true
WHERE i.hasta IS NOT NULL AND NOT i.por_revisar AND i.km_hasta > i.km_desde;

-- Lo único que se podría compartir: promedios de empresas que aceptaron, sin planes individuales y nunca de menos de 5 empresas
-- ni de 30 repuestos. No sale placa, persona, empresa, costo ni proveedor. La API no puede llamarla: la corre quien administra la
-- base. Retirar el permiso saca los datos de la siguiente consulta.
CREATE FUNCTION tt.desgaste_agregado(p_min_empresas int DEFAULT 5, p_min_piezas int DEFAULT 30)
RETURNS TABLE (tipo text, marca text, referencia text, suspension text, empresas bigint, piezas bigint, km_mediana int, km_p25 int, km_p75 int)
LANGUAGE sql STABLE AS $$
  SELECT d.tipo, d.marca, d.referencia, d.suspension, count(DISTINCT d.empresa_id), count(*),
         percentile_cont(0.5) WITHIN GROUP (ORDER BY d.km)::int,
         percentile_cont(0.25) WITHIN GROUP (ORDER BY d.km)::int,
         percentile_cont(0.75) WITHIN GROUP (ORDER BY d.km)::int
  FROM tt.desgaste_piezas d JOIN tt.empresas e ON e.id = d.empresa_id
  WHERE e.comparte_desgaste AND e.plan = 'empresa' AND d.marca IS NOT NULL AND d.motivo_retiro = 'Desgaste'
  GROUP BY d.tipo, d.marca, d.referencia, d.suspension
  HAVING count(DISTINCT d.empresa_id) >= greatest(p_min_empresas, 5) AND count(*) >= greatest(p_min_piezas, 30)
$$;

-- RF-37: camiones y buses. Los frenos hidráulicos y la gasolina son comunes en los livianos.
ALTER TABLE tt.vehiculos
  ADD COLUMN frenos text NOT NULL DEFAULT 'aire' CHECK (frenos IN ('aire', 'hidraulico')),
  ADD COLUMN motor text, -- marca y modelo del motor: de él dependen filtros, aceite y válvulas (RF-38)
  DROP CONSTRAINT vehiculos_combustible_check,
  ADD CONSTRAINT vehiculos_combustible_check CHECK (combustible IN ('diesel', 'gas', 'gasolina'));

-- A qué tipos de vehículo se les programa una tarea. NULL: a todos los que tengan esa posición.
ALTER TABLE tt.plantillas_tarea ADD COLUMN aplica_a text[]
  CHECK (aplica_a <@ ARRAY['tractocamion', 'camion', 'bus', 'remolque'] AND aplica_a <> '{}');

-- Si una posición con "solo" le corresponde al vehículo. Cada condición es un valor o una lista de valores.
CREATE FUNCTION tt.le_toca(p_solo jsonb, v tt.vehiculos) RETURNS boolean
LANGUAGE sql IMMUTABLE AS $$
  SELECT NOT EXISTS (SELECT 1 FROM jsonb_each(coalesce(p_solo, '{}')) s WHERE NOT s.value @> (to_jsonb(v)->s.key))
$$;

CREATE OR REPLACE FUNCTION tt.instanciar_posiciones(p_vehiculo uuid) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE
  v tt.vehiculos;
  unidad text;
  n int;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  IF v.id IS NULL OR v.configuracion IS NULL THEN
    RAISE EXCEPTION 'Vehículo % no existe o no tiene configuración', p_vehiculo;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.configuraciones c WHERE c.codigo = v.configuracion AND coalesce(c.plantilla->'tipos', '["tractocamion", "remolque"]') ? v.tipo::text) THEN
    RAISE EXCEPTION 'la configuración % no es para este tipo de vehículo', v.configuracion USING ERRCODE = 'TT422';
  END IF;
  unidad := CASE v.tipo WHEN 'remolque' THEN 'R' ELSE 'T' END;

  CREATE TEMP TABLE _pos ON COMMIT DROP AS
  SELECT x->>'codigo' AS codigo, x->>'nombre' AS nombre, x->>'sistema' AS sistema, x->>'tipo' AS tipo,
         (x->>'eje')::int AS eje, x->>'lado' AS lado, x->>'padre' AS padre
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = unidad
    AND tt.le_toca(x->'solo', v);

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado)
  SELECT v.empresa_id, v.id, codigo, nombre, sistema, tipo, eje, lado FROM _pos WHERE padre IS NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  INSERT INTO tt.posiciones (empresa_id, vehiculo_id, codigo, nombre, sistema, tipo, eje, lado, padre_id)
  SELECT v.empresa_id, v.id, h.codigo, h.nombre, h.sistema, h.tipo, h.eje, h.lado, p.id
  FROM _pos h JOIN tt.posiciones p ON p.vehiculo_id = v.id AND p.codigo = h.padre
  WHERE h.padre IS NOT NULL
  ON CONFLICT (vehiculo_id, codigo) DO NOTHING;

  SELECT count(*) INTO n FROM tt.posiciones WHERE vehiculo_id = v.id;
  DROP TABLE _pos;
  RETURN n;
END $$;

CREATE OR REPLACE FUNCTION tt.ajustar_posiciones(p_vehiculo uuid) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos; validas text[]; apagadas uuid[];
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = p_vehiculo;
  PERFORM tt.instanciar_posiciones(v.id);
  SELECT array_agg(x->>'codigo') INTO validas
  FROM tt.configuraciones c, jsonb_array_elements(c.plantilla->'posiciones') x
  WHERE c.codigo = v.configuracion AND x->>'unidad' = CASE v.tipo WHEN 'remolque' THEN 'R' ELSE 'T' END AND tt.le_toca(x->'solo', v);

  UPDATE tt.posiciones SET activo = true WHERE vehiculo_id = v.id AND NOT activo AND codigo = ANY (validas);
  WITH x AS (UPDATE tt.posiciones SET activo = false
             WHERE vehiculo_id = v.id AND activo AND codigo <> ALL (validas) RETURNING id)
  SELECT array_agg(id) INTO apagadas FROM x;
  UPDATE tt.tareas_programadas SET estado = 'cancelada', motivo_cancelacion = 'El vehículo cambió de equipo'
  WHERE posicion_id = ANY (apagadas) AND estado IN ('pendiente', 'asignada');
  UPDATE tt.instalaciones SET hasta = greatest(now(), desde), km_hasta = greatest(km_desde, v.km_actual),
                              motivo_retiro = 'Cambio de equipo del vehículo'
  WHERE posicion_id = ANY (apagadas) AND hasta IS NULL;
  PERFORM tt.programar_iniciales(v.id);
END $$;

DROP TRIGGER vehiculos_equipo ON tt.vehiculos;
CREATE TRIGGER vehiculos_equipo
  AFTER UPDATE ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.configuracion IS NOT NULL
                     AND (OLD.suspension, OLD.combustible, OLD.frenos, OLD.configuracion)
                         IS DISTINCT FROM (NEW.suspension, NEW.combustible, NEW.frenos, NEW.configuracion))
  EXECUTE FUNCTION tt.al_cambiar_equipo();

CREATE OR REPLACE FUNCTION tt.programar_iniciales(p_vehiculo uuid, p_solo_horas boolean DEFAULT false) RETURNS int
LANGUAGE plpgsql AS $$
DECLARE n int;
BEGIN
  INSERT INTO tt.tareas_programadas (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, vence_horas)
  SELECT v.empresa_id, v.id, pos.id, p.id, v.km_actual + p.intervalo_km, current_date + p.intervalo_dias,
         v.horas_actual + p.intervalo_horas
  FROM tt.vehiculos v
  JOIN tt.plantillas_tarea p ON p.empresa_id = v.empresa_id AND p.activo AND p.disparador IS NULL
                            AND (p.aplica_a IS NULL OR v.tipo::text = ANY (p.aplica_a))
                            AND (p.intervalo_km IS NOT NULL OR p.intervalo_dias IS NOT NULL
                                 OR v.horas_actual + p.intervalo_horas IS NOT NULL)
                            AND (NOT p_solo_horas OR p.intervalo_horas IS NOT NULL)
  LEFT JOIN tt.posiciones pos ON pos.vehiculo_id = v.id AND pos.tipo = p.tipo_posicion AND pos.activo
  WHERE v.id = p_vehiculo AND (p.tipo_posicion IS NULL OR pos.id IS NOT NULL)
    AND NOT EXISTS (SELECT 1 FROM tt.tareas_programadas t
                    WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      AND t.estado IN ('pendiente', 'asignada'))
    -- RF-26: si lo último que pasó con esa tarea es que alguien la canceló, no vuelve sola. Las que canceló el sistema, sí.
    AND NOT coalesce((SELECT t.estado = 'cancelada' AND t.motivo_cancelacion NOT LIKE 'El vehículo cambió de %'
                             AND t.motivo_cancelacion <> 'Se anuló el trabajo que la programó'
                      FROM tt.tareas_programadas t
                      WHERE t.vehiculo_id = v.id AND t.plantilla_id = p.id AND t.posicion_id IS NOT DISTINCT FROM pos.id
                      ORDER BY t.seq DESC LIMIT 1), false);
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

CREATE OR REPLACE FUNCTION tt.crear_tareas_derivadas() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE tipo text;
BEGIN
  SELECT tp.tipo_posicion INTO tipo
  FROM tt.piezas p JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
  WHERE p.id = NEW.pieza_entra_id;

  IF tipo IS NOT NULL THEN
    INSERT INTO tt.tareas_programadas
      (empresa_id, vehiculo_id, posicion_id, plantilla_id, vence_km, vence_fecha, origen_id)
    SELECT NEW.empresa_id, NEW.vehiculo_id, NEW.posicion_id, pl.id,
           CASE WHEN pl.km_tras_disparo IS NOT NULL THEN NEW.km + pl.km_tras_disparo END,
           CASE WHEN pl.intervalo_dias IS NOT NULL THEN (NEW.realizado_en::date + pl.intervalo_dias) END,
           NEW.id
    FROM tt.plantillas_tarea pl
    WHERE pl.empresa_id = NEW.empresa_id
      AND pl.activo
      AND (pl.aplica_a IS NULL OR (SELECT v.tipo::text FROM tt.vehiculos v WHERE v.id = NEW.vehiculo_id) = ANY (pl.aplica_a))
      AND pl.disparador = 'cambio:' || tipo
      AND (pl.km_tras_disparo IS NOT NULL OR pl.intervalo_dias IS NOT NULL);
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.aplicar_lectura_km() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v tt.vehiculos;
BEGIN
  SELECT * INTO v FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.horas IS NOT NULL AND v.tipo = 'remolque' THEN
    RAISE EXCEPTION 'un remolque no tiene horas de motor' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.anulado_por IS NULL THEN
    -- Si uno de los dos números baja, la lectura completa queda por revisar: no se sabe cuál está mal.
    IF NEW.km < v.km_actual OR NEW.horas < v.horas_actual THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km, horas_actual = coalesce(NEW.horas, horas_actual) WHERE id = NEW.vehiculo_id;
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF FOUND AND EXISTS (SELECT 1 FROM tt.vehiculos
                       WHERE empresa_id = NEW.empresa_id AND tipo <> 'remolque' AND activo AND id <> NEW.id) THEN
    RAISE EXCEPTION 'el plan individual es para un solo vehículo con motor; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo AND NEW.tipo <> 'remolque') EXECUTE FUNCTION tt.limitar_plan();

-- Solo un tractocamión lleva remolque.
CREATE FUNCTION tt.validar_acople() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT tipo::text FROM tt.vehiculos WHERE id = NEW.tracto_id) IS DISTINCT FROM 'tractocamion'
     OR (SELECT tipo::text FROM tt.vehiculos WHERE id = NEW.remolque_id) IS DISTINCT FROM 'remolque' THEN
    RAISE EXCEPTION 'solo se engancha un remolque a un tractocamión' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER acoples_validar BEFORE INSERT ON tt.acoples FOR EACH ROW EXECUTE FUNCTION tt.validar_acople();

CREATE OR REPLACE FUNCTION tt.catalogo_inicial(p_empresa uuid) RETURNS void
LANGUAGE sql AS $$
  INSERT INTO tt.tipos_pieza (empresa_id, codigo, nombre, sistema, tipo_posicion)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion
  FROM (VALUES ('LLA', 'Llanta', 'ruedas', 'LLA'),
             ('BAL', 'Ballesta (paquete de hojas)', 'suspension', 'BAL'),
             ('GRA', 'Grapas en U (juego)', 'suspension', 'GRA'),
             ('BUJ', 'Bujes de ballesta', 'suspension', 'BUJ'),
             ('FIL-ACE', 'Filtro de aceite', 'motor', 'FIA'),
             ('FIL-COM', 'Filtro de combustible', 'motor', 'FIC'),
             ('FIL-AIR', 'Filtro de aire', 'motor', 'FIR'),
             ('PLU', 'Plumilla', 'cabina', 'PLU'),
             ('BOL', 'Bolsa de aire', 'suspension', 'BOL'),
             ('VAL', 'Válvula niveladora', 'suspension', 'VAL'),
             ('AMO', 'Amortiguador hidráulico', 'suspension', 'AMO'),
             ('PAS', 'Pasadores y gemelos (juego)', 'suspension', 'PAS'),
             ('BAN', 'Bandas o pastillas (juego)', 'frenos', 'BAN'),
             ('CAM', 'Campana o disco', 'frenos', 'CAM'),
             ('EMB', 'Embrague (clutch)', 'transmision', 'EMB'),
             ('CAR', 'Cruceta de cardán', 'transmision', 'CAR'),
             ('COR', 'Correa y tensor', 'motor', 'COR'),
             ('BOM', 'Bomba de agua', 'motor', 'BOM'),
             ('RAD', 'Radiador', 'motor', 'RAD'),
             ('TUR', 'Turbo', 'motor', 'TUR'),
             ('INY', 'Inyector', 'motor', 'INY'),
             ('CHI', 'Bujías (juego, motor a gas)', 'motor', 'CHI'),
             ('POS', 'Filtro de partículas', 'motor', 'POS'),
             ('SOP', 'Soporte de motor', 'motor', 'SOP'),
             ('ALT', 'Alternador', 'electrico', 'ALT'),
             ('ARR', 'Motor de arranque', 'electrico', 'ARR'),
             ('BAT', 'Batería', 'electrico', 'BAT'),
             ('QUI', 'Quinta rueda', 'acople', 'QUI'),
             ('HID', 'Bomba de frenos hidráulicos', 'frenos', 'HID'),
             ('PUE', 'Puerta', 'carroceria', 'PUE'),
             ('CLI', 'Compresor de aire acondicionado', 'carroceria', 'CLI'),
             ('SAL', 'Silla o cinturón', 'carroceria', 'SAL'),
             ('EQU', 'Extintor', 'carroceria', 'EQU')) AS x(codigo, nombre, sistema, tipo_posicion)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.datos::jsonb
  FROM (VALUES
       ('T-ACE-MOT', 'Cambio de aceite de motor y filtro', 'motor', 'MOT', 25000, 180, NULL, NULL, 10,
        '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-TUE', 'Requinteo de tuercas de rueda', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":400}]'),
       ('T-REQ-GRA', 'Requinteo de grapas en U', 'suspension', 'GRA', NULL, NULL, 'cambio:BAL', 800, 20,
        '[{"clave":"torque_nm","tipo":"numero","min":300}]'),
       ('T-INS-BAL', 'Inspección de ballestas (hojas rotas, flecha)', 'suspension', 'BAL', 10000, 30, NULL, NULL, 10,
        '[{"clave":"flecha_mm","tipo":"numero"}]'),
       ('T-PRE-LLA', 'Revisión de presión de llantas', 'ruedas', 'LLA', NULL, 7, NULL, NULL, 0,
        '[{"clave":"presion_psi","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   intervalo_horas, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.horas, x.datos::jsonb
  FROM (VALUES
       ('T-REV-NIV', 'Revisión de niveles y fugas (aceite, refrigerante)', 'motor', 'MOT', NULL, 7, NULL, '[]'),
       ('T-ACE-CAJ', 'Cambio de aceite de caja', 'transmision', 'CAJ', 95000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-ACE-DIF', 'Cambio de aceite de diferencial', 'transmision', 'DIF', 160000, 365, NULL, '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-CAM-REF', 'Cambio de refrigerante', 'motor', 'RAD', 400000, 1460, NULL, '[{"clave":"litros","tipo":"numero","min":1}]'),
       ('T-FIL-COM', 'Cambio de filtro de combustible', 'motor', 'FIC', 40000, NULL, NULL, '[]'),
       ('T-FIL-AIR', 'Revisión de filtro de aire', 'motor', 'FIR', 40000, 180, NULL, '[]'),
       ('T-REV-COR', 'Revisión de correa y tensor', 'motor', 'COR', 40000, 180, NULL, '[]'),
       ('T-REV-REF', 'Revisión de refrigerante, mangueras y termostato', 'motor', 'RAD', NULL, 180, NULL, '[]'),
       ('T-REV-TUR', 'Revisión de turbo (juego del eje, fugas)', 'motor', 'TUR', 80000, 365, NULL, '[]'),
       ('T-CAL-VAL', 'Calibración de válvulas', 'motor', 'MOT', 800000, NULL, NULL, '[]'),
       ('T-CAM-CHI', 'Cambio de bujías (motor a gas)', 'motor', 'CHI', NULL, NULL, 1500, '[]'),
       ('T-REV-EMB', 'Revisión de embrague (juego libre, engrase)', 'transmision', 'EMB', 30000, 180, NULL, '[{"clave":"juego_libre_mm","tipo":"numero","min":0}]'),
       ('T-REV-CAR', 'Engrase y revisión de crucetas', 'transmision', 'CAR', 20000, 90, NULL, '[]'),
       ('T-INS-BOL', 'Inspección de bolsas de aire (fugas, roces, altura)', 'suspension', 'BOL', 30000, 90, NULL, '[]'),
       ('T-INS-AMO', 'Inspección de amortiguadores (fugas, bujes)', 'suspension', 'AMO', 40000, 180, NULL, '[]'),
       ('T-INS-BAN', 'Medición de bandas o pastillas', 'frenos', 'BAN', 20000, 60, NULL, '[{"clave":"espesor_mm","tipo":"numero","min":0}]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, horas, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;

  -- Kilómetros que suele durar cada clase, según docs/repuestos-y-modelos.md. Son para comparar; el administrador los cambia.
  UPDATE tt.tipos_pieza t SET vida_util_km = x.km
  FROM (VALUES ('LLA', 240000), ('BAN', 160000), ('CAM', 400000), ('EMB', 400000), ('AMO', 240000)) AS x(codigo, km)
  WHERE t.empresa_id = p_empresa AND t.codigo = x.codigo AND t.vida_util_km IS NULL;
  -- Las grapas de un camión liviano llevan menos torque que las de un tractocamión.
  UPDATE tt.plantillas_tarea SET datos_requeridos = '[{"clave":"torque_nm","tipo":"numero","min":100}]'
  WHERE empresa_id = p_empresa AND codigo = 'T-REQ-GRA' AND datos_requeridos = '[{"clave":"torque_nm","tipo":"numero","min":300}]';

  -- Lo que solo aplica a algunos vehículos: un camión o un bus cambian el aceite antes y sus ruedas llevan menos torque.
  UPDATE tt.plantillas_tarea SET aplica_a = '{tractocamion,remolque}' WHERE empresa_id = p_empresa AND aplica_a IS NULL AND codigo IN ('T-ACE-MOT', 'T-REQ-TUE');
  INSERT INTO tt.plantillas_tarea (empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                   disparador, km_tras_disparo, aviso_pct, aplica_a, datos_requeridos)
  SELECT p_empresa, x.codigo, x.nombre, x.sistema, x.tipo_posicion, x.km, x.dias, x.disparador, x.tras, x.aviso, x.aplica::text[], x.datos::jsonb
  FROM (VALUES
       ('T-ACE-LIG', 'Cambio de aceite de motor y filtro, camión o bus', 'motor', 'MOT', 10000, 180, NULL, NULL, 10, '{camion,bus}', '[{"clave":"litros","tipo":"numero","min":1},{"clave":"referencia_aceite","tipo":"texto"}]'),
       ('T-REQ-LIG', 'Requinteo de tuercas de rueda, camión o bus', 'ruedas', 'LLA', NULL, NULL, 'cambio:LLA', 100, 20, '{camion,bus}', '[{"clave":"torque_nm","tipo":"numero","min":100}]'),
       ('T-PUR-AIR', 'Purga de tanques de aire y revisión del secador', 'frenos', 'AIR', NULL, 7, NULL, NULL, 0, NULL, '[]'),
       ('T-REV-HID', 'Revisión de frenos hidráulicos (nivel, fugas, pedal)', 'frenos', 'HID', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-LIQ-FRE', 'Cambio de líquido de frenos', 'frenos', 'HID', 40000, 730, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-PUE', 'Revisión de puertas (cierre, sensores, apertura de emergencia)', 'carroceria', 'PUE', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-SAL', 'Revisión de sillas, cinturones y salidas de emergencia', 'carroceria', 'SAL', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-EQU', 'Revisión de extintor y botiquín', 'carroceria', 'EQU', NULL, 30, NULL, NULL, 10, NULL, '[]'),
       ('T-REV-CLI', 'Mantenimiento de aire acondicionado', 'carroceria', 'CLI', NULL, 180, NULL, NULL, 10, NULL, '[]')
     ) AS x(codigo, nombre, sistema, tipo_posicion, km, dias, disparador, tras, aviso, aplica, datos)
  ON CONFLICT (empresa_id, codigo) DO NOTHING;
$$;
SELECT tt.catalogo_inicial(id) FROM tt.empresas;

-- RNF-03: segundos entre abrir el formulario y guardarlo. Los mide el celular; NULL si la app no los envió.
-- sync_push y sync_pull no cambian: aceptan y entregan las columnas que tenga la tabla.
ALTER TABLE tt.intervenciones ADD COLUMN segundos_registro int CHECK (segundos_registro >= 0);
ALTER TABLE tt.novedades ADD COLUMN segundos_registro int CHECK (segundos_registro >= 0);

-- Cada cuenta tiene un identificador legal único y acorde con su plan: NIT la empresa, documento la persona (RF-40, ADR 024).
-- Puede faltar en las cuentas creadas antes; el registro lo exige.
ALTER TABLE tt.empresas
  ADD COLUMN documento_tipo text CHECK (documento_tipo IN ('CC', 'CE', 'PPT')),
  ADD COLUMN documento text CHECK (documento ~ '^[1-9][0-9]{3,9}$'),
  ADD CONSTRAINT empresas_documento_key UNIQUE (documento_tipo, documento),
  ADD CONSTRAINT empresas_documento_completo CHECK ((documento IS NULL) = (documento_tipo IS NULL)),
  ADD CONSTRAINT empresas_identificacion_del_plan CHECK (CASE plan WHEN 'individual' THEN nit IS NULL ELSE documento IS NULL END);

-- Borrar la cuenta (RF-42, RN-16, ADR 026).
ALTER TABLE tt.usuarios
  ADD COLUMN borrado_en timestamptz,
  DROP CONSTRAINT usuarios_check,
  ADD CONSTRAINT usuarios_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL OR borrado_en IS NOT NULL);

-- Los hechos no se borran, salvo con la cuenta completa. La marca sola no alcanza: la aplicación no tiene permiso de DELETE.
CREATE OR REPLACE FUNCTION tt.prohibir_borrado() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF current_setting('app.borrando_cuenta', true) = OLD.empresa_id::text THEN RETURN OLD; END IF;
  RAISE EXCEPTION 'Las filas de % no se borran; use anulado_por (RN-09)', TG_TABLE_NAME;
END $$;

-- 'cuenta' si al irse la persona de la sesión se borra todo; 'persona' si solo se quitan sus datos. NULL si ya no está activa.
CREATE FUNCTION tt.alcance_borrado() RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE WHEN e.plan = 'individual' OR (u.rol = 'administrador' AND NOT EXISTS (
                SELECT 1 FROM tt.usuarios o
                WHERE o.empresa_id = u.empresa_id AND o.id <> u.id AND o.rol = 'administrador' AND o.activo AND o.hash_clave IS NOT NULL))
              THEN 'cuenta' ELSE 'persona' END
  FROM tt.usuarios u JOIN tt.empresas e ON e.id = u.empresa_id
  WHERE u.id = tt.usuario_actual() AND u.empresa_id = tt.empresa_actual() AND u.activo
$$;

-- Borra a la persona de la sesión, o su cuenta completa. p_alcance es lo que ella vio antes de confirmar.
CREATE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = e AND asignada_a = yo AND estado IN ('pendiente', 'asignada');
    UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = e AND conductor_id = yo;
    DELETE FROM tt.refresh_tokens WHERE empresa_id = e AND usuario_id = yo;
    UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = e AND usuario_id = yo;
    UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
    WHERE empresa_id = e AND id = yo;
    -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
    UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
    WHERE empresa_id = e AND tabla = 'usuarios' AND fila_id = yo;
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       pr AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

-- Plan individual: un vehículo con motor y hasta 5 remolques activos (RF-34, CAM-03).
CREATE OR REPLACE FUNCTION tt.limitar_plan() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE otros int;
BEGIN
  -- Bloquear la empresa evita que dos registros a la vez pasen el límite.
  PERFORM 1 FROM tt.empresas WHERE id = NEW.empresa_id AND plan = 'individual' FOR UPDATE;
  IF NOT FOUND THEN RETURN NEW; END IF;
  SELECT count(*) INTO otros FROM tt.vehiculos
  WHERE empresa_id = NEW.empresa_id AND activo AND id <> NEW.id AND (tipo = 'remolque') = (NEW.tipo = 'remolque');
  IF NEW.tipo = 'remolque' AND otros >= 5 THEN
    RAISE EXCEPTION 'el plan individual permite hasta 5 remolques; dé de baja uno o pase al plan de empresa' USING ERRCODE = 'TT422';
  ELSIF NEW.tipo <> 'remolque' AND otros >= 1 THEN
    RAISE EXCEPTION 'el plan individual es para un solo vehículo con motor; dé de baja el otro o pase al plan de empresa'
      USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER vehiculos_limitar_plan ON tt.vehiculos;
CREATE TRIGGER vehiculos_limitar_plan
  BEFORE INSERT OR UPDATE OF activo, tipo ON tt.vehiculos
  FOR EACH ROW WHEN (NEW.activo) EXECUTE FUNCTION tt.limitar_plan();

-- Cuándo estuvo activo cada vehículo (RF-43). De aquí sale lo que se cobra: la aplicación solo lo lee.
CREATE TABLE tt.periodos_vehiculo (
  id           uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id   uuid NOT NULL REFERENCES tt.empresas(id) ON DELETE CASCADE,
  vehiculo_id  uuid NOT NULL REFERENCES tt.vehiculos(id) ON DELETE CASCADE,
  desde        timestamptz NOT NULL,
  hasta        timestamptz CHECK (hasta >= desde)
);
CREATE UNIQUE INDEX periodos_vehiculo_abierto ON tt.periodos_vehiculo (vehiculo_id) WHERE hasta IS NULL;
CREATE INDEX periodos_vehiculo_empresa ON tt.periodos_vehiculo (empresa_id, desde);
ALTER TABLE tt.periodos_vehiculo ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.periodos_vehiculo FORCE ROW LEVEL SECURITY;
CREATE POLICY periodos_vehiculo_empresa ON tt.periodos_vehiculo
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());

-- Con la hora del servidor: la del celular la puede cambiar cualquiera. Corre como dueña porque la aplicación no escribe aquí.
CREATE FUNCTION tt.anotar_periodo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  IF NEW.activo THEN
    INSERT INTO tt.periodos_vehiculo (empresa_id, vehiculo_id, desde) VALUES (NEW.empresa_id, NEW.id, now())
    ON CONFLICT (vehiculo_id) WHERE hasta IS NULL DO NOTHING;
  ELSE
    UPDATE tt.periodos_vehiculo SET hasta = now() WHERE vehiculo_id = NEW.id AND hasta IS NULL;
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER vehiculos_anotar_periodo
  AFTER INSERT OR UPDATE OF activo ON tt.vehiculos
  FOR EACH ROW EXECUTE FUNCTION tt.anotar_periodo();

-- Vehículos activos al terminar cada día, con la hora de la empresa de la sesión. Hoy cuenta hasta este momento.
CREATE FUNCTION tt.vehiculos_por_dia(p_desde date, p_hasta date) RETURNS TABLE (dia date, con_motor int, remolques int)
LANGUAGE sql STABLE AS $$
  SELECT d.dia, (count(v.id) FILTER (WHERE v.tipo <> 'remolque'))::int, (count(v.id) FILTER (WHERE v.tipo = 'remolque'))::int
  FROM tt.empresas e
  CROSS JOIN LATERAL (SELECT g::date AS dia, least((g::date + 1)::timestamp AT TIME ZONE e.zona_horaria, now()) AS cierre
                      FROM generate_series(p_desde::timestamp, least(p_hasta, (now() AT TIME ZONE e.zona_horaria)::date)::timestamp, interval '1 day') g) d
  LEFT JOIN tt.periodos_vehiculo p ON p.empresa_id = e.id AND p.desde <= d.cierre AND (p.hasta IS NULL OR p.hasta > d.cierre)
  LEFT JOIN tt.vehiculos v ON v.id = p.vehiculo_id
  WHERE e.id = tt.empresa_actual()
  GROUP BY d.dia ORDER BY d.dia
$$;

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

-- Lo que cobra cada proveedor por una referencia (RF-50, CAM-16). tt.precios es otra cosa: lo que cobra Tractotag.
CREATE TABLE tt.precios_repuesto (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  tipo_pieza_id   uuid NOT NULL REFERENCES tt.tipos_pieza(id),
  marca           text NOT NULL CHECK (btrim(marca) <> ''),
  referencia      text NOT NULL CHECK (btrim(referencia) <> ''),
  proveedor_id    uuid REFERENCES tt.proveedores(id),
  precio_cop      numeric(14, 2) NOT NULL CHECK (precio_cop > 0),
  fecha           date NOT NULL DEFAULT current_date,   -- de cuándo es el precio
  activo          boolean NOT NULL DEFAULT true,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq')
);
CREATE INDEX precios_repuesto_sync ON tt.precios_repuesto (empresa_id, seq);
ALTER TABLE tt.precios_repuesto ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.precios_repuesto FORCE ROW LEVEL SECURITY;
CREATE POLICY precios_repuesto_empresa ON tt.precios_repuesto
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.precios_repuesto FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync();
CREATE TRIGGER precios_repuesto_tocar BEFORE UPDATE ON tt.precios_repuesto FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila();
CREATE TRIGGER precios_repuesto_bitacora AFTER INSERT OR UPDATE ON tt.precios_repuesto FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER precios_repuesto_ediciones AFTER UPDATE ON tt.precios_repuesto FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones();

-- Un reporte sin vehículo es el de costos de toda la flota (RF-51).
ALTER TABLE tt.reportes ALTER COLUMN vehiculo_id DROP NOT NULL;


-- Datos personales (RNF-12, CAM-18): qué términos aceptó quien creó la cuenta, y que el administrador pueda suprimir los datos de
-- quien ya no puede entrar a hacerlo.
ALTER TABLE tt.usuarios ADD COLUMN acepto_terminos timestamptz, ADD COLUMN terminos_version text;

-- Quita nombre, contacto y clave de una persona. Sus trabajos quedan sin su nombre (RN-16). Solo la llaman las dos de abajo.
CREATE FUNCTION tt.quitar_datos(p_empresa uuid, p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = p_empresa AND asignada_a = p_usuario AND estado IN ('pendiente', 'asignada');
  UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = p_empresa AND conductor_id = p_usuario;
  DELETE FROM tt.refresh_tokens WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
  WHERE empresa_id = p_empresa AND id = p_usuario;
  -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
  UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
  WHERE empresa_id = p_empresa AND tabla = 'usuarios' AND fila_id = p_usuario;
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

-- El administrador suprime los datos de otra persona de su empresa (Ley 1581 de 2012, artículo 15). La suya la borra con borrar_cuenta.
CREATE FUNCTION tt.suprimir_persona(p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE e uuid := tt.empresa_actual();
BEGIN
  PERFORM tt.bloquear_escritura();
  IF NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = tt.usuario_actual() AND empresa_id = e AND rol = 'administrador' AND activo) THEN
    RAISE EXCEPTION 'Solo el administrador puede borrar los datos de otra persona' USING ERRCODE = 'TT403';
  END IF;
  IF p_usuario = tt.usuario_actual() THEN
    RAISE EXCEPTION 'Para borrar sus propios datos use Perfil, Borrar mi cuenta' USING ERRCODE = 'TT400';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = p_usuario AND empresa_id = e AND borrado_en IS NULL) THEN
    RAISE EXCEPTION 'La persona no existe en su empresa o ya no tiene datos' USING ERRCODE = 'TT409';
  END IF;
  PERFORM tt.quitar_datos(e, p_usuario);
END $$;

-- Herramientas del administrador (CAM-19): papeles que vencen, compras por aprobar, gastos, mínimo en bodega y vehículos parados.
ALTER TABLE tt.vehiculos ADD COLUMN parado_desde date, ADD COLUMN parado_motivo text;
ALTER TABLE tt.tipos_pieza ADD COLUMN minimo_bodega int CHECK (minimo_bodega > 0);
-- Una compra de menos de este valor se aprueba sola. NULL: todas esperan al administrador (RN-21).
ALTER TABLE tt.empresas ADD COLUMN aprobar_desde int CHECK (aprobar_desde > 0);

-- Lo que se renueva y vence: del vehículo, o la licencia de una persona. De ella solo se guarda la fecha (RN-22).
CREATE TABLE tt.documentos (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id),
  usuario_id      uuid REFERENCES tt.usuarios(id),
  tipo            text NOT NULL CHECK (tipo IN ('soat', 'tecnomecanica', 'poliza', 'tarjeta_operacion', 'licencia', 'otro')),
  nombre          text,                          -- qué es, si tipo = 'otro'
  numero          text,
  entidad         text,                          -- aseguradora, centro de diagnóstico, ...
  vence           date NOT NULL,
  activo          boolean NOT NULL DEFAULT true,
  creado_por      uuid REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK ((vehiculo_id IS NULL) <> (usuario_id IS NULL)),
  CHECK ((tipo = 'licencia') = (usuario_id IS NOT NULL)),
  CHECK (usuario_id IS NULL OR numero IS NULL),
  CHECK (tipo <> 'otro' OR nombre IS NOT NULL)
);

CREATE TABLE tt.solicitudes (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id), -- NULL: para bodega
  descripcion     text NOT NULL,
  cantidad        int NOT NULL DEFAULT 1 CHECK (cantidad > 0),
  valor_cop       int CHECK (valor_cop > 0),      -- el total que se espera gastar
  estado          text NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'aprobada', 'rechazada', 'comprada')),
  pedido_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  respondida_por  uuid REFERENCES tt.usuarios(id), -- NULL y aprobada: se aprobó sola por su valor
  respondida_en   timestamptz,
  respuesta       text,
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq')
);

-- Lo que se paga y no es un repuesto registrado, que ya tiene su precio (RN-20). No se borra ni se corrige: se anula (RN-09).
CREATE TABLE tt.gastos (
  id              uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id      uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id     uuid REFERENCES tt.vehiculos(id), -- NULL: de toda la flota
  categoria       text NOT NULL CHECK (categoria IN ('mano_de_obra', 'taller', 'grua', 'tramites', 'otro')),
  descripcion     text,
  valor_cop       int NOT NULL CHECK (valor_cop > 0),
  fecha           date NOT NULL,
  proveedor       text,
  factura         text,
  anulado_por     uuid REFERENCES tt.usuarios(id),
  motivo_anulacion text,
  creado_por      uuid REFERENCES tt.usuarios(id),
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now(),
  seq             bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL)
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['documentos', 'solicitudes', 'gastos'] LOOP
    EXECUTE format('ALTER TABLE tt.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE tt.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY %I_empresa ON tt.%I USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual())', t, t);
    EXECUTE format('CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync()', t);
    EXECUTE format('CREATE TRIGGER %I_tocar BEFORE UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila()', t, t);
    EXECUTE format('CREATE TRIGGER %I_bitacora AFTER INSERT OR UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora()', t, t);
    EXECUTE format('CREATE INDEX %I_sync ON tt.%I (empresa_id, seq)', t, t);
    EXECUTE format('CREATE TRIGGER %I_ediciones AFTER UPDATE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones()', t, t);
    EXECUTE format('CREATE TRIGGER %I_sin_borrado BEFORE DELETE ON tt.%I FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado()', t, t);
  END LOOP;
END $$;
-- La bitácora se lee por fecha, de la más nueva a la más vieja (RF-60).
CREATE INDEX bitacora_reciente ON tt.bitacora (empresa_id, id DESC);

-- RN-21: solo el administrador responde una compra, y lo respondido no cambia. Quien pide y quién responde salen de la sesión.
CREATE FUNCTION tt.validar_solicitud() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE limite int;
BEGIN
  IF tt.rol_actual() IS NULL THEN RETURN NEW; END IF; -- semillas y arreglos del dueño del proyecto
  IF TG_OP = 'INSERT' THEN
    SELECT aprobar_desde INTO limite FROM tt.empresas WHERE id = NEW.empresa_id;
    NEW.pedido_por := tt.usuario_actual();
    NEW.respondida_por := NULL;
    NEW.respuesta := NULL;
    NEW.estado := CASE WHEN NEW.valor_cop < limite THEN 'aprobada' ELSE 'pendiente' END;
    NEW.respondida_en := CASE WHEN NEW.estado = 'aprobada' THEN now() END;
    RETURN NEW;
  END IF;
  IF OLD.estado <> 'pendiente' AND (NEW.descripcion, NEW.cantidad, NEW.valor_cop, NEW.vehiculo_id, NEW.respuesta)
       IS DISTINCT FROM (OLD.descripcion, OLD.cantidad, OLD.valor_cop, OLD.vehiculo_id, OLD.respuesta) THEN
    RAISE EXCEPTION 'RN-21: una compra ya respondida no se cambia' USING ERRCODE = 'TT422';
  END IF;
  IF NEW.estado = OLD.estado THEN RETURN NEW; END IF;
  IF OLD.estado = 'pendiente' AND NEW.estado IN ('aprobada', 'rechazada') THEN
    IF tt.rol_actual() <> 'administrador' THEN
      RAISE EXCEPTION 'RN-21: solo el administrador aprueba o rechaza una compra' USING ERRCODE = 'TT422';
    END IF;
    IF NEW.estado = 'rechazada' AND coalesce(btrim(NEW.respuesta), '') = '' THEN
      RAISE EXCEPTION 'para rechazar una compra escriba por qué' USING ERRCODE = 'TT422';
    END IF;
    NEW.respondida_por := tt.usuario_actual();
    NEW.respondida_en := now();
  ELSIF NOT (OLD.estado = 'aprobada' AND NEW.estado = 'comprada') THEN
    RAISE EXCEPTION 'la compra ya está %', OLD.estado USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER solicitudes_validar BEFORE INSERT OR UPDATE ON tt.solicitudes FOR EACH ROW EXECUTE FUNCTION tt.validar_solicitud();

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_columnas_protegidas() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['id', 'empresa_id', 'seq', 'creado_en', 'actualizado_en', 'creado_por', 'por_revisar',
               'km_actual', 'horas_actual', 'subida', 'acceso_seq', 'anulado_por', 'motivo_anulacion',
               'pedido_por', 'respondida_por', 'respondida_en']
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

CREATE OR REPLACE FUNCTION tt.quitar_datos(p_empresa uuid, p_usuario uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
BEGIN
  UPDATE tt.tareas_programadas SET asignada_a = NULL WHERE empresa_id = p_empresa AND asignada_a = p_usuario AND estado IN ('pendiente', 'asignada');
  UPDATE tt.vehiculos SET conductor_id = NULL WHERE empresa_id = p_empresa AND conductor_id = p_usuario;
  UPDATE tt.documentos SET activo = false, entidad = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  DELETE FROM tt.refresh_tokens WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.dispositivos SET token_push = NULL WHERE empresa_id = p_empresa AND usuario_id = p_usuario;
  UPDATE tt.usuarios SET nombre = 'Usuario eliminado', correo = NULL, telefono = NULL, hash_clave = NULL, activo = false, borrado_en = now()
  WHERE empresa_id = p_empresa AND id = p_usuario;
  -- Después del cambio anterior, que también dejó los datos viejos en la bitácora.
  UPDATE tt.bitacora SET antes = antes - ARRAY['nombre', 'correo', 'telefono'], despues = despues - ARRAY['nombre', 'correo', 'telefono']
  WHERE empresa_id = p_empresa AND tabla = 'usuarios' AND fila_id = p_usuario;
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;


-- El grupo de técnicos de cada jefe de taller (RF-61). NULL: sin grupo, lo ven todos los jefes.
ALTER TABLE tt.usuarios ADD COLUMN jefe_id uuid REFERENCES tt.usuarios(id);

CREATE FUNCTION tt.validar_jefe() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  -- Quien deja de ser técnico sale del grupo.
  IF NEW.rol <> 'tecnico' THEN NEW.jefe_id := NULL; END IF;
  IF NEW.jefe_id IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.jefe_id IS DISTINCT FROM OLD.jefe_id) AND NOT EXISTS (
       SELECT 1 FROM tt.usuarios WHERE id = NEW.jefe_id AND empresa_id = NEW.empresa_id AND rol = 'jefe_taller' AND activo) THEN
    RAISE EXCEPTION 'el grupo debe ser de un jefe de taller activo de la empresa' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_validar_jefe BEFORE INSERT OR UPDATE ON tt.usuarios FOR EACH ROW EXECUTE FUNCTION tt.validar_jefe();

-- Un jefe que se va, se desactiva o cambia de rol deja a sus técnicos sin grupo.
CREATE FUNCTION tt.soltar_grupo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET jefe_id = NULL WHERE jefe_id = NEW.id;
  RETURN NULL;
END $$;
CREATE TRIGGER usuarios_soltar_grupo AFTER UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.rol = 'jefe_taller' AND OLD.activo AND NOT (NEW.rol = 'jefe_taller' AND NEW.activo)) EXECUTE FUNCTION tt.soltar_grupo();

-- Compras para el contador (RF-62, CAM-21): la factura de cada repuesto y un reporte con el NIT de quien lo vendió.
ALTER TABLE tt.piezas ADD COLUMN factura text CHECK (char_length(factura) <= 60);
ALTER TABLE tt.reportes ADD COLUMN tipo text NOT NULL DEFAULT 'vehiculo' CHECK (tipo IN ('vehiculo', 'costos', 'compras'));
UPDATE tt.reportes SET tipo = 'costos' WHERE vehiculo_id IS NULL;
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_vehiculo_segun_tipo CHECK ((tipo = 'vehiculo') = (vehiculo_id IS NOT NULL));

-- Tres funciones que nombran cada tabla. La lista de precios (CAM-16) y las herramientas del administrador (CAM-19) se hicieron en
-- ramas separadas y cada una las reemplazó sin conocer la otra: aquí quedan con las tablas de las dos.
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

-- Inventario de la bodega (RF-63, RN-24). Las líneas van en jsonb: el conteo llega completo o no llega, y guarda una foto que no
-- cambia si después cambia el precio o el nombre de la clase. Cada línea:
--   {tipo_pieza_id, clase, marca, referencia, codigo, esperada, contada, valor, sin_precio, motivo, faltan: [id de pieza]}
CREATE TABLE tt.inventarios (
  id                uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id        uuid NOT NULL REFERENCES tt.empresas(id),
  contado_en        timestamptz NOT NULL,
  lineas            jsonb NOT NULL CHECK (jsonb_typeof(lineas) = 'array'),
  nota              text CHECK (char_length(nota) <= 300),
  creado_por        uuid REFERENCES tt.usuarios(id),
  anulado_por       uuid REFERENCES tt.usuarios(id),
  motivo_anulacion  text,
  creado_en         timestamptz NOT NULL DEFAULT now(),
  actualizado_en    timestamptz NOT NULL DEFAULT now(),
  seq               bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL)
);
ALTER TABLE tt.inventarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.inventarios FORCE ROW LEVEL SECURITY;
CREATE POLICY inventarios_empresa ON tt.inventarios USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync();
CREATE TRIGGER inventarios_tocar BEFORE UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila();
CREATE TRIGGER inventarios_bitacora AFTER INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER inventarios_sin_borrado BEFORE DELETE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();
CREATE INDEX inventarios_sync ON tt.inventarios (empresa_id, seq);

-- Las piezas que un inventario dio por perdidas.
CREATE FUNCTION tt.faltantes_de(p_lineas jsonb) RETURNS uuid[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT coalesce(array_agg(f::uuid), '{}') FROM jsonb_array_elements(p_lineas) l, jsonb_array_elements_text(coalesce(l->'faltan', '[]')) f
$$;

CREATE FUNCTION tt.validar_inventario() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE l jsonb; esperada int; contada int; faltan int; ids uuid[];
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF (NEW.contado_en, NEW.lineas, NEW.nota, NEW.creado_por) IS DISTINCT FROM (OLD.contado_en, OLD.lineas, OLD.nota, OLD.creado_por)
       OR OLD.anulado_por IS NOT NULL AND NEW.anulado_por IS DISTINCT FROM OLD.anulado_por THEN
      RAISE EXCEPTION 'RN-24: un inventario terminado no se edita, se anula' USING ERRCODE = 'TT422';
    END IF;
    RETURN NEW;
  END IF;
  IF jsonb_typeof(NEW.lineas) IS DISTINCT FROM 'array' OR jsonb_array_length(NEW.lineas) NOT BETWEEN 1 AND 5000 THEN
    RAISE EXCEPTION 'el inventario debe tener entre 1 y 5000 líneas' USING ERRCODE = 'TT422';
  END IF;
  NEW.contado_en := least(NEW.contado_en, now()); -- el reloj del celular puede ir adelantado
  FOR l IN SELECT x FROM jsonb_array_elements(NEW.lineas) x LOOP
    IF jsonb_typeof(l->'esperada') IS DISTINCT FROM 'number' OR jsonb_typeof(l->'contada') IS DISTINCT FROM 'number'
       OR jsonb_typeof(coalesce(l->'faltan', '[]')) <> 'array' OR coalesce(btrim(l->>'clase'), '') = '' THEN
      RAISE EXCEPTION 'cada línea lleva clase, esperada y contada' USING ERRCODE = 'TT422';
    END IF;
    esperada := (l->>'esperada')::int;
    contada := (l->>'contada')::int;
    faltan := jsonb_array_length(coalesce(l->'faltan', '[]'));
    IF esperada < 0 OR contada < 0 OR faltan <> greatest(esperada - contada, 0) THEN
      RAISE EXCEPTION 'RN-24: las cuentas de % no cuadran', l->>'clase' USING ERRCODE = 'TT422';
    END IF;
    IF faltan > 0 AND coalesce(btrim(l->>'motivo'), '') = '' THEN
      RAISE EXCEPTION 'RN-24: falta el motivo de lo que no apareció en %', l->>'clase' USING ERRCODE = 'TT422';
    END IF;
  END LOOP;
  ids := tt.faltantes_de(NEW.lineas);
  IF cardinality(ids) <> (SELECT count(DISTINCT i) FROM unnest(ids) i) THEN
    RAISE EXCEPTION 'RN-24: una pieza está dos veces' USING ERRCODE = 'TT422';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER inventarios_validar BEFORE INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.validar_inventario();

-- Lo que falta sale de bodega. Si mientras tanto lo instalaron, gana la instalación. Al anular vuelve, salvo que otro inventario
-- vigente también lo haya echado de menos.
CREATE FUNCTION tt.aplicar_inventario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE tt.piezas p SET estado = 'desechada'
    WHERE p.empresa_id = NEW.empresa_id AND p.id = ANY (tt.faltantes_de(NEW.lineas)) AND p.estado = 'en_bodega'
      AND NOT EXISTS (SELECT 1 FROM tt.instalaciones i WHERE i.pieza_id = p.id AND i.hasta IS NULL);
  ELSIF OLD.anulado_por IS NULL AND NEW.anulado_por IS NOT NULL THEN
    UPDATE tt.piezas p SET estado = 'en_bodega'
    WHERE p.empresa_id = NEW.empresa_id AND p.id = ANY (tt.faltantes_de(NEW.lineas)) AND p.estado = 'desechada'
      AND NOT EXISTS (SELECT 1 FROM tt.inventarios o WHERE o.empresa_id = NEW.empresa_id AND o.id <> NEW.id AND o.anulado_por IS NULL
                        AND p.id = ANY (tt.faltantes_de(o.lineas)));
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER inventarios_aplicar AFTER INSERT OR UPDATE ON tt.inventarios FOR EACH ROW EXECUTE FUNCTION tt.aplicar_inventario();

ALTER TABLE tt.reportes ADD COLUMN inventario_id uuid REFERENCES tt.inventarios(id);
ALTER TABLE tt.reportes DROP CONSTRAINT reportes_tipo_check;
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_tipo_check CHECK (tipo IN ('vehiculo', 'costos', 'compras', 'inventario'));
ALTER TABLE tt.reportes ADD CONSTRAINT reportes_inventario_segun_tipo CHECK ((tipo = 'inventario') = (inventario_id IS NOT NULL));

-- El superusuario de cada empresa (RF-64, RN-25): siempre un administrador activo, y uno solo. Lo decide la base, nadie lo escribe.
ALTER TABLE tt.empresas ADD COLUMN admin_agrega_vehiculos boolean NOT NULL DEFAULT true;
ALTER TABLE tt.usuarios ADD COLUMN superusuario boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX usuarios_un_superusuario ON tt.usuarios (empresa_id) WHERE superusuario;

CREATE FUNCTION tt.elegir_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.superusuario := NEW.rol = 'administrador' AND NEW.activo
    AND NOT EXISTS (SELECT 1 FROM tt.usuarios o WHERE o.empresa_id = NEW.empresa_id AND o.id <> NEW.id AND o.superusuario);
  RETURN NEW;
END $$;
UPDATE tt.usuarios u SET superusuario = true
WHERE u.id IN (SELECT DISTINCT ON (empresa_id) id FROM tt.usuarios WHERE rol = 'administrador' AND activo ORDER BY empresa_id, creado_en, id);
CREATE TRIGGER usuarios_superusuario BEFORE INSERT OR UPDATE ON tt.usuarios FOR EACH ROW EXECUTE FUNCTION tt.elegir_superusuario();

-- El superusuario que se va deja el puesto al administrador activo más antiguo.
CREATE FUNCTION tt.heredar_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tt.usuarios SET superusuario = true
  WHERE id = (SELECT id FROM tt.usuarios WHERE empresa_id = NEW.empresa_id AND rol = 'administrador' AND activo
              ORDER BY hash_clave IS NULL, creado_en, id LIMIT 1); -- primero quien ya puede entrar
  RETURN NULL;
END $$;
CREATE TRIGGER usuarios_heredar_superusuario AFTER UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.superusuario AND NOT NEW.superusuario) EXECUTE FUNCTION tt.heredar_superusuario();

CREATE FUNCTION tt.proteger_superusuario() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() <> OLD.id AND (NEW.nombre, NEW.correo, NEW.telefono, NEW.rol, NEW.activo, NEW.hash_clave)
       IS DISTINCT FROM (OLD.nombre, OLD.correo, OLD.telefono, OLD.rol, OLD.activo, OLD.hash_clave) THEN
    RAISE EXCEPTION 'Solo el superusuario puede cambiar su propia cuenta' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER usuarios_proteger_superusuario BEFORE UPDATE ON tt.usuarios FOR EACH ROW
  WHEN (OLD.superusuario) EXECUTE FUNCTION tt.proteger_superusuario();

CREATE FUNCTION tt.es_superusuario() RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tt.usuarios WHERE id = tt.usuario_actual() AND empresa_id = tt.empresa_actual() AND superusuario)
$$;

CREATE FUNCTION tt.permitir_vehiculo() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.rol_actual() = 'administrador' AND NOT tt.es_superusuario()
     AND NOT (SELECT admin_agrega_vehiculos FROM tt.empresas WHERE id = NEW.empresa_id) THEN
    RAISE EXCEPTION 'El superusuario de su empresa no permite que los administradores agreguen vehículos' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER vehiculos_permitir BEFORE INSERT ON tt.vehiculos FOR EACH ROW EXECUTE FUNCTION tt.permitir_vehiculo();
CREATE TRIGGER vehiculos_permitir_reactivar BEFORE UPDATE ON tt.vehiculos FOR EACH ROW
  WHEN (NEW.activo AND NOT OLD.activo) EXECUTE FUNCTION tt.permitir_vehiculo();

CREATE FUNCTION tt.permitir_ajuste() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF tt.usuario_actual() IS NOT NULL AND NOT tt.es_superusuario() THEN
    RAISE EXCEPTION 'Solo el superusuario de la empresa puede cambiar este permiso' USING ERRCODE = 'TT403';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER empresas_permitir_ajuste BEFORE UPDATE ON tt.empresas FOR EACH ROW
  WHEN (NEW.admin_agrega_vehiculos IS DISTINCT FROM OLD.admin_agrega_vehiculos) EXECUTE FUNCTION tt.permitir_ajuste();

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
    -- Los inventarios van todos: se comparan de un año a otro.
    UNION ALL SELECT 'inventarios', seq, to_jsonb(x) FROM tt.inventarios x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       inv AS (DELETE FROM tt.inventarios WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

-- Facturas de compra (CAM-29): una factura agrupa los repuestos y gastos que llegaron juntos, con su IVA aparte, cómo se
-- pagó y qué tipo de soporte es. Los datos son para el contador: Tractotag no envía nada a la DIAN.
CREATE TABLE tt.facturas_compra (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  proveedor_id     uuid REFERENCES tt.proveedores(id), -- NULL solo en las que salieron de datos viejos sin proveedor
  numero           text NOT NULL CHECK (char_length(btrim(numero)) BETWEEN 1 AND 60),
  fecha            date NOT NULL,
  -- NULL: no se sabe todavía. 'ninguno': se compró sin soporte.
  tipo_soporte     text CHECK (tipo_soporte IN ('factura_electronica', 'pos_electronico', 'documento_soporte', 'cuenta_de_cobro', 'ninguno')),
  codigo_unico     text CHECK (codigo_unico ~ '^[0-9A-Za-z]{1,120}$'), -- CUFE o CUDS
  subtotal_cop     numeric(14, 2) CHECK (subtotal_cop >= 0),
  iva_cop          numeric(14, 2) CHECK (iva_cop >= 0),
  total_cop        numeric(14, 2) CHECK (total_cop >= 0),
  forma_pago       text CHECK (forma_pago IN ('efectivo', 'transferencia', 'tarjeta', 'cheque', 'credito')),
  retencion_cop    numeric(14, 2) CHECK (retencion_cop >= 0), -- la anota quien paga; la app no la calcula
  anulado_por      uuid REFERENCES tt.usuarios(id),
  motivo_anulacion text,
  creado_por       uuid REFERENCES tt.usuarios(id),
  creado_en        timestamptz NOT NULL DEFAULT now(),
  actualizado_en   timestamptz NOT NULL DEFAULT now(),
  seq              bigint NOT NULL DEFAULT nextval('tt.sync_seq'),
  CHECK (anulado_por IS NULL OR motivo_anulacion IS NOT NULL),
  CHECK (subtotal_cop IS NULL OR iva_cop IS NULL OR total_cop IS NULL OR subtotal_cop + iva_cop = total_cop)
);
CREATE INDEX facturas_compra_proveedor ON tt.facturas_compra (empresa_id, proveedor_id, fecha DESC);
ALTER TABLE tt.facturas_compra ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.facturas_compra FORCE ROW LEVEL SECURITY;
CREATE POLICY facturas_compra_empresa ON tt.facturas_compra USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER a0_ordenar_sync BEFORE INSERT OR UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.ordenar_sync();
CREATE TRIGGER facturas_compra_tocar BEFORE UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.tocar_fila();
CREATE TRIGGER facturas_compra_bitacora AFTER INSERT OR UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER facturas_compra_ediciones AFTER UPDATE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.anotar_ediciones();
CREATE TRIGGER facturas_compra_sin_borrado BEFORE DELETE ON tt.facturas_compra FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();
CREATE INDEX facturas_compra_sync ON tt.facturas_compra (empresa_id, seq);

-- Repuestos y gastos apuntan a su factura. El texto viejo se queda para los celulares que no se han actualizado.
ALTER TABLE tt.piezas ADD COLUMN factura_compra_id uuid REFERENCES tt.facturas_compra(id);
ALTER TABLE tt.gastos ADD COLUMN factura_compra_id uuid REFERENCES tt.facturas_compra(id);
ALTER TABLE tt.gastos ADD COLUMN proveedor_id uuid REFERENCES tt.proveedores(id);
CREATE INDEX piezas_factura_compra ON tt.piezas (factura_compra_id) WHERE factura_compra_id IS NOT NULL;
CREATE INDEX gastos_factura_compra ON tt.gastos (factura_compra_id) WHERE factura_compra_id IS NOT NULL;

-- Lo que pide el formato 1001 de la exógena de cada tercero (ver docs/lo-que-pide-la-dian.md, sección 3).
ALTER TABLE tt.proveedores ADD COLUMN tipo_documento text CHECK (tipo_documento IN ('nit', 'cedula', 'cedula_extranjeria', 'pasaporte', 'otro'));
ALTER TABLE tt.proveedores ADD COLUMN dv smallint CHECK (dv BETWEEN 0 AND 9);
ALTER TABLE tt.proveedores ADD COLUMN direccion text CHECK (char_length(direccion) <= 200);
ALTER TABLE tt.proveedores ADD COLUMN municipio text CHECK (char_length(municipio) <= 80);
ALTER TABLE tt.proveedores ADD COLUMN pais text CHECK (char_length(pais) <= 60);

-- La UVT de cada año, para avisar de un pago en efectivo que no se acepta como costo (artículo 771-5, desde 100 UVT).
-- La escribe el dueño del proyecto cada año. La app tiene la misma tabla en lib/core/domain/uvt.dart.
CREATE TABLE tt.uvt (
  ano    int PRIMARY KEY CHECK (ano BETWEEN 2020 AND 2100),
  valor  int NOT NULL CHECK (valor > 0),
  fuente text NOT NULL
);
INSERT INTO tt.uvt (ano, valor, fuente) VALUES
  (2026, 52374, 'Según prensa; confirmar con la resolución de la DIAN'),
  (2027, 55673, 'Resolución DIAN 000045 de 2026, según prensa');

CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'facturas_compra' AND p_operacion NOT IN ('insert', 'update', 'anular') THEN
      'operación no soportada para facturas_compra'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios', 'facturas_compra') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura', 'factura_compra_id'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
    -- CAM-29: las facturas de los últimos 12 meses y las de repuestos que siguen en uso, solo para quien ve costos.
    UNION ALL SELECT 'facturas_compra', seq, to_jsonb(x) FROM tt.facturas_compra x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date OR EXISTS (
                  SELECT 1 FROM tt.piezas p WHERE p.factura_compra_id = x.id AND p.estado IN ('en_bodega', 'instalada')))
    -- Los inventarios van todos: se comparan de un año a otro.
    UNION ALL SELECT 'inventarios', seq, to_jsonb(x) FROM tt.inventarios x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;

CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       fc AS (DELETE FROM tt.facturas_compra WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       inv AS (DELETE FROM tt.inventarios WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;


-- Mecánico externo por trabajo (CAM-30, docs/plan-mecanico-externo.md). Lo que tiene permisos es el trabajo, no la persona:
-- el jefe de taller o el administrador lo abre sobre un vehículo, la app da un código de un solo uso, el mecánico entra con él,
-- ve solo ese vehículo, manda su cotización con fotos y novedades, y quien lo llamó la aprueba o la rechaza.
-- El externo no sincroniza: todo lo suyo va en línea, por funciones de este archivo.

-- 1. Permisos como listas de roles permitidos (parte 1 del plan). sync_regla y sync_pull trataban aparte solo al conductor:
--    cualquier otro rol recibía y escribía como un técnico o un jefe.
CREATE OR REPLACE FUNCTION tt.sync_regla(p_tabla text, p_operacion text, p_rol text) RETURNS text
LANGUAGE sql STABLE AS $$
  SELECT CASE
    -- Solo estos cuatro roles sincronizan. Un rol nuevo (el mecánico externo, CAM-30) queda fuera hasta que se diga qué ve.
    WHEN p_rol IS NULL OR p_rol NOT IN ('conductor', 'tecnico', 'jefe_taller', 'administrador') THEN 'tu rol no sincroniza'
    -- Operaciones que admite cada tabla
    WHEN p_tabla IN ('intervenciones', 'lecturas_km', 'gastos', 'inventarios') AND p_operacion NOT IN ('insert', 'anular') THEN
      'RN-09: los hechos no se modifican, se anulan'
    WHEN p_tabla IN ('instalaciones', 'acoples') AND p_operacion NOT IN ('insert', 'cerrar') THEN
      'RN-09: solo se insertan o se cierran'
    WHEN p_tabla = 'facturas_compra' AND p_operacion NOT IN ('insert', 'update', 'anular') THEN
      'operación no soportada para facturas_compra'
    WHEN p_tabla = 'fotos' AND p_operacion <> 'insert'
      OR p_tabla IN ('novedades', 'vehiculos', 'piezas', 'tareas_programadas', 'proveedores', 'tipos_pieza', 'plantillas_tarea',
                     'documentos', 'solicitudes', 'precios_repuesto')
         AND p_operacion NOT IN ('insert', 'update') THEN
      'operación no soportada para ' || p_tabla
    -- Permisos por rol (matriz de requerimientos, "Roles y permisos")
    WHEN p_tabla IN ('lecturas_km', 'fotos') THEN NULL
    WHEN p_tabla = 'novedades' THEN
      CASE WHEN p_operacion = 'update' AND p_rol NOT IN ('tecnico', 'jefe_taller') THEN 'solo técnico o jefe de taller'
           WHEN p_rol IN ('conductor', 'tecnico', 'jefe_taller') THEN NULL ELSE 'tu rol no reporta novedades' END
    WHEN p_tabla IN ('intervenciones', 'instalaciones') THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller') THEN NULL ELSE 'solo técnico o jefe de taller' END
    WHEN p_tabla = 'acoples' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no cambia acoples' END
    WHEN p_tabla = 'solicitudes' AND p_operacion = 'insert' THEN
      CASE WHEN p_rol IN ('tecnico', 'jefe_taller', 'administrador') THEN NULL ELSE 'tu rol no pide compras' END
    WHEN p_tabla IN ('vehiculos', 'piezas', 'proveedores', 'tareas_programadas', 'documentos', 'solicitudes', 'gastos', 'precios_repuesto', 'inventarios', 'facturas_compra') THEN
      CASE WHEN p_rol IN ('jefe_taller', 'administrador') THEN NULL ELSE 'solo jefe de taller o administrador' END
    WHEN p_tabla IN ('tipos_pieza', 'plantillas_tarea') THEN
      CASE WHEN p_rol = 'administrador' OR p_rol = 'jefe_taller' AND tt.es_individual() THEN NULL ELSE 'solo administrador' END
    ELSE 'tabla no sincronizable: ' || coalesce(p_tabla, '(vacía)')
  END
$$;

CREATE OR REPLACE FUNCTION tt.sync_pull(p_cursor bigint, p_limite int) RETURNS jsonb
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  empresa uuid := tt.empresa_actual();
  v_cambios jsonb; total int; ultimo bigint;
  -- El conductor no recibe costos, proveedores ni datos de contacto de sus compañeros.
  conductor boolean := coalesce(tt.rol_actual() = 'conductor', false);
  ocultas text[] := CASE WHEN tt.rol_actual() = 'conductor'
                         THEN ARRAY['costo_cop', 'proveedor_id', 'correo', 'telefono', 'factura', 'factura_compra_id'] ELSE '{}' END;
  mios uuid[];               -- vehículos del conductor y sus remolques
  dispositivo uuid := nullif(current_setting('app.dispositivo_id', true), '')::uuid;
  carga bigint := 0;         -- seq del servidor cuando este celular hizo su carga inicial
  acceso bigint;             -- seq del último cambio en lo que este usuario puede ver
  corte timestamptz := now() - interval '12 months';
BEGIN
  IF empresa IS NULL THEN RAISE EXCEPTION 'sesión sin empresa' USING ERRCODE = 'TT401'; END IF;
  -- Lista de roles permitidos: los que no están, como el mecánico externo (CAM-30), no reciben nada.
  IF coalesce(tt.rol_actual(), '') NOT IN ('conductor', 'tecnico', 'jefe_taller', 'administrador') THEN
    RAISE EXCEPTION 'tu rol no sincroniza' USING ERRCODE = 'TT403';
  END IF;
  IF p_cursor IS NULL OR p_cursor < 0 OR p_limite IS NULL OR p_limite NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'cursor >= 0 y límite entre 1 y 2000' USING ERRCODE = 'TT400';
  END IF;

  -- Espera a que terminen las escrituras en curso de la empresa (ver ordenar_sync).
  PERFORM pg_advisory_xact_lock(7474, tt.llave_candado_sync(empresa));

  IF dispositivo IS NOT NULL THEN
    IF p_cursor = 0 THEN
      carga := coalesce(pg_sequence_last_value('tt.sync_seq'), 0);
      UPDATE tt.dispositivos SET carga_seq = carga WHERE id = dispositivo;
    ELSE
      SELECT d.carga_seq, u.acceso_seq INTO carga, acceso
      FROM tt.dispositivos d JOIN tt.usuarios u ON u.id = tt.usuario_actual() WHERE d.id = dispositivo;
      -- Cambió el rol o el vehículo asignado: hay filas viejas que el cursor ya pasó y otras que sobran.
      IF acceso > carga THEN
        RAISE EXCEPTION 'cambió lo que puedes ver; haz una carga inicial con cursor=0' USING ERRCODE = 'TT410';
      END IF;
      carga := coalesce(carga, 0);
    END IF;
  END IF;
  IF conductor THEN mios := ARRAY(SELECT tt.vehiculos_de_conductor(tt.usuario_actual())); END IF;

  -- Historial: de lo que ya existía en la carga inicial solo van los últimos 12 meses (lo anterior se
  -- consulta en línea). Lo que llega después se envía siempre, sin importar su fecha.
  WITH todas AS (
              SELECT 'empresas' AS tabla, seq, to_jsonb(x) AS fila FROM tt.empresas x WHERE seq > p_cursor
    UNION ALL SELECT 'usuarios', seq, to_jsonb(x) - ARRAY['hash_clave', 'acceso_seq'] - ocultas FROM tt.usuarios x WHERE seq > p_cursor
    UNION ALL SELECT 'vehiculos', seq, to_jsonb(x) FROM tt.vehiculos x WHERE seq > p_cursor AND (NOT conductor OR x.id = ANY (mios))
    UNION ALL SELECT 'acoples', seq, to_jsonb(x) FROM tt.acoples x WHERE seq > p_cursor AND (NOT conductor OR x.tracto_id = ANY (mios))
    UNION ALL SELECT 'posiciones', seq, to_jsonb(x) FROM tt.posiciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
    UNION ALL SELECT 'lecturas_km', seq, to_jsonb(x) FROM tt.lecturas_km x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.leido_en > corte)
    UNION ALL SELECT 'tipos_pieza', seq, to_jsonb(x) FROM tt.tipos_pieza x WHERE seq > p_cursor
    UNION ALL SELECT 'plantillas_tarea', seq, to_jsonb(x) FROM tt.plantillas_tarea x WHERE seq > p_cursor
    UNION ALL SELECT 'proveedores', seq, to_jsonb(x) FROM tt.proveedores x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'precios_repuesto', seq, to_jsonb(x) FROM tt.precios_repuesto x WHERE seq > p_cursor AND NOT conductor
    UNION ALL SELECT 'piezas', seq, to_jsonb(x) - ocultas FROM tt.piezas x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.instalaciones i JOIN tt.posiciones p ON p.id = i.posicion_id
                WHERE i.pieza_id = x.id AND p.vehiculo_id = ANY (mios)))
    UNION ALL SELECT 'instalaciones', seq, to_jsonb(x) FROM tt.instalaciones x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.posiciones p WHERE p.id = x.posicion_id AND p.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.hasta IS NULL OR x.hasta > corte)
    UNION ALL SELECT 'tareas_programadas', seq, to_jsonb(x) FROM tt.tareas_programadas x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado IN ('pendiente', 'asignada') OR x.creado_en > corte)
    UNION ALL SELECT 'intervenciones', seq, to_jsonb(x) FROM tt.intervenciones x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.realizado_en > corte)
    UNION ALL SELECT 'novedades', seq, to_jsonb(x) FROM tt.novedades x WHERE seq > p_cursor AND (NOT conductor OR x.vehiculo_id = ANY (mios))
                AND (seq > carga OR x.estado <> 'cerrada' OR x.reportado_en > corte)
    UNION ALL SELECT 'fotos', seq, to_jsonb(x) FROM tt.fotos x WHERE seq > p_cursor AND (NOT conductor OR EXISTS (
                SELECT 1 FROM tt.intervenciones i WHERE i.id = x.intervencion_id AND i.vehiculo_id = ANY (mios)
                UNION ALL SELECT 1 FROM tt.novedades n WHERE n.id = x.novedad_id AND n.vehiculo_id = ANY (mios)))
                AND (seq > carga OR x.tomada_en > corte)
    -- El conductor ve los papeles de su vehículo y los suyos; el técnico, los de los vehículos.
    UNION ALL SELECT 'documentos', seq, to_jsonb(x) FROM tt.documentos x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN x.vehiculo_id = ANY (mios) OR x.usuario_id = tt.usuario_actual()
                WHEN 'tecnico' THEN x.vehiculo_id IS NOT NULL ELSE true END
    UNION ALL SELECT 'solicitudes', seq, to_jsonb(x) FROM tt.solicitudes x WHERE seq > p_cursor AND CASE tt.rol_actual()
                WHEN 'conductor' THEN false WHEN 'tecnico' THEN x.pedido_por = tt.usuario_actual() ELSE true END
                AND (seq > carga OR x.estado IN ('pendiente', 'aprobada') OR x.creado_en > corte)
    UNION ALL SELECT 'gastos', seq, to_jsonb(x) FROM tt.gastos x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date)
    -- CAM-29: las facturas de los últimos 12 meses y las de repuestos que siguen en uso, solo para quien ve costos.
    UNION ALL SELECT 'facturas_compra', seq, to_jsonb(x) FROM tt.facturas_compra x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
                AND (seq > carga OR x.fecha > corte::date OR EXISTS (
                  SELECT 1 FROM tt.piezas p WHERE p.factura_compra_id = x.id AND p.estado IN ('en_bodega', 'instalada')))
    -- Los inventarios van todos: se comparan de un año a otro.
    UNION ALL SELECT 'inventarios', seq, to_jsonb(x) FROM tt.inventarios x WHERE seq > p_cursor AND tt.rol_actual() IN ('jefe_taller', 'administrador')
    ORDER BY seq
    LIMIT p_limite + 1
  ), numeradas AS (
    SELECT tabla, seq, fila, row_number() OVER (ORDER BY seq) AS n FROM todas
  ), pagina AS (
    SELECT * FROM numeradas WHERE n <= p_limite
  ), por_tabla AS (
    SELECT tabla, jsonb_agg(fila ORDER BY seq) AS filas FROM pagina GROUP BY tabla
  )
  SELECT (SELECT coalesce(jsonb_object_agg(tabla, filas), '{}') FROM por_tabla),
         (SELECT count(*) FROM numeradas),
         (SELECT max(seq) FROM pagina)
  INTO v_cambios, total, ultimo;

  RETURN jsonb_build_object('cambios', v_cambios,
                            'siguiente_cursor', coalesce(ultimo, p_cursor),
                            'hay_mas', total > p_limite);
END $$;


-- 2. El trabajo externo.
CREATE TABLE tt.trabajos_externos (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  vehiculo_id      uuid NOT NULL REFERENCES tt.vehiculos(id),
  descripcion      text NOT NULL CHECK (char_length(btrim(descripcion)) BETWEEN 3 AND 500), -- qué va a hacer, en palabras del jefe
  nombre           text NOT NULL CHECK (char_length(btrim(nombre)) BETWEEN 2 AND 120),      -- del mecánico o su taller
  celular          text NOT NULL CHECK (celular ~ '^\+?[0-9]{7,15}$'),                     -- a donde se le manda el código
  mecanico_id      uuid REFERENCES tt.usuarios(id),  -- su usuario, con rol externo; nace al usar el código
  codigo_huella    text UNIQUE,                      -- HMAC del código con la clave del servidor; NULL una vez usado
  codigo_vence_en  timestamptz,
  dias             smallint NOT NULL DEFAULT 3 CHECK (dias BETWEEN 1 AND 30),
  activado_en      timestamptz,
  vence_en         timestamptz,
  estado           text NOT NULL DEFAULT 'invitado' CHECK (estado IN ('invitado', 'activo', 'terminado', 'quitado')),
  aviso_terminado  timestamptz,                      -- el mecánico tocó "Terminé"; la cuenta sigue hasta que el jefe cierre
  creado_por       uuid NOT NULL REFERENCES tt.usuarios(id),
  creado_en        timestamptz NOT NULL DEFAULT now(),
  cerrado_por      uuid REFERENCES tt.usuarios(id),
  cerrado_en       timestamptz,
  motivo_cierre    text CHECK (char_length(motivo_cierre) <= 300),
  actualizado_en   timestamptz NOT NULL DEFAULT now(),
  CHECK (estado IN ('invitado', 'quitado') OR mecanico_id IS NOT NULL AND activado_en IS NOT NULL AND vence_en IS NOT NULL),
  CHECK (estado IN ('invitado', 'activo') OR cerrado_en IS NOT NULL),
  CHECK (estado = 'invitado' OR codigo_huella IS NULL),
  CHECK (vence_en IS NULL OR vence_en <= activado_en + interval '30 days')
);
CREATE UNIQUE INDEX trabajos_externos_mecanico ON tt.trabajos_externos (mecanico_id) WHERE mecanico_id IS NOT NULL;
CREATE INDEX trabajos_externos_empresa ON tt.trabajos_externos (empresa_id, creado_en DESC);
ALTER TABLE tt.trabajos_externos ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.trabajos_externos FORCE ROW LEVEL SECURITY;
CREATE POLICY trabajos_externos_empresa ON tt.trabajos_externos
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER trabajos_externos_bitacora AFTER INSERT OR UPDATE ON tt.trabajos_externos
  FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER trabajos_externos_sin_borrado BEFORE DELETE ON tt.trabajos_externos
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Lo que el mecánico cobraría. Una sola por decidir en cada trabajo: la nueva reemplaza a la anterior.
CREATE TABLE tt.cotizaciones_externas (
  id               uuid PRIMARY KEY DEFAULT tt.uuid_v7(),
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  trabajo_id       uuid NOT NULL REFERENCES tt.trabajos_externos(id),
  mano_obra_cop    numeric(14, 2) NOT NULL CHECK (mano_obra_cop >= 0),
  repuestos_cop    numeric(14, 2) NOT NULL CHECK (repuestos_cop >= 0),
  detalle          text CHECK (char_length(detalle) <= 2000),  -- qué repuestos y qué hará, en sus palabras
  dias_estimados   smallint CHECK (dias_estimados BETWEEN 0 AND 90),
  novedades        uuid[] NOT NULL DEFAULT '{}',              -- las que reportó con ella, en tt.novedades
  estado           text NOT NULL DEFAULT 'enviada' CHECK (estado IN ('enviada', 'aprobada', 'rechazada', 'reemplazada')),
  enviada_por      uuid NOT NULL REFERENCES tt.usuarios(id),
  enviada_en       timestamptz NOT NULL DEFAULT now(),
  decidida_por     uuid REFERENCES tt.usuarios(id),
  decidida_en      timestamptz,
  motivo           text CHECK (char_length(motivo) <= 300),
  CHECK (mano_obra_cop + repuestos_cop > 0),
  CHECK (estado <> 'rechazada' OR char_length(btrim(motivo)) > 0),
  CHECK ((estado IN ('aprobada', 'rechazada')) = (decidida_en IS NOT NULL AND decidida_por IS NOT NULL))
);
CREATE UNIQUE INDEX cotizaciones_externas_por_decidir ON tt.cotizaciones_externas (trabajo_id) WHERE estado = 'enviada';
CREATE INDEX cotizaciones_externas_trabajo ON tt.cotizaciones_externas (trabajo_id, enviada_en DESC);
ALTER TABLE tt.cotizaciones_externas ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.cotizaciones_externas FORCE ROW LEVEL SECURITY;
CREATE POLICY cotizaciones_externas_empresa ON tt.cotizaciones_externas
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER cotizaciones_externas_bitacora AFTER INSERT OR UPDATE ON tt.cotizaciones_externas
  FOR EACH ROW EXECUTE FUNCTION tt.registrar_bitacora();
CREATE TRIGGER cotizaciones_externas_sin_borrado BEFORE DELETE ON tt.cotizaciones_externas
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Fotos del mecánico. Van aparte de tt.fotos porque no se sincronizan: se ven en línea, desde el trabajo.
CREATE TABLE tt.fotos_externas (
  id               uuid PRIMARY KEY,                 -- la genera el celular
  empresa_id       uuid NOT NULL REFERENCES tt.empresas(id),
  trabajo_id       uuid NOT NULL REFERENCES tt.trabajos_externos(id),
  cotizacion_id    uuid REFERENCES tt.cotizaciones_externas(id),
  ruta             text NOT NULL,                    -- '<empresa_id>/externos/<trabajo_id>/<foto_id>.jpg'
  bytes            int CHECK (bytes > 0),
  subida           boolean NOT NULL DEFAULT false,
  creado_en        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX fotos_externas_trabajo ON tt.fotos_externas (trabajo_id);
ALTER TABLE tt.fotos_externas ENABLE ROW LEVEL SECURITY;
ALTER TABLE tt.fotos_externas FORCE ROW LEVEL SECURITY;
CREATE POLICY fotos_externas_empresa ON tt.fotos_externas
  USING (empresa_id = tt.empresa_actual()) WITH CHECK (empresa_id = tt.empresa_actual());
CREATE TRIGGER fotos_externas_sin_borrado BEFORE DELETE ON tt.fotos_externas
  FOR EACH ROW EXECUTE FUNCTION tt.prohibir_borrado();

-- Su usuario no guarda el celular: queda en el trabajo, que solo ve quien lo llamó. Así no llega a los celulares de la empresa
-- ni choca con el teléfono de un empleado.
ALTER TABLE tt.usuarios DROP CONSTRAINT usuarios_contacto,
  ADD CONSTRAINT usuarios_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL OR borrado_en IS NOT NULL OR rol = 'externo');

-- 3. Quién llama a un externo: el jefe de taller o el administrador. Con el plan individual también (la persona es jefe).
CREATE FUNCTION tt.exigir_llama_externos() RETURNS void
LANGUAGE plpgsql STABLE AS $$
BEGIN
  IF coalesce(tt.rol_actual(), '') NOT IN ('jefe_taller', 'administrador') THEN
    RAISE EXCEPTION 'Solo el jefe de taller o el administrador manejan mecánicos externos' USING ERRCODE = 'TT403';
  END IF;
END $$;

-- El trabajo del externo de la sesión, solo si sigue activo y no ha vencido. El vencimiento lo revisa la base en cada
-- petición, no el celular.
CREATE FUNCTION tt.trabajo_de_externo() RETURNS tt.trabajos_externos
LANGUAGE plpgsql STABLE AS $$
DECLARE t tt.trabajos_externos;
BEGIN
  IF tt.rol_actual() IS DISTINCT FROM 'externo' THEN
    RAISE EXCEPTION 'Esto es solo para el mecánico externo' USING ERRCODE = 'TT403';
  END IF;
  SELECT * INTO t FROM tt.trabajos_externos WHERE mecanico_id = tt.usuario_actual() AND estado = 'activo' AND vence_en > now();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Su trabajo ya terminó o venció. Si falta algo, pida a quien lo llamó un código nuevo.' USING ERRCODE = 'TT401';
  END IF;
  RETURN t;
END $$;

-- Lo que ve un externo: el vehículo de su trabajo, mientras esté activo. Sin remolques.
CREATE FUNCTION tt.vehiculos_de_externo(p_usuario uuid) RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
  SELECT t.vehiculo_id FROM tt.trabajos_externos t
  WHERE t.mecanico_id = p_usuario AND t.estado = 'activo' AND t.vence_en > now()
$$;

-- El jefe abre el trabajo. p_huella es el HMAC del código que la API le muestra una sola vez.
CREATE FUNCTION tt.crear_trabajo_externo(p_vehiculo uuid, p_descripcion text, p_nombre text, p_celular text, p_dias int, p_huella text)
RETURNS uuid
LANGUAGE plpgsql AS $$
DECLARE id uuid;
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF NOT EXISTS (SELECT 1 FROM tt.vehiculos WHERE vehiculos.id = p_vehiculo AND activo) THEN
    RAISE EXCEPTION 'El vehículo no existe o está dado de baja' USING ERRCODE = 'TT400';
  END IF;
  -- Tractotag cobra por vehículo y no por persona: el tope evita que los externos se usen como usuarios sin costo.
  PERFORM 1 FROM tt.empresas WHERE empresas.id = tt.empresa_actual() FOR UPDATE;
  IF (SELECT count(*) FROM tt.trabajos_externos t WHERE t.estado = 'invitado' AND t.codigo_vence_en > now()
        OR t.estado = 'activo' AND t.vence_en > now()) >= 20 THEN
    RAISE EXCEPTION 'Ya hay 20 trabajos externos abiertos. Termine alguno antes de abrir otro.' USING ERRCODE = 'TT422';
  END IF;
  INSERT INTO tt.trabajos_externos (empresa_id, vehiculo_id, descripcion, nombre, celular, dias, codigo_huella, codigo_vence_en, creado_por)
  VALUES (tt.empresa_actual(), p_vehiculo, btrim(p_descripcion), btrim(p_nombre), p_celular, coalesce(p_dias, 3), p_huella,
          now() + interval '24 hours', tt.usuario_actual())
  RETURNING trabajos_externos.id INTO id;
  RETURN id;
END $$;

-- Otro código para un trabajo que nadie ha activado (el primero se perdió o venció). El anterior deja de servir.
CREATE FUNCTION tt.nuevo_codigo_externo(p_trabajo uuid, p_huella text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.exigir_llama_externos();
  UPDATE tt.trabajos_externos SET codigo_huella = p_huella, codigo_vence_en = now() + interval '24 hours', actualizado_en = now()
  WHERE id = p_trabajo AND estado = 'invitado';
  IF NOT FOUND THEN RAISE EXCEPTION 'Ese trabajo ya se activó o se cerró' USING ERRCODE = 'TT409'; END IF;
END $$;

-- El mecánico usa el código. Todavía no hay sesión: corre como el dueño de las tablas, igual que el login.
-- El código sirve una vez y durante 24 horas. Crea su usuario (sin contraseña: la sesión queda atada al celular).
CREATE FUNCTION tt.activar_trabajo_externo(p_huella text)
RETURNS TABLE (usuario_id uuid, empresa_id uuid, nombre text, vence_en timestamptz)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE t tt.trabajos_externos; u uuid;
BEGIN
  IF p_huella IS NULL THEN RETURN; END IF;
  SELECT * INTO t FROM tt.trabajos_externos x
  WHERE x.codigo_huella = p_huella AND x.estado = 'invitado' AND x.codigo_vence_en > now() FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;
  PERFORM set_config('app.empresa_id', t.empresa_id::text, true);
  INSERT INTO tt.usuarios (empresa_id, nombre, rol, acepto_politica)
  VALUES (t.empresa_id, t.nombre, 'externo', now())
  RETURNING id INTO u;
  PERFORM set_config('app.usuario_id', u::text, true);
  UPDATE tt.trabajos_externos x
  SET estado = 'activo', mecanico_id = u, codigo_huella = NULL, activado_en = now(), vence_en = now() + make_interval(days => t.dias),
      actualizado_en = now()
  WHERE x.id = t.id;
  RETURN QUERY SELECT u, t.empresa_id, t.nombre, now() + make_interval(days => t.dias);
END $$;

-- El jefe cierra el trabajo (o quita una invitación que nadie usó). Se cierran las sesiones del mecánico de inmediato.
CREATE FUNCTION tt.terminar_trabajo_externo(p_trabajo uuid, p_motivo text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos;
BEGIN
  PERFORM tt.exigir_llama_externos();
  SELECT * INTO t FROM tt.trabajos_externos WHERE id = p_trabajo FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'El trabajo no existe' USING ERRCODE = 'TT400'; END IF;
  IF t.estado NOT IN ('invitado', 'activo') THEN RAISE EXCEPTION 'Ese trabajo ya está cerrado' USING ERRCODE = 'TT409'; END IF;
  UPDATE tt.trabajos_externos
  SET estado = CASE WHEN t.estado = 'invitado' THEN 'quitado' ELSE 'terminado' END, codigo_huella = NULL,
      cerrado_por = tt.usuario_actual(), cerrado_en = now(), motivo_cierre = nullif(btrim(p_motivo), ''), actualizado_en = now()
  WHERE id = p_trabajo;
  IF t.mecanico_id IS NOT NULL THEN
    UPDATE tt.usuarios SET activo = false WHERE id = t.mecanico_id;
    UPDATE tt.refresh_tokens SET revocado_en = now() WHERE usuario_id = t.mecanico_id AND revocado_en IS NULL;
    -- La que quedó sin decidir no se puede aprobar después.
    UPDATE tt.cotizaciones_externas SET estado = 'reemplazada' WHERE trabajo_id = p_trabajo AND estado = 'enviada';
  END IF;
END $$;

-- Más días para un trabajo activo o vencido, hasta 30 desde que se activó.
CREATE FUNCTION tt.alargar_trabajo_externo(p_trabajo uuid, p_dias int) RETURNS timestamptz
LANGUAGE plpgsql AS $$
DECLARE hasta timestamptz;
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF p_dias IS NULL OR p_dias NOT BETWEEN 1 AND 30 THEN RAISE EXCEPTION 'Entre 1 y 30 días' USING ERRCODE = 'TT400'; END IF;
  UPDATE tt.trabajos_externos SET vence_en = least(greatest(vence_en, now()) + make_interval(days => p_dias), activado_en + interval '30 days'),
                                  actualizado_en = now()
  WHERE id = p_trabajo AND estado = 'activo'
  RETURNING vence_en INTO hasta;
  IF NOT FOUND THEN RAISE EXCEPTION 'Solo se alarga un trabajo activo' USING ERRCODE = 'TT409'; END IF;
  IF hasta <= now() THEN RAISE EXCEPTION 'Ya pasaron los 30 días del trabajo. Abra uno nuevo.' USING ERRCODE = 'TT422'; END IF;
  RETURN hasta;
END $$;

-- El mecánico anuncia una foto antes de subirla. Devuelve la ruta; el archivo lo marca subido la API al recibirlo.
CREATE FUNCTION tt.foto_externa(p_foto uuid) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos := tt.trabajo_de_externo(); r text;
BEGIN
  IF (SELECT count(*) FROM tt.fotos_externas WHERE trabajo_id = t.id) >= 40 THEN
    RAISE EXCEPTION 'Ya subió 40 fotos en este trabajo' USING ERRCODE = 'TT422';
  END IF;
  r := t.empresa_id || '/externos/' || t.id || '/' || p_foto || '.jpg';
  INSERT INTO tt.fotos_externas (id, empresa_id, trabajo_id, ruta) VALUES (p_foto, t.empresa_id, t.id, r)
  ON CONFLICT (id) DO NOTHING;
  IF NOT EXISTS (SELECT 1 FROM tt.fotos_externas WHERE id = p_foto AND trabajo_id = t.id AND NOT subida) THEN
    RAISE EXCEPTION 'Esa foto ya se subió' USING ERRCODE = 'TT409';
  END IF;
  RETURN r;
END $$;

-- El mecánico manda su cotización. Las novedades que escribe quedan en el vehículo como cualquier otra (las ve la empresa al
-- sincronizar) y las fotos, ya subidas, quedan con la cotización. Una nueva reemplaza a la que esperaba decisión.
CREATE FUNCTION tt.enviar_cotizacion(p_id uuid, p_mano_obra numeric, p_repuestos numeric, p_detalle text, p_dias int,
                                     p_novedades text[], p_fotos uuid[]) RETURNS uuid
LANGUAGE plpgsql AS $$
DECLARE
  t tt.trabajos_externos := tt.trabajo_de_externo();
  km int;
  nuevas uuid[] := '{}';
  n text;
  nid uuid;
BEGIN
  IF EXISTS (SELECT 1 FROM tt.cotizaciones_externas WHERE id = p_id) THEN
    RETURN p_id; -- el mismo envío repetido por falta de señal
  END IF;
  IF coalesce(array_length(p_novedades, 1), 0) > 10 OR coalesce(array_length(p_fotos, 1), 0) > 10 THEN
    RAISE EXCEPTION 'Hasta 10 novedades y 10 fotos por cotización' USING ERRCODE = 'TT400';
  END IF;
  IF EXISTS (SELECT 1 FROM unnest(coalesce(p_fotos, '{}')) f
             WHERE NOT EXISTS (SELECT 1 FROM tt.fotos_externas x WHERE x.id = f AND x.trabajo_id = t.id AND x.subida AND x.cotizacion_id IS NULL)) THEN
    RAISE EXCEPTION 'Alguna foto no se ha subido o ya va en otra cotización' USING ERRCODE = 'TT409';
  END IF;
  SELECT km_actual INTO km FROM tt.vehiculos WHERE id = t.vehiculo_id;
  FOREACH n IN ARRAY coalesce(p_novedades, '{}') LOOP
    CONTINUE WHEN btrim(coalesce(n, '')) = '';
    IF char_length(n) > 500 THEN RAISE EXCEPTION 'Cada novedad tiene hasta 500 letras' USING ERRCODE = 'TT400'; END IF;
    INSERT INTO tt.novedades (empresa_id, vehiculo_id, descripcion, km, reportado_en, reportado_por)
    VALUES (t.empresa_id, t.vehiculo_id, btrim(n), km, now(), tt.usuario_actual())
    RETURNING id INTO nid;
    nuevas := nuevas || nid;
  END LOOP;
  UPDATE tt.cotizaciones_externas SET estado = 'reemplazada' WHERE trabajo_id = t.id AND estado = 'enviada';
  INSERT INTO tt.cotizaciones_externas (id, empresa_id, trabajo_id, mano_obra_cop, repuestos_cop, detalle, dias_estimados, novedades, enviada_por)
  VALUES (p_id, t.empresa_id, t.id, p_mano_obra, p_repuestos, nullif(btrim(p_detalle), ''), p_dias, nuevas, tt.usuario_actual());
  UPDATE tt.fotos_externas SET cotizacion_id = p_id WHERE id = ANY (coalesce(p_fotos, '{}'));
  RETURN p_id;
END $$;

-- El mecánico avisa que terminó. La cuenta sigue hasta que el jefe cierre o venza, por si falta una foto.
CREATE FUNCTION tt.avisar_externo_termino() RETURNS void
LANGUAGE plpgsql AS $$
DECLARE t tt.trabajos_externos := tt.trabajo_de_externo();
BEGIN
  UPDATE tt.trabajos_externos SET aviso_terminado = coalesce(aviso_terminado, now()), actualizado_en = now() WHERE id = t.id;
END $$;

-- Quien lo llamó aprueba o rechaza. Rechazar pide el motivo, que el mecánico ve.
CREATE FUNCTION tt.decidir_cotizacion(p_cotizacion uuid, p_aprobar boolean, p_motivo text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM tt.exigir_llama_externos();
  IF NOT p_aprobar AND btrim(coalesce(p_motivo, '')) = '' THEN
    RAISE EXCEPTION 'Escriba por qué la rechaza: el mecánico lo ve' USING ERRCODE = 'TT400';
  END IF;
  UPDATE tt.cotizaciones_externas
  SET estado = CASE WHEN p_aprobar THEN 'aprobada' ELSE 'rechazada' END, decidida_por = tt.usuario_actual(), decidida_en = now(),
      motivo = nullif(btrim(p_motivo), '')
  WHERE id = p_cotizacion AND estado = 'enviada';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Esa cotización ya se decidió o el mecánico mandó otra' USING ERRCODE = 'TT409';
  END IF;
END $$;

-- 4. Borrar la cuenta también borra los trabajos externos.
CREATE OR REPLACE FUNCTION tt.borrar_cuenta(p_alcance text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = tt, public, pg_temp AS $$
DECLARE
  e uuid := tt.empresa_actual();
  yo uuid := tt.usuario_actual();
  alcance text;
BEGIN
  PERFORM tt.bloquear_escritura(); -- dos administradores no se van a la vez
  alcance := tt.alcance_borrado();
  IF alcance IS NULL THEN RAISE EXCEPTION 'La cuenta ya no está activa' USING ERRCODE = 'TT401'; END IF;
  IF alcance IS DISTINCT FROM p_alcance THEN
    RAISE EXCEPTION 'Cambió lo que se borraría. Revíselo y confirme otra vez.' USING ERRCODE = 'TT409';
  END IF;

  IF alcance = 'persona' THEN
    PERFORM tt.quitar_datos(e, yo);
    RETURN;
  END IF;

  -- En una sola instrucción, para que las llaves foráneas se revisen al final y no importe el orden.
  PERFORM set_config('app.borrando_cuenta', e::text, true);
  WITH fe AS (DELETE FROM tt.fotos_externas WHERE empresa_id = e),
       ce AS (DELETE FROM tt.cotizaciones_externas WHERE empresa_id = e),
       te AS (DELETE FROM tt.trabajos_externos WHERE empresa_id = e),
       v AS (DELETE FROM tt.documentos WHERE empresa_id = e),
       w AS (DELETE FROM tt.solicitudes WHERE empresa_id = e),
       x AS (DELETE FROM tt.gastos WHERE empresa_id = e),
       fc AS (DELETE FROM tt.facturas_compra WHERE empresa_id = e),
       a AS (DELETE FROM tt.fotos WHERE empresa_id = e),
       b AS (DELETE FROM tt.novedades WHERE empresa_id = e),
       c AS (DELETE FROM tt.intervenciones WHERE empresa_id = e),
       d AS (DELETE FROM tt.tareas_programadas WHERE empresa_id = e),
       f AS (DELETE FROM tt.instalaciones WHERE empresa_id = e),
       g AS (DELETE FROM tt.piezas WHERE empresa_id = e),
       y AS (DELETE FROM tt.precios_repuesto WHERE empresa_id = e),
       h AS (DELETE FROM tt.proveedores WHERE empresa_id = e),
       i AS (DELETE FROM tt.plantillas_tarea WHERE empresa_id = e),
       j AS (DELETE FROM tt.tipos_pieza WHERE empresa_id = e),
       k AS (DELETE FROM tt.lecturas_km WHERE empresa_id = e),
       l AS (DELETE FROM tt.posiciones WHERE empresa_id = e),
       m AS (DELETE FROM tt.acoples WHERE empresa_id = e),
       n AS (DELETE FROM tt.reportes WHERE empresa_id = e),
       inv AS (DELETE FROM tt.inventarios WHERE empresa_id = e),
       o AS (DELETE FROM tt.vehiculos WHERE empresa_id = e),
       p AS (DELETE FROM tt.lotes_sync WHERE empresa_id = e),
       q AS (DELETE FROM tt.refresh_tokens WHERE empresa_id = e),
       r AS (DELETE FROM tt.dispositivos WHERE empresa_id = e),
       s AS (DELETE FROM tt.ediciones_campo WHERE empresa_id = e),
       t AS (DELETE FROM tt.bitacora WHERE empresa_id = e),
       u AS (DELETE FROM tt.usuarios WHERE empresa_id = e)
  DELETE FROM tt.empresas WHERE id = e;
  PERFORM set_config('app.borrando_cuenta', '', true);
END $$;

COMMIT;
