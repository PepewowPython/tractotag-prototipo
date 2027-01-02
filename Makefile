# Atajos de desarrollo. Requiere Docker con Compose v2.
.PHONY: setup db demo db-reiniciar migrar semillas psql verificar-db api api-aislamiento api-mantenimiento api-reglas api-crud api-roles api-servidor api-externos api-seguridad api-google api-registro api-pruebas app app-pruebas recorrido app-api app-codigo app-emulador medir-diagrama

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

## Reescribe docs/diagrama-entidad-relacion.md desde la base local, ya migrada
.PHONY: diagrama-er
diagrama-er:
	@docker compose exec -T db psql -X -q -U postgres -d tractotag < db/diagrama-er.sql > docs/diagrama-entidad-relacion.md.nuevo && mv docs/diagrama-entidad-relacion.md.nuevo docs/diagrama-entidad-relacion.md

semillas:
	docker compose run --rm semillas

## Suma 11 vehículos ficticios con historial, vencimientos y novedades, para mostrar la app (necesita make db)
demo:
	docker compose exec -T db psql -X -q -U postgres -d tractotag -v ON_ERROR_STOP=1 < db/semillas/20_flota_demo.sql
	@echo 'Flota de demostración cargada.'

## Métricas del piloto: tiempo de registro (RNF-03) y errores de sincronización por semana
.PHONY: piloto
piloto:
	cat db/consultas/tiempo-de-registro.sql db/consultas/errores-de-sincronizacion.sql | docker compose exec -T db psql -X -U postgres -d tractotag

## Cobros (RF-44): cómo va cada cuenta, anotar un pago y pasar a pago anual
.PHONY: cuentas pago anual
SQL_DUENO = docker compose exec -T db psql -X -U postgres -d tractotag -v ON_ERROR_STOP=1
cuentas:
	$(SQL_DUENO) < db/cuentas.sql
pago:
	$(SQL_DUENO) -t -v doc='$(DOC)' -v valor='$(VALOR)' -v medio='$(MEDIO)' -v ref='$(REF)' -v fecha='$(FECHA)' < db/pago.sql
anual:
	$(SQL_DUENO) -t -v doc='$(DOC)' -v desde='$(DESDE)' < db/anual.sql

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

## Mecánico externo por trabajo: código de un solo uso, qué ve, cotizaciones y cierre (CAM-30)
api-externos:
	API_URL=http://127.0.0.1:3000 node apps/api/test/externos.mjs

## Pentest: aislamiento entre empresas, fuerza bruta, inyección SQL, tokens y permisos
api-seguridad:
	API_URL=http://127.0.0.1:3000 node apps/api/test/seguridad.mjs

## Ingreso con Google, con una identidad simulada (sin cuentas reales)
api-google:
	docker compose run --rm -T --no-deps -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/google.mjs

## Registro de cuentas, con NIT o documento
api-registro:
	docker compose run --rm -T --no-deps -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/registro.mjs

## Códigos por correo para recuperar la contraseña y registrarse, con un servidor de correo simulado
.PHONY: api-correo probar-correo
api-correo:
	docker compose run --rm -T --no-deps -e DUENO_URL='postgres://postgres:$(TT_DB_PASSWORD)@db:5432/tractotag' \
	  -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/correo.mjs

## Manda un correo de verdad con SMTP_URL de .env:  make probar-correo PARA=alguien@correo.com
probar-correo:
	docker compose run --rm -T --no-deps --build api node dist/correo/probar.js '$(PARA)'

## Prueba gratis, pagos y cuenta limitada (RF-44). Usa el usuario dueño de la base solo para mover fechas y anotar pagos
.PHONY: api-cobros
api-cobros:
	docker compose run --rm -T --no-deps -e DUENO_URL='postgres://postgres:$(TT_DB_PASSWORD)@db:5432/tractotag' \
	  -v "$(CURDIR)/apps/api/test:/app/test:ro" api node test/cobros.mjs

## Conector para el Claude del usuario (RF-45), con el cliente oficial del protocolo. Requiere npm ci en apps/api
.PHONY: api-conector
api-conector:
	docker compose run --rm -T --no-deps -v "$(CURDIR)/apps/api/test:/app/test:ro" -v "$(CURDIR)/apps/api/node_modules:/node_modules:ro" api node test/conector.mjs

## Todas las pruebas de la API, una tras otra
api-pruebas: api-aislamiento api-mantenimiento api-reglas api-crud api-roles api-servidor api-externos api-seguridad api-google api-registro api-correo api-cobros api-conector

# --- App Android (apps/mobile) ---
export PATH := $(PATH):$(HOME)/development/flutter/bin:$(HOME)/development/android-sdk/platform-tools

## Abre la app en un celular conectado por USB, contra la API de este computador (necesita make api)
app:
	adb reverse tcp:3000 tcp:3000
	cd apps/mobile && flutter run --dart-define=API_URL=http://127.0.0.1:3000

## Análisis y pruebas de la app; no necesitan celular ni servidor
# Simulacro (CAM-26): cada persona de la demostración toca todos los botones. Informe en recorrido/.
recorrido:
	mkdir -p recorrido
	cd apps/mobile && for p in 0 1 2 3 4; do PERSONA=$$p INFORME=../../recorrido flutter test tool/recorrido.dart > ../../recorrido/$$p.log 2>&1 & t="$$t $$!"; done; \
	  m=0; for x in $$t; do wait $$x || m=1; done; head -qn1 ../../recorrido/recorrido-*.txt; exit $$m

app-pruebas:
	cd apps/mobile && flutter analyze && flutter test

## La app sin pantallas contra la API local (necesita make api)
app-api:
	cd apps/mobile && API_URL=http://127.0.0.1:3000 flutter test test/contra_api_test.dart

## Cuánto tarda el diagrama en el celular o emulador conectado (RNF-06), con datos ficticios
medir-diagrama:
	./scripts/medir-diagrama.sh

## La app completa en el emulador abierto, con cortes de señal y reinicios (necesita make api y una base recién creada)
app-emulador:
	cd apps/mobile && flutter build apk --debug -t integration_test/celular_test.dart
	./scripts/probar-en-emulador.sh

## La app contra un servidor desechable en internet, sin cuenta ni costo (CAM-27)
.PHONY: probar-internet
probar-internet:
	./scripts/probar-en-internet.sh

## Regenera el código de Drift después de cambiar esquema.drift
app-codigo:
	cd apps/mobile && dart run build_runner build
