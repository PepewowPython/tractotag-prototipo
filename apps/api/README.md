# apps/api — API de Tractotag

NestJS 12 sobre Fastify 5, `pg` y Argon2id: inicio de sesión, sincronización offline y rutas en línea de flota, piezas, catálogo y tareas.

```bash
make db                # base local con la flota ficticia
make api               # API en http://127.0.0.1:3000
make api-pruebas       # todas las pruebas de CI
```

## Rutas

| Ruta | Qué hace |
| --- | --- |
| `GET /privacidad` · `GET /terminos` | Páginas públicas con la política y los términos |
| `GET /v1/bitacora` | Quién cambió qué y qué decía antes; el administrador ve a todos y el jefe, solo a su grupo de técnicos |
| `POST /v1/empresa/exportacion` | Excel con todos los datos de la empresa; administrador o cuenta personal |
| `POST /v1/usuarios/:id/suprimir` | Quita los datos de una persona que ya no está; solo el administrador |
| `GET /v1/version` | Versión publicada de la app; pública |
| `PATCH /v1/empresa` | Autorizar o retirar el uso de los datos de desgaste, o fijar desde qué valor se aprueban las compras; solo el administrador |
| `GET /health` | Estado de la API y de la conexión a la base |
| `POST /v1/auth/login` | `usuario` (correo o teléfono), `clave` y `dispositivo_id`; devuelve token de acceso (15 min) y refresh token (30 días) |
| `POST /v1/auth/codigo` · `POST /v1/auth/recuperar` | Código de 6 números al correo; contraseña nueva con ese código. Necesitan `SMTP_URL` |
| `POST /v1/auth/refresh` | Tokens nuevos; revisa que el usuario siga activo y su rol actual. Reutilizar uno viejo cierra la sesión |
| `POST /v1/auth/logout` | Cierra la sesión de este celular |
| `POST /v1/auth/clave` · `POST /v1/auth/politica` | Cambio de clave propia; aceptación de la política de datos |
| `GET`, `POST /v1/usuarios` · `PATCH /v1/usuarios/:id` | Usuarios de la empresa; solo el administrador escribe |
| `POST /v1/sync/push` | Aplica un lote de la cola de salida (máx. 500 cambios). Idempotente |
| `GET /v1/sync/pull?cursor=&limite=` | Cambios con `seq > cursor`, en orden y por tabla |
| `GET`, `POST /v1/vehiculos` | Lista y registro; con `configuracion` crea las posiciones |
| `GET`, `PATCH /v1/vehiculos/:id` | Ficha con posiciones, color y pieza instalada; edición y baja |
| `POST /v1/vehiculos/:id/km` | Kilometraje; uno menor al vigente responde 409 |
| `GET`, `POST /v1/piezas` · `GET`, `PATCH /v1/piezas/:id` | Búsqueda por `codigo`, registro, ficha y corrección |
| `/v1/catalogo/tipos-pieza` y `/v1/catalogo/plantillas` | `GET`, `POST` y `PATCH /:id`; solo el administrador escribe |
| `GET /v1/vehiculos/:id/historial` · `GET /v1/piezas/:id/historial` | Historial completo en línea |
| `GET /v1/configuraciones/:codigo` | Plantilla de ejes |
| `POST /v1/fotos/subida` · `GET /v1/fotos/:id/url` | URL firmadas para subir y ver fotos |
| `POST /v1/reportes/vehiculo/:id` · `GET /v1/reportes/trabajos/:id` | Historial en PDF o Excel (jefe y administrador) |
| `PUT /v1/dispositivos/:id` | Versión de la app y token de avisos del celular |
| `GET /v1/tareas/vencimientos` | Panel de vencidas y próximas, por estado, vehículo y sistema (jefe y administrador) |
| `POST /v1/tareas/:id/asignar` | El jefe asigna una tarea a un técnico |

Las listas de vehículos y piezas devuelven `siguiente`; se envía en `?pagina=` para la página que sigue.

Usuarios ficticios de las semillas, todos con la clave `tractotag-dev`: `jefe@demo.tractotag.test`,
`tecnico@demo.tractotag.test`, `admin@demo.tractotag.test`, el conductor `3000000001` (Transportes Demo) y `jefe@prueba.tractotag.test`
(Carga de Prueba).

`make demo` suma 15 vehículos ficticios con historial, vencimientos y novedades. Agrega los técnicos `camila@demo.tractotag.test` y
`andres@demo.tractotag.test` y los conductores `3000000011`, `3000000012` y `3000000013`, con la misma clave.

## Cómo se protege cada empresa

1. La empresa, el usuario, el rol y el celular salen **solo del JWT** firmado (HS256). Ningún encabezado
   ni campo del cuerpo puede cambiarlos; la prueba de aislamiento lo comprueba con `x-empresa-id`.
2. Cada petición abre una transacción y fija `app.empresa_id`, `app.usuario_id` y `app.rol` con
   `set_config(..., true)`, que se borran al terminar. La conexión vuelve al pool limpia.
3. La API se conecta como `tt_api`, que no es dueño de las tablas: Row Level Security aplica siempre.
4. `tt.sync_push` revisa que cada llave foránea enviada (vehículo, posición, pieza...) sea de la misma
   empresa, porque las llaves foráneas de PostgreSQL no pasan por RLS.

## Dónde está la lógica

Las reglas de la sincronización están en PostgreSQL, en `tt.sync_push` y `tt.sync_pull`; vale la migración más reciente que las define. La API valida la forma de la petición, autentica y las llama. Se prueban con `make verificar-db` y `make api-roles`. La guía para la app es `docs/sincronizacion.md`.

- **Push:** permisos por rol, qué operación acepta cada tabla (los hechos solo se insertan o anulan, RN-09), campos que fija el
  servidor (`creado_por`, `km_actual`, `por_revisar`...), referencias de otra empresa, idempotencia por
  `lote_id` y por `id`, y dos llantas en la misma posición, que se aceptan con `por_revisar` y vuelven en `conflictos`.
- **Pull:** cada escritura toma un candado compartido de su empresa antes de tomar su `seq`, y el pull lo toma
  exclusivo. Así el pull espera a las escrituras en curso y el cursor nunca se salta una fila que confirmó tarde.

Las rutas en línea que escriben usan `DbService.escribir`, que toma el mismo candado antes de tocar filas.

## Configuración

| Variable | Para qué |
| --- | --- |
| `DATABASE_URL`, `JWT_SECRET` | Obligatorias. `make setup` crea las locales |
| `URL_PUBLICA` | Obligatoria. Dirección con la que el celular llega a la API; con ella se arman las URL de fotos y reportes. En local se cambia con `TT_URL_PUBLICA` |
| `CARPETA_ARCHIVOS` | Dónde se guardan fotos y reportes (`/datos` en la imagen) |
| `APP_CONSTRUCCION_MINIMA`, `APP_CONSTRUCCION_ULTIMA`, `APP_URL_DESCARGA` | Aviso de versión nueva en la app (ADR 021). Sin dirección no se avisa |
| `GOOGLE_CLIENT_ID` | Ingreso con Google. Vacío, queda apagado |
| `REGISTRO_ABIERTO` | Con `1` se pueden crear cuentas con contraseña desde la app, de empresa con NIT o personales con documento (ADR 024). Apagado por defecto |
| `SMTP_URL`, `CORREO_DE` | Servicio de correo y remitente, para los códigos (ADR 029). Vacías, no se envía nada. En producción, `REGISTRO_ABIERTO=1` sin ellas no deja arrancar. Se prueba con `make probar-correo PARA=...` |
| `COBROS` | Con `1` la app muestra cómo va la cuenta, y la que se atrasa en un pago no puede registrar (RF-44). Apagado por defecto |
| `MINUTOS_TOKEN`, `DIAS_REFRESH`, `GRACIA_REFRESH_SEGUNDOS` | Duración de la sesión: 15, 30 y 60 por defecto |

## Conector para Claude (RF-45)

`/mcp` es la dirección que el usuario agrega en Claude. `/conectar` es la página donde da el permiso, y `/.well-known/oauth-*` le dice a Claude cómo pedirlo. Van sin `/v1`. En producción `URL_PUBLICA` debe ser la dirección `https` exacta: con ella se arma el permiso. El código está en `src/conector` y la prueba es `make api-conector`.

## Dependencias

- **Node:** la imagen y CI usan Node 24 (LTS). El mínimo es 22.12: `file-type`, que llega con NestJS 12, pide Node 22, y el 20 ya no recibe correcciones.
- **NestJS 12** se publica solo como ESM. La API sigue en CommonJS y lo carga con `require(esm)`, que esas versiones de Node ya traen activo.
- **`exceljs`:** la 4.4.0 es la última publicada y pide versiones viejas de `unzipper` y `uuid`. `overrides` en `package.json` las sube a las corregidas. `unzipper` solo se usa al leer libros por partes y `uuid` en formatos condicionales; la API solo escribe libros y no usa ninguno de los dos. No aceptar la baja a `exceljs@1.7.0` que sugiere `npm audit fix --force`.
- **Revisar:** `npm audit --omit=dev`.

## Antes de desplegar

- **Archivos:** hoy van a una carpeta. En Cloud Run se perderían al reiniciar: hay que cambiar `AlmacenService` por Cloud Storage.
- **Límite de intentos de login:** cuenta en memoria (10 fallos por usuario y dirección, 100 por dirección, cada 15 minutos). Detrás de un proxy hay que configurar la dirección real del cliente; si no, todos comparten el mismo límite.
- **Reportes:** se generan en el mismo proceso, uno a la vez. Si se reinicia, el trabajo queda `fallido` a los 10 minutos.

Lo demás que falta para producción está en `docs/arquitectura.md`.
