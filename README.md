<img src="diseno/logo/logo.svg" alt="Tractotag" width="280">

# Tractotag

App móvil (Android, APK) para controlar las piezas reemplazables y las tareas de mantenimiento sencillo de tractocamiones, camiones y buses: requinteo de tuercas y grapas, aceite y filtros, frenos, bujes, llantas. Cada vehículo se ve como un diagrama 2D por configuración de ejes, con cada posición en verde, amarillo o rojo, y la app funciona sin señal.

**Estado:** prototipo funcional, solo con datos ficticios. De los 30 requerimientos del MVP, 27 se cumplen y 3 están parciales: avisos al instante, actualizaciones sin reinstalar y torques de algunas marcas. La CI prueba la app en emuladores con Android 9 y 15; todavía falta probarla en celulares reales. El detalle está en `docs/estado-de-requerimientos.md`.

| Flota | Vehículo | Requinteo | Reportar novedad |
| --- | --- | --- | --- |
| <img src="diseno/capturas/flota.png" alt="Lista de la flota con lo vencido primero" width="180"> | <img src="diseno/capturas/vehiculo.png" alt="Diagrama del tractocamión con una llanta vencida" width="180"> | <img src="diseno/capturas/requinteo.png" alt="Registro de un requinteo con el torque aplicado" width="180"> | <img src="diseno/capturas/novedad.png" alt="Reporte de una novedad con foto" width="180"> |

## Contenido

| Carpeta | Qué hay |
| --- | --- |
| `apps/api/`, `apps/mobile/` | API NestJS y app Flutter (ver sus README) |
| `docs/` | Propuesta, matriz de requerimientos, arquitectura, decisiones (ADR), kit de validación comercial, plan del piloto y revisión legal |
| `docs/repuestos-y-modelos.md` | Modelos, torques, motores y repuestos que trae la app, con sus fuentes |
| `docs/estado-de-requerimientos.md` | Qué se cumple, qué falta y qué prueba lo comprueba |
| `docs/modelo-de-datos.md` | Tablas, relaciones, triggers y reglas para cambiar el esquema |
| `docs/sincronizacion.md` | Lo que la app debe enviar, recibir y manejar |
| `docs/identidad-visual.md`, `diseno/identidad.html` | Manual de identidad y su muestra visual |
| `diseno/capturas/`, `diseno/logo/` | Pantallas actuales de la app y el logo |
| `db/migrations/` | Migraciones dbmate: la fuente del esquema desde S0 |
| `db/semillas/` | Configuraciones de ejes y una flota ficticia para desarrollo |
| `docs/word/` | Los mismos documentos en Word (.docx) |
| `contracts/openapi.yaml` | Contrato de la API REST (OpenAPI 3.1), incluida la sincronización |
| `db/schema.sql` | Esquema de referencia; CI comprueba que las migraciones den lo mismo |
| `db/pruebas*.sql` | Reglas de negocio (7 pruebas), permisos del rol de la app y semillas |
| `scripts/verificar-db.sh` | Verificación completa de la base; la misma que corre CI |
| `plantillas/` | Los diagramas: una plantilla por configuración de ejes |
| `tools/` | Generadores de plantillas, datos de la demo y lista de repuestos |
| `diseno/pantallas/` | Pantallas del MVP (formato del editor de diseño de Claude) |

## Stack

App Flutter (Riverpod, Drift + SQLCipher, Dio, go_router) · API NestJS con `pg` · PostgreSQL 16 · GitHub Actions. Previstos para producción: Google Cloud y Firebase. Detalle y razones en `docs/arquitectura.md` y `docs/registro-de-decisiones-de-arquitectura-adr.md`.

## Base de datos local

Requiere Docker con Compose v2. No cuesta nada: todo corre en tu computador.

```bash
make setup          # crea .env con claves aleatorias (solo la primera vez; .env no se versiona)
make db             # PostgreSQL 16 en localhost:5432, migrado y con la flota ficticia
make demo           # 15 vehículos ficticios más, con historial y vencimientos
make psql           # consola como la API (usuario tt_api, pasa por Row Level Security)
make verificar-db   # la misma verificación que corre CI
make db-reiniciar   # borra todo y vuelve a empezar
make api            # API en localhost:3000 (después de make db)
make api-aislamiento   # aislamiento entre empresas
make api-crud          # flota, piezas y catálogo
make api-roles         # permisos por rol, cierre de tareas y estado de piezas
make api-servidor      # conductor por vehículo, sesiones, usuarios, fotos, historiales y reportes
make api-pruebas       # todas las anteriores
make api-mantenimiento # asignación y panel de vencimientos
make api-reglas        # kilometraje en línea y rechazos con foto
```

Dentro de `make psql`, fija la empresa antes de consultar; sin eso no se ve nada:

```sql
SELECT set_config('app.empresa_id', '00000000-0000-7000-8000-000000000001', false);
SELECT v.placa, e.codigo, e.estado FROM tt.estado_posiciones e JOIN tt.vehiculos v ON v.id = e.vehiculo_id WHERE e.estado <> 'verde';
```

Sin Docker, con PostgreSQL 16 y dbmate instalados: `PGPASSWORD=... ./scripts/verificar-db.sh`.

Un cambio al esquema se hace con una migración nueva en `db/migrations/` (`dbmate new nombre`) y el mismo cambio en `db/schema.sql`; CI falla si no coinciden.

## Códigos de posición

`{UNIDAD}{EJE}-{LADO}-{TIPO}[-{SUB}]`. Ejemplos: `T2-I-LLA-EXT` (llanta exterior izquierda del eje 2 del tracto), `R1-D-BAL-GRA` (grapas de la ballesta derecha del eje 1 del remolque). Tipos: `LLA` llanta, `BAL` ballesta, `GRA` grapas, `BUJ` bujes, `PAS` pasadores, `FRE` freno, `AMO` amortiguador, `MOT` motor, `CAJ` caja, `DIF` diferencial, `QUI` quinta rueda, `BAT` baterías, `LUC` luces, `PLU` plumillas, `AIR` sistema de aire, `BOL` bolsa de aire, `EMB` embrague, `HID` frenos hidráulicos, `PUE` puertas.

## Regenerar archivos

```bash
python3 tools/gen_plantillas.py && cp plantillas/*.json apps/mobile/assets/plantillas/
python3 tools/gen_repuestos_md.py
```

## Qué sigue

1. Probar la app en celulares y con un taller, y validar con un mecánico los intervalos y torques (`docs/plan-del-piloto.md`).
2. Conseguir 3 cartas de intención (`docs/kit-de-validacion-comercial.md`).
3. Cerrar los bloqueantes legales antes de recibir datos reales (`docs/revision-legal.md`).
4. Publicar el servidor, la firma fija y los avisos al instante (`docs/arquitectura.md`, al final).
