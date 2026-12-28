# Tractotag — Arquitectura

27 de diciembre de 2026. Describe lo que está construido. Lo que falta para producción está al final. Las razones de cada decisión están en el [registro de decisiones](registro-de-decisiones-de-arquitectura-adr.md).

## En una mirada

El celular trabaja siempre sobre su propia base cifrada. Lo que se registra entra a una cola y viaja al servidor cuando hay señal. Las reglas del mantenimiento viven en PostgreSQL, así valen igual para lo que llega de la app y para lo que entra en línea.

```mermaid
flowchart LR
  P[Pantallas] --> L[(Base local cifrada)]
  L --> M[Motor de sincronización]
  M <-->|push y pull| A[API NestJS]
  A --> B[(PostgreSQL: reglas y RLS)]
  A --> F[Archivos: fotos y reportes]
```

| Capa | Tecnología | Dónde |
| --- | --- | --- |
| App | Flutter, Android 9 o superior | `apps/mobile/` |
| Estado y rutas | Riverpod 3, go_router | `lib/app/` |
| Base local | Drift sobre SQLCipher | `lib/core/db/` |
| Sincronización | Cola de salida y cursor `seq` | `lib/core/sync/` |
| Segundo plano y avisos | WorkManager, notificaciones locales | `lib/core/avisos/` |
| API | NestJS 12 sobre Fastify 5, `pg` sin ORM | `apps/api/` |
| Base | PostgreSQL 16, esquema `tt`, dbmate | `db/` |
| Contrato | OpenAPI 3.1 | `contracts/openapi.yaml` |

## La base manda

- **Aislamiento:** cada tabla lleva `empresa_id` y Row Level Security. La API se conecta como `tt_api`, que no es dueño de las tablas, y fija la empresa en cada transacción desde el token.
- **Reglas en triggers:** cerrar una tarea y programar la siguiente, crear el requinteo, mover el estado de las piezas, no bajar el kilometraje. La lista está en el [modelo de datos](modelo-de-datos.md).
- **Los hechos no se borran:** trabajos y lecturas se anulan con motivo. La bitácora guarda el valor anterior.
- **Sincronización:** permisos por rol, idempotencia por lote y por fila, y conflictos resueltos campo por campo según la hora del celular. El detalle está en [sincronización](sincronizacion.md).

## Vehículos y diagramas

Una plantilla por configuración de ejes: `3S2` para tractocamión y remolque de 2 ejes; `S3` para remolque de 3; `C2`, `C2S` y `C3` para camiones; `B2`, `B2S` y `B3` para buses. Las genera `tools/gen_plantillas.py`, que revisa que ninguna pieza se encime, y la app lleva una copia.

Una posición con `solo` existe únicamente en los vehículos con esa suspensión, combustible o frenos. Si el vehículo cambia, la base crea las que faltan y apaga las que sobran, sin perder historial (ADR 019 y 022).

## Catálogos de referencia

Los modelos, repuestos, torques y motores van dentro de la app, en `assets/catalogo/`, para que funcionen sin señal. No están en la base porque no son de ninguna empresa y cambian con cada versión. Todos los torques llevan su fuente y una prueba lo exige (ADR 023). El catálogo de tareas y clases de pieza sí es de cada empresa.

## Seguridad

| Amenaza | Control |
| --- | --- |
| Una empresa ve datos de otra | RLS, empresa solo desde el token, 50 peticiones simultáneas en CI |
| Robo de token | Acceso de 15 minutos; refresh rotativo guardado como hash; reutilizar uno viejo cierra la sesión |
| Contraseñas | Argon2id y límite de intentos. Se recuperan con un código al correo que vence, se bloquea a los 5 fallos y se guarda solo como huella (ADR 029) |
| Celular perdido | Base cifrada, llave en el Keystore y sesiones que el administrador puede cerrar |
| Fotos y reportes | Solo con dirección firmada que vence |
| Permisos | Los exige la base; la app solo esconde botones |

Las pruebas de seguridad y sus resultados están en [pentest](pentest.md).

## Ajustes de cada celular

Idioma, tema, tamaño de letra y unidad de distancia se guardan en el celular y no se envían. **La base y la API solo conocen kilómetros enteros:** la app convierte a millas al mostrar y al escribir, en un solo lugar, `lib/core/distancia.dart` (ADR 029). Los colores se piden por nombre en `lib/app/theme.dart`, que da el del tema elegido.

## Cómo se prueba

| Qué | Con qué |
| --- | --- |
| Migraciones, reglas, permisos y sincronización | `make verificar-db` |
| API: aislamiento, roles, CRUD, reportes, seguridad | `make api-pruebas` |
| App: base local, sincronización, pantallas, ficha técnica, demo | `make app-pruebas` |
| App contra la API real | `make app-api` |
| App completa en Android 9 y 15 | `make app-emulador` |

CI corre todo en cada pull request, menos los emuladores, que corren al llegar a `main` o a mano.

## Lo que falta para producción

| Falta | Por qué no está |
| --- | --- |
| Servidor publicado, con HTTPS y copias de seguridad probadas | Cuesta, y no hay cliente (ADR 011). El diseño previsto es Google Cloud: Cloud Run, Cloud SQL y Cloud Storage |
| Región de los datos | La decide el abogado antes de recibir datos reales |
| Archivos en Cloud Storage | Hoy van a una carpeta, que en Cloud Run se perdería |
| Avisos al instante con Firebase | Necesita el proyecto de Google. Hoy el celular revisa cerca de una vez por hora |
| Firma fija de la app | La llave la crea y guarda el dueño; la de la demo, con `scripts/crear-llave-demo.sh` |
| Monitoreo y registro de errores | Llega con el despliegue |
| Revisión legal del borrado de cuenta | Ya funciona (ADR 026); falta que un abogado lo confirme |
