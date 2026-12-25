# Atajos de desarrollo. Requiere Docker con Compose v2.
.PHONY: setup db demo db-reiniciar migrar semillas psql verificar-db api api-aislamiento api-mantenimiento api-reglas api-crud api-roles api-servidor api-seguridad api-google api-registro api-pruebas app app-pruebas app-api app-codigo app-emulador

# Claves locales generadas por `make setup` (.env no se versiona).
-include .env
export TT_DB_PASSWORD TT_API_DB_PASSWORD

## Crea .env con claves aleatorias (solo la primera vez; no toca un .env existente)
setup:
	./scripts/setup.sh

## Levanta PostgreSQL, migra y carga la flota ficticia
db:
	docker compose up -d --wait db
	docker compose run --rm migrar
	docker compose run --rm semillas

## Borra la base local (incluido el volumen) y la vuelve a crear
db-reiniciar:
	docker compose down -v
	$(MAKE) db

migrar:
	docker compose run --rm migrar

semillas:
	docker compose run --rm semillas

## Suma 11 vehículos ficticios con historial, vencimientos y novedades, para mostrar la app (necesita make db)
demo:
	docker compose exec -T db psql -X -q -U postgres -d tractotag -v ON_ERROR_STOP=1 < db/semillas/20_flota_demo.sql
	@echo 'Flota de demostración cargada.'

## Consola SQL como la API (usuario tt_api: pasa por Row Level Security)
psql:
	docker compose exec -e PGPASSWORD=$(TT_API_DB_PASSWORD) db psql -U tt_api -d tractotag

## Verificación completa (la misma de CI) contra el PostgreSQL del contenedor
verificar-db:
	docker compose up -d --wait db
	docker run --rm --network tractotag_default -v "$(CURDIR)":/repo -w /repo \
	  -e PGHOST=db -e PGUSER=postgres -e PGPASSWORD=$(TT_DB_PASSWORD) \
	  --entrypoint sh postgres:16-alpine -c \
	  'arq=$$(uname -m | sed "s/x86_64/amd64/; s/aarch64/arm64/") && wget -qO /usr/local/bin/dbmate https://github.com/amacneil/dbmate/releases/download/v2.28.0/dbmate-linux-$$arq && chmod +x /usr/local/bin/dbmate && apk add --no-cache bash diffutils >/dev/null && ./scripts/verificar-db.sh'

## Levanta la API en localhost:3000 (necesita make db antes)
api:
	docker compose up -d --build --wait api

## Prueba de aislamiento entre empresas contra la API local (la misma de CI)
api-aislamiento:
	API_URL=http://127.0.0.1:3000 node apps/api/test/aislamiento.mjs

## Asignación de tareas y panel de vencimientos contra la API local (RF-16, RF-19)
api-mantenimiento:
	API_URL=http://127.0.0.1:3000 node apps/api/test/mantenimiento.mjs

## Kilometraje en línea (RF-03) y rechazos con foto en el mismo lote (RN-08)
api-reglas:
	API_URL=http://127.0.0.1:3000 node apps/api/test/reglas.mjs

## CRUD de flota, piezas y catálogo (RF-01, RF-07, RF-08)
api-crud:
	API_URL=http://127.0.0.1:3000 node apps/api/test/crud.mjs

## Permisos por rol, cierre de tareas y estado de piezas en la sincronización (RF-10, RF-11, RF-22)
api-roles:
	API_URL=http://127.0.0.1:3000 node apps/api/test/roles.mjs

## Conductor por vehículo, sesiones, usuarios, fotos, historiales y reportes (RF-09, RF-12, RF-13, RF-21, RF-22)
api-servidor:
	API_URL=http://127.0.0.1:3000 node apps/api/test/servidor.mjs

## Pentest: aislamiento entre empresas, fuerza bruta, inyección SQL, tokens y permisos
api-seguridad:
	API_URL=http://127.0.0.1:3000 node apps/api/test/seguridad.mjs

## Ingreso con Google, con una identidad simulada (sin cuentas reales)
api-google:
	docker compose run --rm -T --no-deps -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/google.mjs

## Registro de cuentas, con NIT o documento
api-registro:
	docker compose run --rm -T --no-deps -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/registro.mjs

## Todas las pruebas de la API, una tras otra
api-pruebas: api-aislamiento api-mantenimiento api-reglas api-crud api-roles api-servidor api-seguridad api-google api-registro

# --- App Android (apps/mobile) ---
export PATH := $(PATH):$(HOME)/development/flutter/bin:$(HOME)/development/android-sdk/platform-tools

## Abre la app en un celular conectado por USB, contra la API de este computador (necesita make api)
app:
	adb reverse tcp:3000 tcp:3000
	cd apps/mobile && flutter run --dart-define=API_URL=http://127.0.0.1:3000

## Análisis y pruebas de la app; no necesitan celular ni servidor
app-pruebas:
	cd apps/mobile && flutter analyze && flutter test

## La app sin pantallas contra la API local (necesita make api)
app-api:
	cd apps/mobile && API_URL=http://127.0.0.1:3000 flutter test test/contra_api_test.dart

## La app completa en el emulador abierto, con cortes de señal y reinicios (necesita make api y una base recién creada)
app-emulador:
	cd apps/mobile && flutter build apk --debug -t integration_test/celular_test.dart
	./scripts/probar-en-emulador.sh

## Regenera el código de Drift después de cambiar esquema.drift
app-codigo:
	cd apps/mobile && dart run build_runner build
