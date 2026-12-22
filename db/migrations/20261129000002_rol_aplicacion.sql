-- migrate:up
-- Rol de la aplicación. La API nunca se conecta como dueño de las tablas ni como superusuario,
-- porque esos se saltan Row Level Security (ADR 005). El usuario de conexión (por ejemplo tt_api)
-- se crea fuera de las migraciones, por ambiente, y recibe este rol: GRANT tt_app TO tt_api.

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'tt_app') THEN
    CREATE ROLE tt_app NOLOGIN;
  END IF;
END $$;

GRANT USAGE ON SCHEMA tt TO tt_app;

-- Configuraciones es un catálogo global: la app solo lo lee.
GRANT SELECT ON tt.configuraciones TO tt_app;

-- Tablas de negocio: leer, insertar y actualizar. Los hechos no se borran (RN-09); los triggers
-- prohibir_borrado lo impiden aunque alguien conceda DELETE por error.
GRANT SELECT, INSERT, UPDATE ON
  tt.empresas, tt.usuarios, tt.dispositivos, tt.vehiculos, tt.acoples, tt.posiciones, tt.lecturas_km,
  tt.tipos_pieza, tt.plantillas_tarea, tt.proveedores, tt.piezas, tt.instalaciones,
  tt.tareas_programadas, tt.intervenciones, tt.novedades, tt.fotos, tt.lotes_sync
TO tt_app;

-- Un dispositivo dado de baja sí se puede borrar.
GRANT DELETE ON tt.dispositivos TO tt_app;

-- La bitácora solo se escribe (la llenan los triggers) y se consulta.
GRANT SELECT, INSERT ON tt.bitacora TO tt_app;

-- Vista de colores del diagrama (RN-06). Usa security_invoker, así que respeta RLS.
GRANT SELECT ON tt.estado_posiciones TO tt_app;

GRANT USAGE ON ALL SEQUENCES IN SCHEMA tt TO tt_app;

-- Las tablas y secuencias que creen migraciones futuras también quedan disponibles.
ALTER DEFAULT PRIVILEGES IN SCHEMA tt GRANT SELECT, INSERT, UPDATE ON TABLES TO tt_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA tt GRANT USAGE ON SEQUENCES TO tt_app;

-- migrate:down
ALTER DEFAULT PRIVILEGES IN SCHEMA tt REVOKE USAGE ON SEQUENCES FROM tt_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA tt REVOKE SELECT, INSERT, UPDATE ON TABLES FROM tt_app;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA tt FROM tt_app;
REVOKE ALL ON ALL TABLES IN SCHEMA tt FROM tt_app;
REVOKE USAGE ON SCHEMA tt FROM tt_app;
-- El rol tt_app no se borra: es de todo el servidor y otros usuarios pueden depender de él.
