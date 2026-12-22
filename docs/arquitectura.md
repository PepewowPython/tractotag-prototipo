# Tractotag — Arquitectura de software para desarrollo (v1.0)

28 de noviembre de 2026 · Documento vivo: la versión editable está en el proyecto "Aplicacion Tractotag".

> **Nota del 20 de diciembre de 2026.** Este documento describe el diseño objetivo. Lo construido se aparta en dos puntos (ADR 012): la API usa `pg` sin Kysely, y los vencimientos y tareas derivadas se calculan con triggers en PostgreSQL, no con pg-boss. El estado real está en `docs/estado-de-requerimientos.md`.

## Decisiones y stack completo

Tractotag se construye como una app móvil Flutter que trabaja sobre SQLite y sincroniza con una API NestJS sobre PostgreSQL, desplegada en Google Cloud. Esta versión reemplaza a la arquitectura anterior e incorpora lo que pidió el consejo: sin Redis, acceso a datos con SQL tipado en vez de Prisma, y una prueba de aislamiento entre empresas en la semana S0.

| Capa | Tecnología | Rol |
| --- | --- | --- |
| App móvil | Flutter (estable) + Dart 3 | Android 9 o superior primero; iOS después con el mismo código |
| Estado e inyección | Riverpod 3, sin generador de código | Estado reactivo y dependencias probables con mocks |
| Base local | Drift sobre SQLite, cifrada con SQLCipher | Fuente de verdad en el celular |
| Red | Dio | Cliente HTTP con interceptores de token y reintentos |
| Backend | Node.js LTS + NestJS + TypeScript | API REST y trabajos en segundo plano en un solo servicio |
| Acceso a datos | Kysely sobre node-postgres | SQL tipado; control total de la transacción para RLS |
| Migraciones | dbmate (archivos .sql) | Las migraciones son el mismo SQL de `db/schema.sql`, versionado |
| Base de datos | PostgreSQL 16 gestionado (Cloud SQL) | Datos, reglas, RLS y la cola de trabajos |
| Cola de trabajos | pg-boss (dentro de PostgreSQL) | Vencimientos, notificaciones y reportes, sin Redis |
| Archivos | Cloud Storage, bucket privado | Fotos y reportes con URL firmada |
| Notificaciones | Firebase Cloud Messaging | Push a Android e iOS |
| Monitoreo | Sentry (app y API) + Cloud Logging | Errores y registros |
| Infraestructura | Cloud Run + Cloud SQL + Cloud Storage, con Terraform | Servicios gestionados y reproducibles |
| CI/CD | GitHub Actions + Firebase App Distribution | Pruebas, despliegue de la API y generación del APK firmado |

**Versiones.** Se usan las últimas versiones estables al iniciar S0 y se fijan en `pubspec.lock`, `package-lock.json` y Terraform. Se actualizan una vez por mes, en una rama propia, con las pruebas pasando.

**Fuera del MVP:** panel web, iOS, QR, GPS y multiempresa visible en la interfaz. La base de datos ya es multiempresa.

### Entregable de la app móvil: un APK

El producto final de la app móvil es un **archivo APK de Android, firmado y en modo release**, que se instala directamente en los celulares del taller y de los conductores, sin depender de Google Play.

| Aspecto | Decisión |
| --- | --- |
| Formato | APK release firmado, generado con `flutter build apk --release` |
| Ambientes | Un APK por ambiente: `staging` (pruebas y demos de venta) y `prod` (piloto y clientes) |
| Procesadores | APK universal por defecto, para compartirlo como un solo archivo; APK por procesador (`--split-per-abi`) solo si el tamaño lo exige |
| Firma | Keystore propio guardado en los secretos de GitHub, con una copia segura fuera del repositorio. Si se pierde, los celulares no aceptan actualizaciones de la app instalada |
| Versión | Nombre de versión semántico (1.4.2) y número de compilación que siempre sube; archivo `tractotag-<ambiente>-<versión>.apk` |
| Distribución | Firebase App Distribution para el piloto (enlace de instalación y aviso de versión nueva) y descarga directa del APK. El celular debe permitir instalar apps de origen desconocido |
| Actualizaciones | Sin tienda, la app consulta a la API la versión mínima aceptada y, si está vieja, muestra un aviso con el enlace al APK nuevo; mientras tanto sigue funcionando sin conexión |
| Tamaño | Se mide en la semana S0 |
| Google Play | Opcional más adelante. Si se publica ahí, se genera además un AAB desde el mismo código, sin cambios de arquitectura |

## Vista de contenedores

```text
┌──────────────────────── App móvil Flutter (Android, funciona sin señal) ────────────────────────┐
│  Pantallas (Riverpod, go_router)  ⇄  Base local (Drift + SQLCipher)  ⇄  Motor de sincronización │
└──────────────────────────────────────────────────────────────────────────────┬──────────┬───────┘
                         ▲ notificaciones                HTTPS /v1/sync/*      │          │ fotos con URL firmada
┌────────────────────────┼──────────── Google Cloud (servicios gestionados) ───▼──────────▼───────┐
│  Firebase FCM  ◄──  API NestJS en Cloud Run (api + worker)  ──►  Cloud Storage (fotos, reportes) │
│                           │                     └──►  Secret Manager                             │
│                           ▼                                                                      │
│             Cloud SQL PostgreSQL 16 (datos, RLS, cola pg-boss)                                   │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
```

Las pantallas solo hablan con la base local. El motor de sincronización (el mayor riesgo técnico) envía y recibe cambios con la API y sube las fotos directo al bucket. La API corre en Cloud Run con su modo worker, usa PostgreSQL también como cola de trabajos y envía notificaciones por Firebase. Sentry recibe errores de la app y de la API.

## App móvil: capas, frameworks y paquetes

La app sigue una arquitectura limpia por funcionalidad: cada pantalla habla solo con su estado, el estado con casos de uso, y los casos de uso con repositorios que leen y escriben en la base local. La red nunca está en el camino de una pantalla.

| Capa | Contiene | Depende de |
| --- | --- | --- |
| Presentación | Pantallas, widgets, controladores Riverpod (`Notifier`, `AsyncNotifier`) | Aplicación |
| Aplicación | Casos de uso: `RegistrarIntervencion`, `CalcularEstadoPosiciones`, `ReportarNovedad` | Dominio |
| Dominio | Entidades inmutables, reglas RN-01 a RN-09, interfaces de repositorio | Nada (Dart puro) |
| Datos | Repositorios sobre Drift, cola de salida, cliente de sincronización, almacenamiento de fotos | Dominio |
| Plataforma | Cámara, notificaciones, almacenamiento seguro, trabajos en segundo plano | Datos |

El dominio es Dart puro: las reglas de vencimiento y color se prueban sin Flutter ni base de datos, y son las mismas que aplica el servidor.

**Paquetes**

| Necesidad | Paquete | Nota |
| --- | --- | --- |
| Estado e inyección | `flutter_riverpod` | Un proveedor por repositorio y por caso de uso |
| Navegación | `go_router` | Rutas declarativas y redirección por sesión y rol |
| Modelos | `drift_dev`, `build_runner` | Las filas tipadas salen de `esquema.drift`; no hace falta otro generador |
| Base local | `drift`, `sqlite3` con `source: sqlcipher` | Consultas tipadas, migraciones y cifrado |
| HTTP | `dio` | Interceptores de token, reintento con espera y registro |
| IDs | `uuid` (versión 7) | Se generan en el celular |
| Conectividad | `connectivity_plus` | Dispara la sincronización al volver la señal |
| Segundo plano | `workmanager` | Sincronización periódica con la app cerrada (Android) |
| Fotos | `image_picker`, `flutter_image_compress`, `path_provider` | Toma, compresión a menos de 500 KB y archivo local |
| Almacenamiento seguro | `flutter_secure_storage` | Tokens y llave de SQLCipher en el Keystore |
| Notificaciones | `firebase_core`, `firebase_messaging`, `flutter_local_notifications` | Push del servidor y avisos locales de vencimiento sin señal |
| Errores | `sentry_flutter` | Errores y rendimiento con el ID del dispositivo, sin datos personales |
| Idioma y formatos | `flutter_localizations`, `intl` | Español de Colombia; números con punto de miles |
| Pruebas | `flutter_test`, `mocktail`, `integration_test` | Unidad, widgets e integración en dispositivo |
| Calidad | `very_good_analysis` | Reglas de lint estrictas |

El diagrama 2D no usa paquetes: se dibuja con `CustomPainter` de Flutter a partir de la plantilla JSON.

## App móvil: estructura, navegación, base local y diagrama

**Estructura de carpetas**

```text
apps/mobile/
  lib/
    main_dev.dart  main_staging.dart  main_prod.dart
    app/            router.dart, theme.dart, bootstrap.dart
    core/
      db/           app_database.dart, tables/, migrations/
      sync/         outbox.dart, sync_engine.dart, sync_api.dart
      network/      dio_client.dart, auth_interceptor.dart
      platform/     camera.dart, notifications.dart, secure_storage.dart
      domain/       reglas compartidas: vencimientos, color de posición
    features/
      auth/         data/ domain/ presentation/
      flota/        vehículos, km, acoples
      diagrama/     plantilla, painter, hit-test
      piezas/       catálogo, piezas, instalaciones
      intervenciones/  registro, fotos
      tareas/       vencimientos, asignación
      novedades/    reporte del conductor
      carga_inicial/   alta rápida por eje
  assets/plantillas/3s2.json
  test/  integration_test/
```

**Rutas (go_router)**

| Ruta | Pantalla | Roles |
| --- | --- | --- |
| `/login` | Inicio de sesión | Todos |
| `/flota` | Lista de vehículos con estado | Técnico, jefe, admin |
| `/vehiculo/:id` | Diagrama 2D y pendientes | Todos (conductor solo su vehículo) |
| `/vehiculo/:id/posicion/:codigo` | Ficha de posición e historial | Todos |
| `/registro/:tipo` | Cambio de pieza, tarea o inspección | Técnico, jefe |
| `/vehiculo/:id/carga-inicial` | Alta rápida de piezas por eje | Jefe, admin |
| `/novedad` | Reporte del conductor | Conductor, técnico, jefe |
| `/tareas` | Vencidas y próximas, asignación | Técnico, jefe |
| `/km/:id` | Actualizar kilometraje | Todos |

**Base local (Drift).** Tiene las mismas tablas que PostgreSQL, sin RLS ni bitácora, más tres propias:

| Tabla | Para qué |
| --- | --- |
| `outbox` | Cambios por enviar o rechazados: fila, tabla, operación, datos JSON, grupo, lote y motivo del rechazo |
| `estado_sync` | Cursor del último `pull` y hora de la última sincronización |
| `fotos_pendientes` | El JPEG de cada foto hasta que sube, dentro de la base cifrada, y por qué falló si el servidor no la aceptó |

Hay una base y una llave por usuario, para que en un celular compartido la cola de uno no se mezcle con la de otro. La llave de SQLCipher se genera al entrar por primera vez y se guarda en el Keystore. Al cerrar sesión se borran la base y la llave; no se puede cerrar con registros sin enviar.

**Diagrama 2D.** La plantilla JSON se carga una vez. Un `CustomPainter` dibuja las posiciones visibles (las que no tienen padre) con el color que calcula el dominio. Un `GestureDetector` convierte el toque en coordenadas de la plantilla y busca la posición que lo contiene; al tocar una ballesta se abren sus hijas (grapas, bujes, pasadores). Tracto y remolque se muestran en pestañas. Meta: dibujar en menos de 2 segundos en un Android de gama baja (RNF-06).

**Configuración por ambiente.** Tres sabores (`dev`, `staging`, `prod`) con `--dart-define-from-file`: URL de la API, DSN de Sentry y proyecto de Firebase. Ninguna llave va en el código.

## Motor de sincronización

Ciclo: **1 · Guardar** (registro y cola en una transacción local) → **2 · Hay señal** (conectividad o cada 15 min) → **3 · Push** (RLS por empresa; ignora IDs repetidos) → **4 · Encolar** (pg-boss recalcula vencimientos) → **5 · Confirmar** (borra de la cola lo aplicado) → **6 · Pull** (cambios desde el cursor `seq`) → **7 · Fotos** (URL firmada y subida al bucket).

El técnico termina de registrar en el paso 1; todo lo demás ocurre después, sin que lo note. El push es donde se protege la integridad: idempotente por ID y siempre dentro de una transacción con RLS.

| Regla | Detalle |
| --- | --- |
| Disparadores | Al guardar si hay señal; al volver la conectividad; cada 15 minutos con `workmanager`; al abrir la app |
| Orden | Primero push, después pull, después fotos; nunca dos sincronizaciones a la vez (candado local) |
| Lotes | Hasta 500 cambios por push, en el orden en que se crearon |
| Reintentos | Espera creciente: 30 s, 1 min, 2 min... hasta 30 min; un cambio rechazado por regla de negocio no se reintenta, se muestra al usuario |
| Idempotencia | El servidor ignora un ID que ya existe; un `lote_id` repetido devuelve la misma respuesta |
| Conflictos | Hechos: no hay. Kilometraje: gana el mayor, el menor queda por revisar. Datos maestros: por cada campo gana el cambio que se hizo más tarde (ADR 015). Dos piezas en una posición: la segunda queda por revisar y se avisa al jefe |
| Pull | Por páginas de 1.000 filas con `seq > cursor`; el cursor se guarda solo al aplicar la página completa |
| Carga inicial | Con cursor 0 baja la flota, el catálogo y 12 meses de historial |
| Versión de app | Si la API responde que la app es demasiado vieja, la app sigue sin conexión y pide actualizar |
| Visibilidad | La app muestra cuántos cambios faltan por enviar y la hora de la última sincronización |

## Backend: módulos, frameworks y ciclo de una petición

El backend es un solo servicio NestJS con dos modos de arranque desde la misma imagen: `api` (atiende HTTP) y `worker` (procesa la cola de pg-boss). En el MVP corren en el mismo contenedor; se separan si la carga lo pide.

**Librerías**

| Necesidad | Librería | Nota |
| --- | --- | --- |
| Framework | `@nestjs/core`, `@nestjs/platform-fastify` | Fastify por rendimiento y bajo consumo |
| Configuración | `@nestjs/config` + `zod` | Variables de entorno validadas al arrancar |
| Validación de entrada | `zod` + `nestjs-zod` | Esquemas generados desde el contrato OpenAPI |
| Contrato | `openapi-typescript` | Tipos TypeScript desde `contracts/openapi.yaml` (el contrato manda) |
| SQL | `kysely`, `pg`, `kysely-codegen` | Tipos generados desde la base real |
| Migraciones | `dbmate` | SQL plano, el mismo que ya está probado |
| Cola | `pg-boss` | Trabajos y tareas programadas dentro de PostgreSQL |
| Autenticación | `@nestjs/jwt`, `argon2` | JWT de 15 min y refresh token rotativo de 30 días |
| Archivos | `@google-cloud/storage` | URLs firmadas de 10 minutos |
| Notificaciones | `firebase-admin` | Envío a FCM |
| Reportes | `pdfmake`, `exceljs` | PDF y Excel del historial |
| Registros | `nestjs-pino` | JSON estructurado hacia Cloud Logging |
| Errores | `@sentry/nestjs` | Errores con el ID de la petición |
| Pruebas | `jest`, `supertest`, `@testcontainers/postgresql` | Pruebas contra un PostgreSQL real |

**Módulos**

| Módulo | Responsabilidad |
| --- | --- |
| `auth` | Login, refresh, logout, guardia de roles |
| `db` | Pool, transacción por petición con RLS, tipos de Kysely |
| `flota` | Vehículos, acoples, lecturas de km, posiciones desde la plantilla |
| `catalogo` | Tipos de pieza, plantillas de tarea, proveedores |
| `piezas` | Piezas, instalaciones, historial |
| `mantenimiento` | Intervenciones, tareas programadas, novedades, vencimientos |
| `sync` | `/sync/push` y `/sync/pull` |
| `fotos` | URLs firmadas de subida y lectura |
| `reportes` | PDF y Excel en segundo plano |
| `notificaciones` | Tokens de dispositivo y envíos |
| `jobs` | Registro de colas de pg-boss y tareas programadas |

Cada módulo tiene controlador (HTTP), servicio (reglas) y repositorio (SQL con Kysely). Los servicios usan las reglas del dominio; no hay SQL en los controladores.

**Ciclo de una petición**

1. Fastify recibe la petición; se le asigna un ID para los registros.
2. La guardia JWT valida el token y obtiene `usuario_id`, `empresa_id` y `rol`; la guardia de roles revisa el permiso del endpoint.
3. Un interceptor abre una transacción y ejecuta `set_config('app.empresa_id', ..., true)` y `set_config('app.usuario_id', ..., true)` en esa misma conexión.
4. El servicio y sus repositorios reciben esa transacción por contexto (`AsyncLocalStorage`) y nunca piden otra conexión del pool.
5. Al terminar se hace commit; si algo falla, rollback. La conexión vuelve al pool sin configuración residual, porque `set_config` con `true` vale solo para la transacción.
6. Los errores se devuelven como `problem+json` con la regla de negocio violada, por ejemplo `RN-01`.

La API se conecta con el rol `tt_app`, sin superusuario, para que RLS se aplique siempre. Las migraciones corren con otro rol, solo desde el pipeline.

## Datos, trabajos, reportes y notificaciones

**Base de datos.** El esquema es `db/schema.sql`, ya probado: 19 tablas en el esquema `tt`, RLS por `empresa_id`, triggers de bitácora, kilometraje vigente y prohibición de borrar hechos, la función `instanciar_posiciones` y la vista `estado_posiciones`. Al entrar a desarrollo se parte en migraciones de dbmate (`0001_base.sql`, `0002_rls.sql`, ...); nunca se edita una migración ya aplicada.

**Cambios al esquema para esta versión**

| Cambio | Motivo |
| --- | --- |
| Tabla `refresh_tokens` (hash del token, dispositivo, vence, revocado) | Refresh rotativo y cierre de sesión por dispositivo |
| Esquema `pgboss` creado por pg-boss | Cola de trabajos sin Redis |
| Tabla `reportes` (id, tipo, estado, ruta, pedido_por) | Seguimiento de reportes generados en segundo plano |
| Campo `fotos_solo_wifi` en `usuarios` | Pedido del consejo para cuidar los datos del conductor |

**Trabajos en segundo plano (pg-boss)**

| Cola o tarea | Cuándo | Qué hace |
| --- | --- | --- |
| `vencimientos.recalcular` | Tras cada `sync/push` con lecturas de km o intervenciones | Recalcula vencimientos del vehículo y crea tareas derivadas (RN-07) |
| `vencimientos.diario` | Todos los días a las 5:00 (hora de Bogotá) | Revisa tareas por fecha que vencen hoy |
| `notificaciones.enviar` | Cuando una tarea cambia de color o se asigna | Envía una sola notificación por cambio de estado |
| `reportes.generar` | Al pedir un reporte | Genera PDF o Excel, lo guarda en el bucket y avisa |
| `fotos.verificar` | Cada hora | Marca fotos sin subir después de 7 días para revisión |
| `mantenimiento.limpiar` | Semanal | Borra refresh tokens vencidos y lotes de sync antiguos |

Cada trabajo es idempotente: si se reintenta, no duplica notificaciones ni tareas.

**Reportes.** El historial de un vehículo para auditoría PESV se genera con `pdfmake`: datos del vehículo, intervenciones con fecha, responsable, kilometraje y fotos en miniatura, y novedades del conductor. El Excel usa `exceljs` con las mismas columnas. El archivo queda en el bucket y se descarga con una URL firmada.

**Notificaciones.** Dos caminos:

- **Desde el servidor (FCM):** asignación de tareas y cambios detectados en otra parte (otro técnico registró algo).
- **Locales en el celular:** el dominio calcula vencimientos con los datos locales y programa avisos con `flutter_local_notifications`, así avisan aunque no haya señal.

## Seguridad

| Amenaza | Control |
| --- | --- |
| Una empresa ve datos de otra | RLS en PostgreSQL con `set_config` por transacción; rol `tt_app` sin superusuario; prueba concurrente de aislamiento en CI |
| Robo de token | Token de acceso de 15 minutos; refresh rotativo guardado como hash; si se reutiliza un refresh ya usado, se revocan todos los del dispositivo |
| Contraseñas filtradas | Argon2id; límite de 5 intentos por minuto por usuario e IP |
| Celular perdido | Base local cifrada con SQLCipher; tokens en el Keystore; el administrador puede desactivar al usuario y la app borra los datos al siguiente contacto |
| Fotos expuestas | Bucket privado; URLs firmadas de 10 minutos; rutas con `empresa_id` |
| Permisos por rol | Guardia de roles en cada endpoint según la matriz de permisos; la app solo oculta botones |
| Datos borrados o alterados | Hechos que no se borran (trigger); bitácora con valor anterior y usuario |
| Inyección de SQL | Kysely con parámetros; nunca SQL armado con texto del usuario |
| Secretos en el código | Secret Manager en la nube; variables de entorno en CI; escaneo de secretos en cada pull request |
| Dependencias vulnerables | Dependabot y `npm audit` / `dart pub outdated` en CI |

**Datos personales (Ley 1581).** Tractotag es encargado de los datos de los empleados del cliente. La región de alojamiento se decide con un abogado antes de recibir datos reales. Los registros de Sentry y Cloud Logging no llevan nombres, teléfonos ni placas: solo IDs.

## Infraestructura, entornos y CI/CD

Se propone Google Cloud porque Firebase (notificaciones) ya es de Google y sus servicios gestionados cubren todo sin Redis. Toda la infraestructura se describe en Terraform, así un entorno se recrea con un comando. La región se elige con el abogado (Ley 1581) antes de datos reales; mientras tanto, desarrollo y staging usan la región más cercana con todos los servicios.

| Recurso | Servicio | Tamaño inicial |
| --- | --- | --- |
| API y worker | Cloud Run (una imagen Docker) | 1 instancia mínima en producción, 0 en staging |
| Base de datos | Cloud SQL para PostgreSQL 16 | Instancia pequeña, copias diarias y recuperación a un punto en el tiempo |
| Archivos | Cloud Storage | Bucket privado por entorno; fotos de más de 2 años a una clase de almacenamiento más barata |
| Secretos | Secret Manager | Contraseña de la base, llave de firma JWT, credenciales de Firebase |
| Imágenes | Artifact Registry | Una imagen por commit en `main` |
| Notificaciones | Firebase (proyecto por entorno) | FCM |
| Monitoreo | Cloud Logging + Sentry + alertas de uptime | Alerta si la API no responde 5 minutos |

El costo mensual se cotiza en S0 con esta configuración (pendiente del consejo). Si pasa de 2.000.000 COP al mes, se revisa.

**Entornos**

| Entorno | Para qué | Datos |
| --- | --- | --- |
| Local | Desarrollo diario con Docker Compose (PostgreSQL + API) y emulador Android | De prueba |
| Staging | Pruebas internas y demos de venta | De prueba |
| Producción | Piloto y clientes | Reales, solo después de decidir la región y probar una restauración |

**CI/CD (GitHub Actions)**

1. **En cada pull request:** lint y pruebas de Dart; lint, tipos y pruebas de la API contra PostgreSQL en contenedor; `db/pruebas.sql`; prueba de aislamiento concurrente; validación del contrato OpenAPI; escaneo de secretos.
2. **Al unir a `main`:** se construye la imagen, se aplican migraciones en staging con dbmate y se despliega la API en Cloud Run staging. Se compila el APK firmado de `staging`, se guarda como artefacto del pipeline y se publica en Firebase App Distribution para los probadores.
3. **Con una etiqueta `vX.Y.Z`:** el mismo artefacto se promueve a producción tras una aprobación manual. Se genera el APK firmado de `prod` y se entrega al piloto por Firebase App Distribution.

Las migraciones siempre son compatibles hacia atrás por una versión, porque habrá celulares con la app vieja sincronizando contra la API nueva.

## Repositorio, convenciones y pruebas

**Un solo repositorio (monorepo)**, para que el contrato, la base y las dos apps cambien juntos:

```text
tractotag/
  apps/
    mobile/          Flutter
    api/             NestJS (api + worker)
  contracts/
    openapi.yaml     el contrato manda: de aquí salen los tipos de la API y del cliente
  db/
    migrations/      dbmate: 0001_base.sql, 0002_rls.sql, ...
    pruebas.sql      reglas de negocio probadas en la base
  plantillas/        3s2.json (y futuras 2s2, 3s3)
  infra/terraform/   staging/ y prod/
  docs/adr/          una decisión por archivo
  tools/             generadores (plantillas, catálogo)
  docker-compose.yml PostgreSQL local
  .github/workflows/
```

**Convenciones**

- Ramas cortas desde `main` (`feat/registro-intervencion`, `fix/sync-duplicados`) y pull request con revisión.
- Commits con Conventional Commits (`feat:`, `fix:`, `chore:`); el changelog sale de ahí.
- Código y nombres técnicos en inglés; textos de la app, tablas y reglas de negocio en español, como el esquema.
- Versionado semántico para la app y la API; la API anuncia en `/v1` la versión mínima de app que acepta.

**Estrategia de pruebas**

| Nivel | Qué se prueba | Herramienta | Meta |
| --- | --- | --- | --- |
| Dominio (Dart) | Vencimientos, color de posición, tareas derivadas | `flutter_test` | 100% de las reglas RN |
| Base de datos | RLS, triggers, unicidad, vista de estado | `db/pruebas.sql` | Pasa en cada PR |
| API | Endpoints, roles, sincronización idempotente | Jest + supertest + Testcontainers | Cada endpoint con caso feliz y de error |
| Aislamiento | 50 peticiones concurrentes de dos empresas | Jest + Testcontainers | Cero lecturas cruzadas |
| Sincronización de punta a punta | Registrar sin señal, cortar a mitad del envío, reenviar | `integration_test` en dispositivo + API en staging | Sin duplicados ni pérdidas |
| Widgets | Pantallas clave: diagrama, registro, novedad | `flutter_test` | Las 5 pantallas del MVP |
| Rendimiento | Diagrama en gama baja | `integration_test` con medición | Menos de 2 s |

**Una historia está terminada cuando:** cumple sus criterios de aceptación, tiene pruebas, pasa CI, funciona sin señal si aplica, y se probó en un Android de gama baja.

## Cambios y plan de la semana S0

| Antes | Ahora | Por qué |
| --- | --- | --- |
| Prisma como ORM | Kysely + node-postgres | Control directo de la transacción donde se fija `app.empresa_id`; Prisma con pool y RLS no estaba probado |
| Redis + BullMQ | pg-boss dentro de PostgreSQL | Un componente menos que operar y pagar |
| Migraciones de Prisma | dbmate con SQL plano | El esquema ya está escrito y probado en SQL |
| Nube sin elegir | Google Cloud (Cloud Run, Cloud SQL, Storage) | Coherente con Firebase; región pendiente del abogado |
| Sin carga inicial | Historia y pantalla de carga inicial (alta por eje) | Pedido del jefe de taller en el consejo |
| Sin aviso al conductor | Pantalla de bienvenida y opción de fotos solo con Wi-Fi | Pedido del conductor en el consejo |

ADR 004 y ADR 008 quedaron reemplazadas por las ADR 009 y 010 (29 de noviembre de 2026); la ADR 011 fija que S0 se hace a costo cero. ADR 001 (Flutter) queda aceptado salvo que el equipo domine React Native.

**Semana S0 (5 días, sin datos reales)**

1. **Día 1:** monorepo, Docker Compose, migraciones con dbmate desde `db/schema.sql`, CI con `db/pruebas.sql`.
2. **Día 2:** API mínima: login, transacción con RLS, `/sync/push` y `/sync/pull` para intervenciones y lecturas de km. Prueba de aislamiento concurrente.
3. **Día 3:** app Flutter: Drift con SQLCipher, cola de salida, motor de sincronización.
4. **Día 4:** diagrama 3S2 con colores y registro de un requinteo sin señal.
5. **Día 5:** pruebas en un Android de gama baja: tiempo del diagrama, cortes de red a mitad del envío, peso de la app y MB por 10 fotos. Registro de la velocidad real del equipo.

**Al terminar S0 se decide:** si la prueba de aislamiento falla o el diagrama tarda más de 2 s, se corrige la arquitectura antes de S1. Si no hay 3 cartas de intención, no se empieza S1 (compuerta del consejo).
