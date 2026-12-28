#!/usr/bin/env bash
# Verificación completa de la base de datos. La usan CI y el desarrollo local.
#
#  1. Migra con dbmate, deshace todo y vuelve a migrar (prueba las migraciones "down").
#  2. Compara el resultado con db/schema.sql y con docs/diagrama-entidad-relacion.md: deben ser idénticos.
#  3. Corre db/pruebas.sql (reglas de negocio y RLS).
#  4. Corre db/pruebas-permisos.sql en otra base (permisos reales del rol tt_app).
#  5. Carga las semillas dos veces (deben ser idempotentes) y corre db/pruebas-semillas.sql.
#  6. Corre db/pruebas-sync.sql sobre las semillas (login, push, pull y aislamiento).
#  7. Corre db/pruebas-piloto.sql (las consultas de db/consultas cuentan bien).
#  8. Carga dos veces la flota de demostración.
#
# Requiere psql, pg_dump y dbmate. La conexión sale de las variables estándar de PostgreSQL:
#   PGHOST (127.0.0.1), PGPORT (5432), PGUSER (postgres), PGPASSWORD.
# El usuario debe poder crear bases. Crea y borra bases con el prefijo tt_verif_.
set -euo pipefail

cd "$(dirname "$0")/.."

export PGHOST="${PGHOST:-127.0.0.1}" PGPORT="${PGPORT:-5432}" PGUSER="${PGUSER:-postgres}"
DBMATE="${DBMATE:-dbmate}"
PREFIJO=tt_verif
PSQL=(psql -X -q -v ON_ERROR_STOP=1)
PLANTILLA_3S2="$(cat plantillas/3s2.json)"

url() { echo "postgres://${PGUSER}:${PGPASSWORD:-}@${PGHOST}:${PGPORT}/$1?sslmode=disable"; }
dbm() { "$DBMATE" --url "$(url "$1")" --migrations-dir db/migrations --no-dump-schema --wait "${@:2}"; }
crear() { "${PSQL[@]}" -d postgres -c "DROP DATABASE IF EXISTS $1" -c "CREATE DATABASE $1"; }
esquema() {
  # Sin dueños ni permisos (la migración 2 agrega permisos que schema.sql no tiene) y sin las líneas
  # \restrict que pg_dump agrega con una clave aleatoria en cada ejecución.
  pg_dump -d "$1" --schema-only --no-owner --no-privileges -n tt | grep -v -E '^\\(un)?restrict '
}
paso() { printf '\n== %s\n' "$*"; }

trap 'for b in mig ref perm sem; do "${PSQL[@]}" -d postgres -c "DROP DATABASE IF EXISTS ${PREFIJO}_$b" 2>/dev/null || true; done' EXIT

paso "1. Migraciones: up, rollback hasta vacío, up otra vez"
crear ${PREFIJO}_mig
dbm ${PREFIJO}_mig up
n=$(ls db/migrations/*.sql | wc -l)
for _ in $(seq "$n"); do dbm ${PREFIJO}_mig rollback; done
if [ "$("${PSQL[@]}" -d ${PREFIJO}_mig -tAc "SELECT count(*) FROM pg_namespace WHERE nspname = 'tt'")" != 0 ]; then
  echo "ERROR: después de deshacer todas las migraciones todavía existe el esquema tt" >&2; exit 1
fi
dbm ${PREFIJO}_mig up

paso "2. Las migraciones producen lo mismo que db/schema.sql"
crear ${PREFIJO}_ref
"${PSQL[@]}" -d ${PREFIJO}_ref -f db/schema.sql
if ! diff -u <(esquema ${PREFIJO}_ref) <(esquema ${PREFIJO}_mig); then
  echo "ERROR: db/migrations y db/schema.sql no coinciden (arriba la diferencia)" >&2; exit 1
fi
echo "Idénticos."
# Si el diagrama falla no escribe nada: sin esta línea, dos archivos vacíos pasarían por iguales.
[ -s docs/diagrama-entidad-relacion.md ] || { echo "ERROR: docs/diagrama-entidad-relacion.md está vacío" >&2; exit 1; }
if ! diff -u docs/diagrama-entidad-relacion.md <("${PSQL[@]}" -d ${PREFIJO}_mig -f db/diagrama-er.sql); then
  echo "ERROR: el diagrama entidad-relación no coincide con la base. Regenerar con: make diagrama-er" >&2; exit 1
fi

paso "3. Reglas de negocio (db/pruebas.sql)"
"${PSQL[@]}" -d ${PREFIJO}_mig -v plantilla="$PLANTILLA_3S2" -f db/pruebas.sql

paso "4. Permisos del rol tt_app (db/pruebas-permisos.sql)"
crear ${PREFIJO}_perm
dbm ${PREFIJO}_perm up
"${PSQL[@]}" -d ${PREFIJO}_perm -v plantilla="$PLANTILLA_3S2" -f db/pruebas-permisos.sql

paso "5. Semillas ficticias, cargadas dos veces"
crear ${PREFIJO}_sem
dbm ${PREFIJO}_sem up
for _ in 1 2; do
  for f in plantillas/*.json; do "${PSQL[@]}" -d ${PREFIJO}_sem -o /dev/null -v plantilla="$(cat "$f")" -f db/semillas/00_configuraciones.sql; done
  "${PSQL[@]}" -d ${PREFIJO}_sem -f db/semillas/10_flota_ficticia.sql
done
"${PSQL[@]}" -d ${PREFIJO}_sem -f db/pruebas-semillas.sql

paso "6. Inicio de sesión y sincronización (db/pruebas-sync.sql)"
"${PSQL[@]}" -d ${PREFIJO}_sem -f db/pruebas-sync.sql

paso "7. Consultas del piloto (db/pruebas-piloto.sql)"
"${PSQL[@]}" -d ${PREFIJO}_sem -f db/pruebas-piloto.sql

paso "8. Flota de demostración (make demo), cargada dos veces"
for _ in 1 2; do "${PSQL[@]}" -d ${PREFIJO}_sem -f db/semillas/20_flota_demo.sql; done
[ "$("${PSQL[@]}" -d ${PREFIJO}_sem -tAc "SELECT count(*) FROM tt.vehiculos WHERE id::text LIKE '00000000-0000-7000-8001-%'")" = 17 ] \
  || { echo "ERROR: la flota de demostración debería tener 17 vehículos" >&2; exit 1; }

paso "TODO EN ORDEN"
