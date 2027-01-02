# Tractotag — Estado de los requerimientos

28 de diciembre de 2026. Compara `docs/matriz-de-requerimientos.md` con lo que existe en el código. Actualizar en cada PR que cambie un estado.

- **Cumple:** se puede hacer desde la app y hay pruebas. Falta comprobarlo en un celular.
- **Parcial:** falta una parte del criterio de aceptación.

De los 31 requerimientos funcionales del MVP (los 18 iniciales, RF-21 y 12 agregados en diciembre): 28 cumplen y 3 están parciales, RF-15, RF-30 y RF-38. "Cumple" es según las pruebas automáticas; ninguno se ha comprobado en un taller.

## Funcionales del MVP

| ID | Estado | Qué hay y qué falta |
| --- | --- | --- |
| RF-01 Vehículos | Cumple | El jefe y el administrador registran, editan, dan de baja y reactivan desde la app (`app-pruebas`, `app-api`). Registrar necesita señal, porque el servidor crea las posiciones y las primeras tareas; lo demás, no |
| RF-02 Acoples | Cumple | Enganchar, cambiar y soltar sin señal; un remolque nunca queda en dos tractos (`app-pruebas`, `app-api`). El diagrama muestra el remolque |
| RF-03 Kilometraje | Cumple | En línea rechaza un valor menor; sin señal lo deja por revisar y los vencimientos se recalculan (`api-reglas`, `app-api`). Quien maneja suma la ruta o marca el tablero desde la pantalla principal (`app-pruebas`) |
| RF-04 Diagrama | Cumple | Dibuja el 3S2, el remolque de 3 ejes y seis configuraciones de camión y bus; se toca por eje y abre la pieza instalada y sus trabajos (`app-pruebas`). Falta medir el tiempo en un celular (RNF-06) |
| RF-05 Colores | Cumple | Los mismos colores que `estado_posiciones` (`app-pruebas`, `app-api`) |
| RF-07 Catálogo | Cumple | El administrador edita y agrega tareas con su intervalo y clases de pieza, sin señal (`app-pruebas`). Una tarea nueva se programa en toda la flota (`api-roles`). Los intervalos son por km, días u horas de motor |
| RF-08 Piezas | Cumple | Se registran en bodega con marca, proveedor, lote, costo y fecha, o al instalarlas; se buscan por código, marca o clase y tienen ficha (`app-pruebas`, `app-api`) |
| RF-09 Mover pieza | Cumple | Al cambiar una pieza se puede traer una instalada en otro lado: se retira de allí en el mismo registro. La ficha muestra dónde ha estado y cuánto rodó, con los últimos 12 meses en el celular (`app-pruebas`, `app-api`) |
| RF-10 Cambio de pieza | Cumple | Sin señal, con motivo y kilometraje; la que sale queda retirada y la que entra, instalada (`app-pruebas`, `app-api`). Los filtros, las bandas y las demás piezas de motor y freno tienen posición propia. Si el administrador agrega varias clases directamente en motor, freno, aire o luces, esas no se pueden cambiar: la base admite una pieza por posición |
| RF-11 Tarea ejecutada | Cumple | Se registra sin señal, exige los datos de la plantilla y programa la siguiente (`app-pruebas`, `api-roles`). El servidor no valida esos datos |
| RF-12 Fotos | Cumple | En trabajos y novedades; un resultado rechazado exige una (`app-pruebas`, `app-api`). Falta probar la cámara en un celular y pasar los archivos a Cloud Storage |
| RF-13 Próxima ejecución | Cumple | Por km, fecha u horas de motor, lo primero que se cumpla (`verificar-db`, `api-servidor`, `api-reglas`, `app-pruebas`). Las horas se escriben junto con el kilometraje y son opcionales (ADR 013) |
| RF-14 Tareas derivadas | Cumple | Al llegar un cambio de llanta o ballesta, el servidor crea el requinteo (`app-api`). Sin señal, la app anuncia a qué kilometraje toca y la tarea aparece al sincronizar |
| RF-15 Notificaciones | Parcial | El celular avisa al técnico cuando le asignan una tarea o una suya se acerca o vence, y al jefe lo de la flota y las novedades, una vez por cambio y con la app cerrada (`app-pruebas`, `app-emulador`). Lo revisa cerca de una vez por hora; para que llegue al instante hace falta Firebase |
| RF-16 Asignar tareas | Cumple | El jefe asigna, cambia o quita sin señal y el técnico lo ve en "Mis tareas" al sincronizar (`app-pruebas`, `app-api`, `api-roles`). Se entera por el aviso del celular (RF-15) o al abrir la app |
| RF-19 Panel | Cumple | La pestaña Tareas del jefe y el administrador filtra por estado, sistema y placa (`app-pruebas`) |
| RF-21 Reporte PESV | Cumple | El jefe y el administrador lo piden desde el vehículo, en PDF o Excel, con período, fotos y novedades del conductor (`app-pruebas`, `app-api`, `api-servidor`). Necesita señal |
| RF-22 Usuarios y roles | Cumple | Permisos por rol; el administrador crea, edita y desactiva usuarios y da contraseñas, y cada uno cambia la suya (`app-pruebas`, `app-api`, `api-roles`). Al desactivar a alguien, su acceso termina en 15 minutos como máximo |
| RF-23 Varias empresas | Cumple | Sin fugas en 50 peticiones simultáneas (`api-aislamiento`). Pentest de aislamiento, fuerza bruta, inyección SQL, tokens y permisos: 45/45 (`api-seguridad`) |
| RF-26 Gestión de tareas | Cumple | Crear, asignar, reprogramar y cancelar desde el camión, desde una pieza y desde la lista, sin señal (`app-pruebas`, `app-api`, `verificar-db`). El administrador hace todo menos asignar |
| RF-27 Suspensión y motor | Cumple | Se elige al registrar o editar y el diagrama cambia (`app-pruebas`, `app-api`, `api-crud`, `verificar-db`). Los intervalos de las revisiones nuevas son de referencia: falta validarlos con un taller |
| RF-28 Modelos y repuestos | Cumple | 60 modelos y 175 repuestos, con fuente donde la hay ([lista](repuestos-y-modelos.md)). Las referencias se contrastaron el 27 de diciembre de 2026 con guías de fabricantes y vendedores; ninguna se comprobó en un camión |
| RF-30 Actualizaciones | Parcial | La app avisa y abre la descarga (`app-pruebas`, `api-crud`). La demo ya se firma con una llave fija; falta comprobar que una versión se instala encima de otra y crear la llave de la app definitiva |
| RF-31 Novedades | Cumple | Con foto y sin señal; el técnico o el jefe la marca atendida (`app-pruebas`, `api-servidor`) |
| RF-32 Inspecciones | Cumple | Cualquier posición; rechazada queda en rojo hasta que otra la apruebe (`app-pruebas`) |
| RF-33 Precios | Cumple | Pestaña Repuestos con total, precio por fila y filtro de los que no tienen; repuestos por vehículo y duración por marca (`app-pruebas`). Avisa cuando un repuesto pasa del 80 % de lo que suele durar, y el reporte PDF y Excel lo incluye. Adelanta parte de RF-20 |
| RF-35 Horas de motor | Cumple | Ver RF-13 |
| RF-36 Demostración | Cumple | Probada en emulador con Android 9 y 15, sin red (`demo.yml`) |
| RF-37 Camiones y buses | Cumple | Siete configuraciones, frenos de aire o hidráulicos, gasolina y tareas por tipo (`verificar-db`, `api-crud`, `app-pruebas`). No hay eléctricos ni articulados |
| RF-38 Ficha técnica | Parcial | Torque del modelo al requintar, intervalos de 5 motores, repuestos compatibles y duración esperada (`app-pruebas`). Faltan torques importantes: las grapas de Kenworth, Volvo e International y todo lo de Hino, JAC, Foton, Scania y Mercedes-Benz ([lista](repuestos-y-modelos.md)) |
| RF-39 Luces y códigos | Cumple | 11 luces y 34 códigos con fuente ([lista](repuestos-y-modelos.md)), sin señal (`app-pruebas`). La persona los escribe: la app no se conecta al motor. Vienen de Cummins y Freightliner; otras marcas pueden cambiar |

RF-29 (datos de desgaste) está en exploración: la base guarda la duración y el administrador da o retira el permiso, pero no se vende nada ni hay a quién.

También hay un plan individual (RF-34) para quien maneja su propio camión, con registro por Google (`api-google`, `app-pruebas`, ADR 017). Está apagado hasta configurar `GOOGLE_CLIENT_ID` y falta probarlo con una cuenta real.

La app está en español, inglés, portugués, alemán y francés (RF-41, `app-pruebas`, ADR 025). Las traducciones las hizo Claude: falta que las lea alguien que hable cada idioma y conozca de camiones, empezando por las luces y las tareas. Los mensajes del servidor, los reportes y la política siguen en español (CAM-01).

Las cuentas se crean desde la app: la de empresa con NIT y la personal con documento (RF-40, `api-registro`, `api-google`, `app-pruebas`, ADR 024). El registro con contraseña está apagado salvo con `REGISTRO_ABIERTO=1`: falta conectar el servicio de correo y cerrar los puntos legales antes de encenderlo en público.

Quien olvida la contraseña la cambia con un código que llega a su correo, y las cuentas con contraseña se crean solo después de comprobar el correo (RF-46, RF-47, `verificar-db`, `api-correo`, `app-pruebas`, ADR 029). Está apagado hasta poner `SMTP_URL`: falta el dominio, la cuenta en Resend y enviar un correo real (CAM-12).

En Perfil, Configuración se eligen idioma, tema, tamaño de letra y kilómetros o millas (RF-48, RF-49, `app-pruebas`). Los reportes en PDF y Excel siguen en kilómetros. Falta verlo en un celular.

Cada quien puede borrar su cuenta desde Perfil o desde la página `/borrar-cuenta` del servidor (RF-42, `verificar-db`, `api-registro`, `api-google`, `app-pruebas`, `app-api`, ADR 026). A quien trabaja en una empresa se le quitan los datos y quedan sus trabajos; un plan personal o el único administrador borran todo. Falta que lo revise un abogado (CAM-02).

La base guarda cuándo estuvo activo cada vehículo y cuántos hubo cada día, para saber qué cobrar (RF-43, `verificar-db`). También calcula lo que paga cada cuenta el día 1 (`db/cobro.sql`).

El usuario puede conectar su propio Claude y pedirle que registre la flota desde un Excel (RF-45, `api-conector`, ADR 027). Falta el servidor en internet y probarlo con un Claude real.

La prueba gratis, el pago mensual o anual y el límite a quien no paga ya están (RF-44, `verificar-db`, `api-cobros`, `app-pruebas`), apagados hasta poner `COBROS=1`. El dueño anota cada pago con `make pago`; el pago automático por PSE necesita una cuenta en una pasarela. Falta probarlo en un celular y que el contador confirme el IVA (CAM-03).

El técnico escribe la referencia y ve cuánto cobra cada proveedor (RF-50). El jefe y el administrador llevan esa lista y ven los costos por vehículo, clase, marca y proveedor, con descarga en PDF y Excel (RF-51). Ambas con `verificar-db`, `api-roles`, `api-servidor` y `app-pruebas`.

El administrador tiene papeles que vencen, resumen del mes, compras por aprobar, mínimos en bodega, gastos, quién cambió qué y un grupo de técnicos para cada jefe (RF-55 a RF-61, `verificar-db`, `api-servidor`, `app-pruebas`, `app-api`, CAM-19). Todo funciona sin señal, menos la bitácora y el valor de aprobación. Falta verlo en un celular y con una empresa real.

Cada repuesto guarda su número de factura y cada proveedor su NIT o cédula. El jefe y el administrador descargan la lista de compras para el contador, en PDF o Excel (RF-62, `api-servidor`, `app-pruebas`, CAM-21). No es un documento oficial ni separa el IVA; falta que un contador diga si le sirve.

El jefe y el administrador cuentan la bodega desde la app, sin señal, y descargan cada inventario en PDF o Excel (RF-63, `verificar-db`, `api-servidor`, `app-pruebas`, `app-api`). El superusuario de la empresa decide si los demás administradores agregan vehículos (RF-64, las mismas pruebas). Falta ver ambos en un celular.

RF-21 entró al MVP después de la propuesta. De RF-06 ya están los remolques de 3 ejes (3S3); falta el tractocamión de 2 ejes (2S2). De RF-20 ya está el costo en repuestos por kilómetro; la mano de obra se anota aparte, en Gastos, y no entra en ese costo. RF-17, el checklist de RF-18, RF-24 y RF-25 son de la fase Crecimiento y no se han empezado.

## Reglas de negocio

| ID | Estado | Dónde |
| --- | --- | --- |
| RN-01, RN-02 | Cumple | Índices únicos de `instalaciones` y `actualizar_estado_pieza` |
| RN-03 | Cumple | `aplicar_lectura_km` |
| RN-04 | Cumple | `estado_posiciones`, `cerrar_tarea` y `programar_iniciales`; km, fecha y horas de motor |
| RN-05 | Cumple | `cerrar_tarea` |
| RN-06 | Cumple | `estado_posiciones` |
| RN-07 | Cumple | `crear_tareas_derivadas` |
| RN-08 | Cumple | `sync_push` |
| RN-09 | Cumple | `prohibir_borrado` y `bitacora` |
| RN-10 | Cumple | `validar_tarea` y `programar_iniciales` |
| RN-11 | Cumple | `ajustar_posiciones` |
| RN-12 | Cumple | La app no envía la intervención; sin ella no hay tarea derivada |
| RN-13 | Cumple | `desgaste_agregado` |
| RN-14 | Cumple | `validar_acople` e `instanciar_posiciones` |
| RN-15 | Cumple | `ficha_test.dart` exige la fuente de cada torque |
| RN-16 | Cumple | `borrar_cuenta` y `suprimir_persona`; al único administrador se le avisa qué se borra |
| RN-20 | Cumple | `GastoDelMes`, en la app |
| RN-21 | Cumple | `validar_solicitud` |
| RN-22 | Cumple | Una restricción de `documentos` y `quitar_datos` |
| RN-23 | Cumple | `bitacora.controller.ts` (`api-servidor`) |
| RN-24 | Cumple | `validar_inventario` y `aplicar_inventario` |
| RN-25 | Cumple | `permitir_vehiculo`, `permitir_ajuste` y `proteger_superusuario` |

## No funcionales

| ID | Estado | Nota |
| --- | --- | --- |
| RNF-01 Sin conexión | Parcial | La app guarda, reenvía el mismo lote y no pierde la cola (`app-pruebas`, `app-api`). En emulador con Android 9 y 15, lo guardado sin señal llegó una sola vez después de cerrar la app y reconectar (`app-emulador`); falta en celulares |
| RNF-02 Conflictos | Cumple | Por cada campo gana el cambio que se hizo más tarde, según la hora del celular; el otro queda en la bitácora (`db/pruebas-sync.sql`). La app no muestra que un cambio perdió, solo el valor vigente |
| RNF-03 Menos de 2 minutos | Sin medir | La app ya guarda cuánto toma cada registro, también sin señal, y `make piloto` da el promedio y cuántos pasan de 2 minutos por empresa (`app-pruebas`, `app-api`, `api-reglas`, `verificar-db`). Faltan técnicos usándola |
| RNF-04 Sol y guantes | Parcial | 48 px y contraste AA en flota y vehículo (`app-pruebas`); falta verla al sol |
| RNF-05 Android 9 o superior | Parcial | Compila para Android 9. La prueba en emulador pasa en Android 9 y 15 (`app-emulador`); faltan 3 celulares |
| RNF-06 Diagrama en 2 s | Parcial | En el emulador, con 200 registros, 0,8 s la primera vez y 0,6 s las siguientes (`make medir-diagrama`). Con el procesador limitado, la primera ronda los 2 s: falta medirlo en un celular de gama baja (CAM-10) |
| RNF-07 Fotos de menos de 500 KB | Parcial | La app reduce hasta quedar por debajo (`app-emulador`); falta ver la calidad con fotos reales |
| RNF-08 Seguridad | Parcial | Contraseñas con Argon2id; HTTPS llega con el despliegue. Límite de intentos y sesiones que se pueden cerrar (`api-servidor`). Pentest sin hallazgos de alto riesgo; un 500 de bajo riesgo corregido |
| RNF-09 Trazabilidad | Cumple | Bitácora con usuario, fecha y valor anterior |
| RNF-10, RNF-11 | Sin medir | Requieren despliegue y prueba de carga |
| RNF-12 Datos personales | Parcial | La política y los términos se leen antes de aceptarlos, en la app y en una página web, y el servidor guarda qué versión se aceptó. Si la política cambia, la app lo avisa. El administrador descarga todos los datos y borra los de quien ya no está (`verificar-db`, `api-servidor`, `api-correo`, `app-pruebas`). Faltan los datos de la empresa y el abogado |
