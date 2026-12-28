<img src="diseno/logo/logo.svg" alt="Tractotag" width="280">

# Tractotag

App móvil (Android, APK) para controlar las piezas reemplazables y las tareas de mantenimiento sencillo de tractocamiones, camiones y buses: requinteo de tuercas y grapas, aceite y filtros, frenos, bujes, llantas. Cada vehículo se ve como un diagrama 2D por configuración de ejes, con cada posición en verde, amarillo o rojo, y la app funciona sin señal.

**Estado:** el MVP está construido y pasa sus pruebas automáticas, sin datos reales y a costo cero. Falta probarlo en celulares y con un taller, publicar el servidor y cerrar los puntos legales. El detalle está en `docs/estado-de-requerimientos.md` y `docs/s0.md`.

## Contenido

| Dónde | Qué hay |
| --- | --- |
| `apps/mobile/`, `apps/api/` | App Flutter y API NestJS, cada una con su README |
| `db/` | Migraciones dbmate (la fuente del esquema), `schema.sql` de referencia, semillas ficticias y pruebas |
| `contracts/openapi.yaml` | Contrato de la API REST (OpenAPI 3.1) |
| `plantillas/` | Un diagrama por configuración de ejes, con posiciones y coordenadas |
| `legal/` | Los textos de la política y los términos; `python3 tools/gen_legal.py` los reparte |
| `scripts/`, `tools/` | Verificación de la base, llave de la demo y generadores de archivos |
| `diseno/` | Logo, muestra del manual, capturas de la app y página de descarga de la demo |

| Documento | Para qué |
| --- | --- |
| `docs/propuesta.md` | La idea original |
| `docs/matriz-de-requerimientos.md` | Qué se pidió, con roles y reglas de negocio |
| `docs/estado-de-requerimientos.md` | Qué se cumple, qué falta y qué prueba lo comprueba |
| `docs/arquitectura.md` | Cómo está hecho y qué falta para producción |
| `docs/modelo-de-datos.md` | Tablas, triggers y reglas para cambiar el esquema |
| `docs/diagramas.md` | Casos de uso, clases, secuencias, actividad, estados y despliegue, y qué revisar tras cada cambio |
| `docs/diagrama-entidad-relacion.md` | Todas las tablas con sus campos; se genera con `make diagrama-er` |
| `docs/sincronizacion.md` | Lo que la app debe enviar, recibir y manejar |
| `docs/registro-de-decisiones-de-arquitectura-adr.md` | Por qué se decidió así |
| `docs/repuestos-y-modelos.md` | Modelos, torques, motores y repuestos, con sus fuentes |
| `docs/identidad-visual.md` | Manual de identidad y reglas de las pantallas |
| `docs/pentest.md` | Pruebas de seguridad y resultados |
| `docs/s0.md` | Mediciones y lecciones del prototipo |
| `docs/ejemplo-de-reporte.pdf`, `docs/ejemplo-de-reporte.xlsx` | El reporte para auditoría de un vehículo ficticio |
| `docs/kit-de-validacion-comercial.md`, `docs/plan-del-piloto.md` | Entrevistas, carta de intención y piloto |
| `docs/revision-legal.md`, `docs/legal/` | Puntos legales abiertos; política, términos, contrato de encargo, autorización y manual, en borrador |

## Stack

App Flutter (Riverpod, Drift + SQLCipher, Dio, go_router) · API NestJS con `pg` · PostgreSQL 16 · GitHub Actions. Previstos para producción: Google Cloud y Firebase. Detalle y razones en `docs/arquitectura.md` y `docs/registro-de-decisiones-de-arquitectura-adr.md`.

## Demo

**Es una versión para mostrar, no el producto.** Funciona sin servidor ni cuenta, trae una flota ficticia y guarda todo solo en el celular. Muestra el reporte PESV en pantalla, simula la falta de señal y un cobro, pero no sincroniza, no separa empresas ni crea cuentas, y no se debe usar con datos de un taller.

| | App completa | Demo |
| --- | --- | --- |
| Cómo se arma | `flutter build apk` con `API_URL` | `TRACTOTAG_DEMO=1 flutter build apk --release --dart-define=DEMO=true` |
| Se instala como | Tractotag | Tractotag demo (`co.tractotag.tractotag.demo`) |
| Ingreso | Usuario y contraseña | Se elige un papel |
| Datos | Servidor, por empresa | Solo ese celular |

Su código está en `apps/mobile/lib/demo/`, los datos en `apps/mobile/assets/demo/` y la página de descarga en `diseno/descarga/`. El flujo `demo.yml` la prueba en emulador y la publica; se lanza en el repositorio público `tractotag-prototipo`. Las razones están en la ADR 018.

## Base de datos local

Requiere Docker con Compose v2. No cuesta nada: todo corre en tu computador.

```bash
make setup          # crea .env con claves aleatorias (solo la primera vez; .env no se versiona)
make db             # PostgreSQL 16 en localhost:5432, migrado y con la flota ficticia
make api            # API en localhost:3000 (después de make db)
make demo           # más vehículos, historial y vencimientos ficticios
make piloto         # tiempo de registro y errores de sincronización, por empresa
make cuentas        # prueba, pagos y quién debe; make pago y make anual anotan lo que pagan
make probar-correo PARA=alguien@correo.com   # manda un correo de verdad con SMTP_URL de .env
make psql           # consola como la API (usuario tt_api, pasa por Row Level Security)
make db-reiniciar   # borra todo y vuelve a empezar
make verificar-db   # la misma verificación de la base que corre CI
make api-pruebas    # todas las pruebas de la API
make app-pruebas    # análisis y pruebas de la app, sin servidor
make app-api        # la app contra la API local
```

La API responde en `http://localhost:3000/health`. Para usar la app contra ella, `apps/mobile/README.md`.

Dentro de `make psql`, fija la empresa antes de consultar; sin eso no se ve nada:

```sql
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false);
SELECT v.placa, e.codigo, e.estado FROM tt.estado_posiciones e JOIN tt.vehiculos v ON v.id = e.vehiculo_id WHERE e.estado <> 'verde';
```

Sin Docker, con PostgreSQL 16 y dbmate instalados: `PGPASSWORD=... ./scripts/verificar-db.sh`.

Un cambio al esquema se hace con una migración nueva en `db/migrations/` (`dbmate new nombre`) y el mismo cambio en `db/schema.sql`; CI falla si no coinciden.

## Códigos de posición

`{UNIDAD}{EJE}-{LADO}-{TIPO}[-{SUB}]`. Ejemplos: `T2-I-LLA-EXT` (llanta exterior izquierda del eje 2 del tracto), `R1-D-BAL-GRA` (grapas de la ballesta derecha del eje 1 del remolque). Tipos: `LLA` llanta, `BAL` ballesta, `GRA` grapas, `BUJ` bujes, `PAS` pasadores, `FRE` freno, `AMO` amortiguador, `MOT` motor, `CAJ` caja, `DIF` diferencial, `QUI` quinta rueda, `BAT` baterías, `LUC` luces, `PLU` plumillas, `AIR` sistema de aire, `BOL` bolsa de aire, `EMB` embrague, `HID` frenos hidráulicos, `PUE` puertas. La lista completa está en `tools/gen_plantillas.py`.

## Regenerar archivos

```bash
python3 tools/gen_plantillas.py && cp plantillas/*.json apps/mobile/assets/plantillas/
python3 tools/gen_repuestos_md.py    # docs/repuestos-y-modelos.md, desde los catálogos de la app
node tools/generar_demo.mjs          # datos de la demo, con make db, make demo y make api
```

## Qué sigue

1. Probar la app en celulares y con un taller, y validar con un mecánico los intervalos y torques (`docs/plan-del-piloto.md`).
2. Conseguir 3 cartas de intención (`docs/kit-de-validacion-comercial.md`).
3. Cerrar los bloqueantes legales antes de recibir datos reales (`docs/revision-legal.md`).
4. Publicar el servidor, la firma fija y los avisos al instante (`docs/arquitectura.md`, al final).
