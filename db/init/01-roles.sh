#!/bin/sh
# Solo para el contenedor de desarrollo (docker-compose.yml): corre una vez, cuando el volumen está vacío.
# La clave de tt_api sale de TT_API_DB_PASSWORD (.env, creado con `make setup`); no va escrita aquí.
# En otros ambientes estos usuarios se crean a mano con claves propias.
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname tractotag -v clave="$TT_API_DB_PASSWORD" <<'SQL'
-- Rol sin login con los permisos de la app. La migración 20261129000002 le da los permisos.
CREATE ROLE tt_app NOLOGIN;

-- Usuario con el que se conecta la API. No es dueño de las tablas ni superusuario, así que RLS aplica.
CREATE ROLE tt_api LOGIN PASSWORD :'clave';
GRANT tt_app TO tt_api;
SQL
