# Tractotag — Guía de sincronización para la app

Qué debe enviar, recibir y manejar la app Flutter. El formato exacto está en `contracts/openapi.yaml`; las reglas, en la migración más reciente que define `tt.sync_push`.

## Ciclo

1. **Guardar:** el registro y su cambio en la cola se escriben en la misma transacción local.
2. **Push:** `POST /v1/sync/push` con hasta 500 cambios, en el orden en que se hicieron.
3. **Pull:** `GET /v1/sync/pull?cursor=N` hasta que `hay_mas` sea `false`. El cursor se guarda solo después de aplicar la página completa.

Nunca dos sincronizaciones a la vez. Cada lote lleva un `lote_id` fijo: si se corta la red, se reenvía **el mismo lote con el mismo id** y el servidor devuelve la misma respuesta sin repetir nada.

## Quién puede enviar qué

| Tabla | Operaciones | Conductor | Técnico | Jefe de taller | Administrador |
| --- | --- | --- | --- | --- | --- |
| `lecturas_km` | insert, anular | ✓ | ✓ | ✓ | ✓ |
| `novedades` | insert | ✓ | ✓ | ✓ | — |
| `novedades`, solo `estado` | update | — | ✓ | ✓ | — |
| `fotos` | insert | Solo de sus novedades | ✓ | ✓ | ✓ |
| `intervenciones` | insert, anular | — | ✓ | ✓ | — |
| `instalaciones` | insert, cerrar | — | ✓ | ✓ | — |
| `acoples` | insert, cerrar | — | ✓ | ✓ | ✓ |
| `piezas` | insert, update | — | Solo insert, con su instalación en el mismo lote | ✓ | ✓ |
| `vehiculos`, `proveedores`, `precios_repuesto` | insert, update | — | — | ✓ | ✓ |
| `tareas_programadas` | insert, update | — | — | ✓ | ✓, sin asignar |
| `tipos_pieza`, `plantillas_tarea` | insert, update | — | — | — | ✓ |
| `documentos` | insert, update | — | — | ✓ | ✓ |
| `solicitudes` | insert | — | ✓ | ✓ | ✓ |
| `solicitudes` | update: marcar comprada | — | — | ✓ | ✓ |
| `solicitudes` | update: aprobar o rechazar (RN-21) | — | — | — | ✓ |
| `gastos` | insert, anular | — | — | ✓ | ✓ |
| `inventarios` | insert, anular | — | — | ✓ | ✓ |

Conductor y técnico registran y anulan solo lo propio. La app oculta lo que el rol no puede hacer, pero quien decide es el servidor.

Si el superusuario lo apagó, a los demás administradores se les rechaza registrar o reactivar un vehículo (RN-25).

## Lo que la app no envía

El servidor lo calcula y llega en el siguiente pull. La app puede mostrarlo de inmediato en su base local, pero no encolarlo:

- Las piezas que un inventario saca de bodega, o las que vuelven al anularlo: basta con enviar el inventario.
- El cierre de la tarea y la siguiente programación: basta con enviar la intervención con `tarea_id`.
- El requinteo que genera un cambio de llanta o ballesta.
- El estado de la pieza.
- `km_actual`, `horas_actual`, `creado_por`, `por_revisar`, `seq` y las fechas de creación.

## Cambiar una tarea

Todo va como `tareas_programadas` update. Una tarea cerrada o cancelada ya no acepta cambios.

- **Asignar:** el jefe envía `asignada_a` (o `null` para quitarla) y **nada más**: el estado lo pone la base. Solo se aceptan técnicos activos.
- **Reprogramar:** solo `vence_km`, `vence_fecha` o `vence_horas`.
- **Cancelar:** `estado: cancelada` con `motivo_cancelacion`; sin motivo se rechaza (RN-10).

## Cambiar el equipo de un vehículo

Al cambiar los ejes, la suspensión, los frenos o el combustible, el servidor ajusta las posiciones y el celular las recibe en la siguiente descarga (RN-11).

## Dos personas editan lo mismo sin señal

Vale para los `update` de vehículos, piezas, proveedores, precios de repuestos, tareas, tipos de pieza y plantillas (RNF-02, ADR 015):

- Se compara **campo por campo** con `hecho_en`, la hora del celular. Gana el cambio que se hizo más tarde, aunque haya llegado primero.
- El valor que pierde queda en la bitácora como `DESCARTADO` y se reporta en `conflictos`. Los demás campos del mismo cambio sí se aplican.
- El celular que perdió recibe el valor vigente en el siguiente pull, sin hacer nada.
- Una hora futura cuenta como la hora en que llegó. Un reloj atrasado sí puede hacer perder un cambio.

## Un cambio de pieza completo

Los cuatro cambios van en el mismo lote y en este orden:

1. `piezas` insert, si la nueva no existe. El técnico puede, porque la instala en el mismo lote.
2. `instalaciones` cerrar, con `hasta`, `km_hasta` y `motivo_retiro`.
3. `instalaciones` insert, con la pieza nueva.
4. `intervenciones` insert, tipo `cambio_pieza`, con `pieza_sale_id` y `pieza_entra_id`.

Si se invierten 2 y 3, la nueva queda `por_revisar`, porque la posición sigue ocupada.

Cada cambio se acepta o se rechaza por separado. Si el servidor rechaza la pieza nueva, por ejemplo porque otro celular ya usó ese código, la que salió queda retirada y el resto aparece en "Por corregir". La app lo evita revisando el código contra su base antes de guardar.

Un resultado `rechazado` exige `observaciones` y una foto **en el mismo lote** (RN-08).

## Respuestas

| Respuesta | Qué hace la app |
| --- | --- |
| 200, en `aplicados` o `duplicados` | Borra el cambio de la cola |
| 200, en `rechazados` | No reintenta. Muestra el `motivo` y deja corregir. `indice` dice cuál cambio del lote falló: los demás de la misma fila entraron |
| 200, en `conflictos` | Se guardó, pero queda por revisar, o algún campo ya tenía un cambio más reciente. Quita el cambio de la cola; la app todavía no muestra el motivo |
| 401 | Renueva el token y repite. Si falla, pide iniciar sesión **sin borrar la cola** |
| 403 | El celular no está registrado para este usuario: iniciar sesión de nuevo |
| 410 | Cambió su rol, su vehículo o su remolque: envía la cola, borra los datos descargados y hace una carga inicial con `cursor=0` |
| 413 | Divide el lote y usa un `lote_id` nuevo por parte |
| 500, 503 o sin red | Reintenta el mismo lote con espera creciente: 30 s, 1 min, 2 min, hasta 30 min |

## Qué recibe cada quien

- **Mecánico externo (CAM-30):** nada. `sync_pull` y `sync_regla` dejan pasar solo a los cuatro roles de la empresa, y la API le cierra `/sync`. Lo suyo va en línea por `/externo/...`.
- **Conductor:** los vehículos a su cargo (`vehiculos.conductor_id`) y los remolques enganchados, con sus posiciones, tareas, piezas instaladas, trabajos y novedades. Sin costos, lista de precios, proveedores ni contactos.
- **Técnico, jefe de taller y administrador:** toda la empresa.
- **Carga inicial (`cursor=0`):** de trabajos, kilometrajes, fotos, instalaciones cerradas, tareas cerradas y novedades cerradas, solo los últimos 12 meses. Lo anterior se consulta en línea en `/vehiculos/{id}/historial`. Después de esa carga todo lo nuevo llega, sin importar su fecha.

Un conductor puede enviar sin señal el kilometraje o una novedad de un vehículo que ya no tiene a cargo: el hecho ocurrió y se acepta. En línea, `POST /vehiculos/{id}/km` responde 403.

## Fotos

1. La fila de `fotos` viaja en el lote, con su intervención o novedad. `ruta` puede ser el nombre local: el servidor pone la definitiva.
2. Cuando hay buena señal, la app pide `POST /fotos/subida` con el tamaño exacto del JPEG (máximo 1 MB).
3. Envía el archivo con `PUT` a la `url` recibida, con `content-type: image/jpeg` y sin el token de acceso.
4. El servidor marca `subida = true`, que llega en el siguiente pull. Si la subida responde 409, la foto ya estaba: se quita de la cola.

## Sesión

El refresh token cambia en cada renovación. Si se pierde la respuesta, la app puede repetir con el mismo durante 60 segundos. Después de ese lapso, usar uno viejo cierra la sesión completa, porque significa que hay dos copias. Nunca deben correr dos renovaciones a la vez.

## Límites actuales del servidor

- No se validan los `datos_requeridos` de una plantilla (por ejemplo, el torque). La app los debe exigir en el formulario.
