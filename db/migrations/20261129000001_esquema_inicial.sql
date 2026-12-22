-- migrate:up
-- Esquema inicial de Tractotag, tomado de db/schema.sql v0.1 (2026-11-28).
-- dbmate ya envuelve la migración en una transacción, por eso aquí no van BEGIN ni COMMIT.
-- CI comprueba que el resultado sea idéntico a aplicar db/schema.sql.

-- Tractotag: esquema de base de datos (PostgreSQL 16)
-- Versión 0.1 · 2026-11-28
--
-- Principios (ver documento de arquitectura):
--  * Llaves primarias UUIDv7 generadas en el celular (el servidor también puede generarlas).
--  * Todas las tablas de negocio llevan empresa_id y Row Level Security.
--  * Los hechos (intervenciones, inspecciones, novedades, lecturas de km) no se borran: se anulan.
--  * Cada fila lleva seq, una secuencia global del servidor que usa /sync/pull como cursor.
--  * La aplicación fija la empresa de la sesión con:  SELECT set_config('app.empresa_id', '<uuid>', true);


CREATE EXTENSION IF NOT EXISTS citext;

CREATE SCHEMA IF NOT EXISTS tt;
SET LOCAL search_path = tt, public;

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

CREATE TYPE rol_usuario       AS ENUM ('conductor', 'tecnico', 'jefe_taller', 'administrador');
CREATE TYPE tipo_unidad       AS ENUM ('tractocamion', 'remolque');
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
          CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) END,
          to_jsonb(NEW));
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
DECLARE vigente int;
BEGIN
  SELECT km_actual INTO vigente FROM tt.vehiculos WHERE id = NEW.vehiculo_id FOR UPDATE;
  IF NEW.anulado_por IS NULL THEN
    IF NEW.km < vigente THEN
      NEW.por_revisar := true;
    ELSE
      UPDATE tt.vehiculos SET km_actual = NEW.km WHERE id = NEW.vehiculo_id;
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

CREATE OR REPLACE VIEW estado_posiciones WITH (security_invoker = true) AS
WITH tareas AS (
  SELECT t.posicion_id, t.vehiculo_id,
         bool_or((t.vence_km IS NOT NULL AND v.km_actual >= t.vence_km)
              OR (t.vence_fecha IS NOT NULL AND current_date >= t.vence_fecha)) AS vencida,
         bool_or((t.vence_km IS NOT NULL AND p.intervalo_km IS NOT NULL
                   AND v.km_actual >= t.vence_km - p.intervalo_km * p.aviso_pct / 100)
              OR (t.vence_fecha IS NOT NULL AND p.intervalo_dias IS NOT NULL
                   AND current_date >= t.vence_fecha - (p.intervalo_dias * p.aviso_pct / 100))) AS proxima
  FROM tareas_programadas t
  JOIN vehiculos v ON v.id = t.vehiculo_id
  JOIN plantillas_tarea p ON p.id = t.plantilla_id
  WHERE t.estado IN ('pendiente', 'asignada') AND t.posicion_id IS NOT NULL
  GROUP BY t.posicion_id, t.vehiculo_id
),
ultima_insp AS (
  SELECT DISTINCT ON (i.posicion_id) i.posicion_id, i.resultado
  FROM intervenciones i
  WHERE i.tipo = 'inspeccion' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL
  ORDER BY i.posicion_id, i.realizado_en DESC
)
SELECT pos.id AS posicion_id, pos.vehiculo_id, pos.codigo,
       CASE
         WHEN coalesce(t.vencida, false) OR u.resultado = 'rechazado' THEN 'rojo'
         WHEN coalesce(t.proxima, false) OR u.resultado = 'observacion' THEN 'amarillo'
         ELSE 'verde'
       END AS estado
FROM posiciones pos
LEFT JOIN tareas t ON t.posicion_id = pos.id
LEFT JOIN ultima_insp u ON u.posicion_id = pos.id
WHERE pos.activo;


-- dbmate registra la migración en el esquema activo: hay que devolver search_path a como estaba.
RESET search_path;

-- migrate:down
DROP SCHEMA tt CASCADE;
