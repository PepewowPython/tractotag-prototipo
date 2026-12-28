# Tractotag — Registro de decisiones de arquitectura (ADR)

28 de noviembre de 2026 · comparado con el código el 25 de diciembre de 2026 (hasta la ADR 028)

Cada decisión técnica importante queda aquí con su contexto, lo que se descartó y lo que implica. Una decisión no se borra: si cambia, se marca como reemplazada y se agrega una nueva. Si lo construido se apartó de ella, lo dice el párrafo **Cómo quedó**.

## Índice

**En uso, por confirmar** quiere decir que ya está en el código y falta que el dueño del proyecto la apruebe. Las decisiones 004 y 008 fueron reemplazadas por la 009 y la 010; de la 009, la 012 aplazó Kysely y pg-boss.

| ADR | Decisión | Estado |
| --- | --- | --- |
| 001 | La app móvil se hace en Flutter | En uso, por confirmar |
| 002 | La app trabaja primero sobre SQLite local (offline-first) | Aceptada |
| 003 | Sincronización con hechos que solo se agregan, cola de salida y UUIDv7 | Aceptada |
| 004 | Backend como monolito modular en NestJS | Reemplazada por 009 |
| 005 | PostgreSQL con Row Level Security por empresa | Aceptada |
| 006 | Diagrama 2D desde plantillas JSON por configuración de ejes | Aceptada |
| 007 | Fotos en un bucket privado con URLs firmadas | Aceptada |
| 008 | Servicios gestionados en la nube con contenedores | Reemplazada por 010 |
| 009 | NestJS con Kysely, pg-boss y migraciones en SQL con dbmate | Aceptada en parte: sin Kysely ni pg-boss (ADR 012) |
| 010 | Google Cloud, sin Redis, cuando haya un cliente | Aceptada (región pendiente) |
| 011 | Semana S0 y desarrollo a costo cero hasta la primera carta de intención | Aceptada |
| 012 | Las reglas y los permisos de la sincronización viven en PostgreSQL | En uso, por confirmar |
| 013 | Las horas de motor viajan en la lectura de kilometraje | En uso, por confirmar |
| 014 | Los avisos salen del celular, no de Firebase, mientras no haya nube | En uso, por confirmar |
| 015 | En una edición simultánea gana, por campo, el cambio que se hizo más tarde | En uso, por confirmar |
| 016 | Google confirma quién es la persona, pero no decide su empresa | En uso, por confirmar |
| 017 | El plan individual es una empresa de una sola persona | En uso, por confirmar |
| 018 | La demo es otra versión de la misma app, no un plan | Aceptada |
| 019 | El equipo del vehículo decide sus posiciones | Aceptada |
| 020 | El desgaste se guarda siempre y se comparte solo con permiso | En exploración |
| 021 | La app avisa que hay una versión nueva; Android la instala | Aceptada |
| 022 | Camiones y buses con el mismo modelo | Aceptada |
| 023 | Torques y compatibilidad con fuente, o no se muestran | Aceptada |
| 024 | Cada cuenta se identifica con su NIT o su documento, y el registro nace apagado | En uso, por confirmar |
| 025 | Las traducciones van dentro de la app, con el español como llave | En uso, por confirmar |
| 026 | Borrar una persona la vuelve anónima; borrar una cuenta la elimina completa | En uso, por confirmar |
| 027 | Claude entra como conector del usuario, no como servicio de Tractotag | En uso, por confirmar |
| 028 | El cobro se calcula en la base y el pago lo anota el dueño | Reglas aprobadas; la forma de hacerlo, por confirmar |

## ADR 001 — La app móvil se hace en Flutter

**Contexto.** La app debe correr en Android de gama baja, dibujar un diagrama tocable con muchas posiciones y funcionar sin señal. iOS vendrá después.

**Decisión.** Flutter con Dart, Riverpod para el estado y Drift para SQLite.

**Alternativas descartadas.** React Native con WatermelonDB: igual de válida si el equipo ya domina React y TypeScript. Kotlin nativo: mejor rendimiento, pero obliga a reescribir para iOS.

**Consecuencias.** Un solo código para Android e iOS y un dibujo consistente entre equipos. El equipo debe aprender Dart si no lo conoce. Se revisa tras el prototipo de una semana.

**Cómo quedó (25 de diciembre de 2026).** La app está hecha en Flutter con Riverpod y Drift, y el prototipo dejó de ser una semana de prueba. El proyecto de iPhone existe, pero no se ha probado en uno.

## ADR 002 — La app trabaja primero sobre SQLite local

**Contexto.** En patios y carreteras la señal es mala. Si la app espera al servidor, el técnico deja de registrar.

**Decisión.** Toda pantalla lee y escribe en SQLite. La red solo se usa para sincronizar, en segundo plano.

**Alternativas descartadas.** App en línea con caché: falla justo donde más se necesita.

**Consecuencias.** Más trabajo de sincronización y de migraciones locales. A cambio, registrar nunca depende de la señal.

**Cómo quedó (25 de diciembre de 2026).** Los trabajos, el kilometraje, las novedades, las piezas, las tareas y el catálogo se guardan sin señal. Registrar un vehículo, crear usuarios, pedir reportes y administrar la cuenta sí la necesitan.

## ADR 003 — Sincronización con hechos que solo se agregan

**Contexto.** Varios usuarios registran sin conexión sobre el mismo vehículo. Los conflictos de edición son la fuente más común de errores en apps sin conexión.

**Decisión.** Las intervenciones, novedades y lecturas de km solo se agregan y se anulan, nunca se editan. IDs UUIDv7 generados en el celular. Cola de salida (`outbox`) en la misma transacción local. `/sync/push` idempotente y `/sync/pull` con un cursor `seq` del servidor. Para datos maestros, gana el último cambio por campo.

**Alternativas descartadas.** CRDTs o motores de sincronización de terceros: más complejos o atan el proyecto a un proveedor. Sincronización de la base completa: no escala.

**Consecuencias.** Casi no hay conflictos reales. El historial es auditable. Corregir un error exige un registro nuevo, no una edición.

## ADR 004 — Backend como monolito modular en NestJS

**Estado.** Reemplazada por la ADR 009 el 29 de noviembre de 2026: se mantiene NestJS y el monolito modular, pero sin Prisma ni Redis.

**Contexto.** Equipo de 1 o 2 personas y presupuesto ajustado.

**Decisión.** Un solo servicio en NestJS (TypeScript), con módulos separados por dominio, Prisma como ORM y BullMQ sobre Redis para trabajos en segundo plano.

**Alternativas descartadas.** Microservicios: demasiado costo operativo para esta etapa. Backend como servicio (Firebase, Supabase): rápido al inicio, pero limita las reglas de negocio en la base y la sincronización a la medida.

**Consecuencias.** Un despliegue, una base de código y pruebas sencillas. Si un módulo crece mucho (por ejemplo reportes), se puede separar después.

## ADR 005 — PostgreSQL con Row Level Security por empresa

**Contexto.** Los datos son relacionales (vehículo, posición, pieza, tarea) y hay reglas que no deben romperse, como "una pieza por posición". Varias empresas compartirán la plataforma.

**Decisión.** PostgreSQL 16. Todas las tablas llevan `empresa_id` y políticas de Row Level Security. Las reglas críticas viven en la base: índices únicos parciales, triggers que impiden borrar hechos y que mantienen el kilometraje vigente. El esquema está en `db/schema.sql` y sus pruebas en `db/pruebas*.sql`, que corre `scripts/verificar-db.sh`.

**Alternativas descartadas.** Una base por empresa: aislamiento fuerte, pero costosa de operar. MongoDB o Firestore: sincronización más fácil, pero las reglas quedan solo en el código.

**Consecuencias.** Un error del código no expone datos de otra empresa. La aplicación debe fijar `app.empresa_id` en cada transacción, y nunca conectarse como superusuario.

## ADR 006 — Diagrama 2D desde plantillas JSON

**Contexto.** Cada configuración de ejes tiene posiciones distintas, y se agregarán más (2S2, 3S3, suspensión neumática).

**Decisión.** Cada configuración es un archivo JSON con sus posiciones, códigos y coordenadas (`plantillas/`). Un solo componente dibuja cualquier plantilla. Los códigos siguen la forma `{unidad}{eje}-{lado}-{tipo}[-{sub}]`, por ejemplo `T2-I-LLA-EXT`. Las posiciones hijas, como grapas y bujes de una ballesta, se abren al tocar la posición padre.

**Alternativas descartadas.** Dibujar cada configuración en código o con imágenes: cada nueva exige programar.

**Consecuencias.** Agregar una configuración es agregar un archivo. Los códigos de posición son estables y sirven para reportes y QR.

**Cómo quedó (25 de diciembre de 2026).** Hay ocho plantillas. `3s2.json` tiene 133 posiciones entre tractocamión y remolque, y cada vehículo usa las de su equipo (ADR 019). Una configuración nueva es casi solo un archivo: también hay que nombrarla en la app y permitirla en el conector.

## ADR 007 — Fotos en un bucket privado con URLs firmadas

**Contexto.** Cada intervención puede llevar fotos. Guardarlas en la base la haría pesada y cara.

**Decisión.** Las fotos se comprimen en el celular a menos de 500 KB, se suben directo a un bucket privado con una URL firmada que vence en 10 minutos, y en la base solo queda su ruta.

**Alternativas descartadas.** Subir por la API: duplica el tráfico y carga el servidor.

**Consecuencias.** La subida de fotos va aparte de la sincronización de datos; un registro puede existir antes que su foto (`subida = false`).

**Cómo quedó (25 de diciembre de 2026).** Las direcciones firmadas, los 10 minutos y los 500 KB están en uso, pero no hay bucket: los archivos se guardan en una carpeta del servidor y los recibe la misma API. Al pasar a Cloud Storage cambia `almacen.service.ts`.

## ADR 008 — Servicios gestionados con contenedores

**Estado.** Reemplazada por la ADR 010 el 29 de noviembre de 2026.

**Contexto.** No hay equipo de operaciones.

**Decisión.** API en un contenedor sobre un servicio gestionado, con PostgreSQL y Redis gestionados. Proveedor y región por definir, junto con la revisión legal de la Ley 1581.

**Alternativas descartadas.** Servidores propios o máquinas virtuales administradas a mano.

**Consecuencias.** Costo mensual más alto por unidad, pero casi sin trabajo de operación. Docker permite cambiar de proveedor.

## ADR 009 — NestJS con Kysely, pg-boss y migraciones en SQL con dbmate

**Contexto.** El riesgo técnico más serio es una fuga de datos entre empresas: la API debe fijar `app.empresa_id` dentro de la misma transacción que hace las consultas, y con Prisma y un pool de conexiones eso no estaba probado. Además, Redis era un componente más que operar y pagar.

**Decisión.** Un solo servicio NestJS, como en la ADR 004, con estos cambios:

- Acceso a datos con Kysely sobre node-postgres: SQL tipado y control directo de la transacción.
- Trabajos en segundo plano con pg-boss, que usa la misma base PostgreSQL. Sin Redis ni BullMQ.
- Migraciones en SQL plano con dbmate, en `db/migrations`. La primera migración es `db/schema.sql` v0.1 sin cambios; CI comprueba que ambos den el mismo esquema.
- La API se conecta con un usuario propio (`tt_api`) que solo tiene el rol `tt_app`. Nunca como dueño de las tablas ni como superusuario.

**Alternativas descartadas.** Prisma: el pool y RLS juntos no estaban probados y las consultas con RLS quedarían en SQL crudo de todas formas. TypeORM: el mismo problema y menos tipado. Migraciones generadas por un ORM: el esquema ya está escrito y probado en SQL.

**Consecuencias.** Un componente menos. Las consultas se escriben más cerca del SQL. La prueba de aislamiento con 50 peticiones concurrentes de dos empresas se hace en el día 2 de S0; si falla, se corrige antes de S1.

**Cómo quedó (25 de diciembre de 2026).** Se usan NestJS, `pg`, dbmate y el usuario `tt_api`. Kysely y pg-boss no están instalados (ADR 012); los reportes se generan en una cola en memoria que se pierde si el servidor se reinicia, y el que quede a medias se marca como fallido. La prueba de aislamiento pasa (`api-aislamiento`).

## ADR 010 — Google Cloud, sin Redis, cuando haya un cliente

**Contexto.** La ADR 008 dejó el proveedor sin elegir. La app ya usa Firebase para notificaciones y para distribuir el APK.

**Decisión.** Cuando haya un cliente: API en Cloud Run, PostgreSQL 16 en Cloud SQL y fotos en Cloud Storage, todo en el mismo proyecto que Firebase. La región se decide con un abogado según la Ley 1581 antes de recibir datos reales.

**Alternativas descartadas.** AWS o Azure: igual de válidos, pero separan la cuenta de Firebase. Un servidor virtual administrado a mano: más barato, pero no hay quién lo opere.

**Consecuencias.** Hay que cotizar la nube mínima (se revisa la arquitectura si pasa de 2.000.000 COP al mes). Docker permite cambiar de proveedor si la cotización no cierra.

**Cómo quedó (25 de diciembre de 2026).** No hay nada contratado. La app no usa Firebase: los avisos salen del celular (ADR 014) y el APK de la demo se descarga de GitHub (ADR 018).

## ADR 011 — Semana S0 y desarrollo a costo cero hasta la primera carta de intención

**Contexto.** El 29 de noviembre de 2026 no hay presupuesto ni cliente. Se decidió hacer la semana S0 sin datos reales y no empezar S1 sin 3 cartas de intención.

**Decisión.** Mientras no haya una carta de intención firmada, nada se paga:

- La base de datos y la API corren en el computador del desarrollador con Docker Compose (`docker-compose.yml`, `make db`).
- CI corre en GitHub Actions, que en el plan gratuito incluye 2.000 minutos al mes para repos privados. Los APK de prueba se guardan como artefactos de CI con pocos días de retención, porque el almacenamiento gratuito es de 500 MB.
- No se crea ningún proyecto, base ni bucket en la nube. El ambiente de staging se aplaza hasta la primera carta.
- Solo se usan datos ficticios (`db/semillas/10_flota_ficticia.sql`). No se cargan datos de un taller real hasta tener decidida la región y aprobada la política de datos.
- La prueba en un Android de gama baja del día 5 se hace con un celular propio o prestado, y se anota el modelo.

**Alternativas descartadas.** Crear desde ya la cuenta de Google Cloud con los créditos de prueba: los créditos vencen y el costo real del mes siguiente sigue sin cotizar. Bases gratuitas de terceros: sin la región decidida, no se sabe si se pueden usar para datos reales.

**Consecuencias.** S0 no mide la latencia de la red ni el costo de la nube; esas cifras siguen como supuestos hasta la cotización. Los cortes de red se prueban con el modo avión del celular contra la API local. Cuando llegue la primera carta, se crea el ambiente de staging según la ADR 010.

**Cómo quedó (25 de diciembre de 2026).** Sigue sin haber carta de intención ni nube pagada, y los datos siguen siendo ficticios. El desarrollo sí continuó más allá de S0, a costo cero, sin esperar las 3 cartas. La prueba en un Android de gama baja está pendiente: solo se ha probado en emulador.

## ADR 012 — Las reglas y los permisos de la sincronización viven en PostgreSQL

**Estado.** Propuesta el 20 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla.

**Contexto.** La arquitectura preveía reglas en servicios de NestJS y vencimientos recalculados por pg-boss. Al construir, `sync_push` ya aplicaba cada cambio dentro de la base, y la revisión del 20 de diciembre encontró que ahí faltaban los permisos por rol y el cierre de tareas.

**Decisión.**

- `tt.sync_push` aplica los permisos por rol y la autoría. La API repite los permisos en sus rutas en línea.
- Los efectos de un hecho (cerrar la tarea, programar la siguiente, crear el requinteo, cambiar el estado de la pieza) son triggers que corren en la misma transacción.
- La API usa `pg` con SQL parametrizado. Kysely (ADR 009) se aplaza hasta que haya consultas que justifiquen los tipos generados.
- pg-boss se reserva para lo que sale de la base, como notificaciones y reportes. Todavía no está instalado.

**Alternativas descartadas.** Reglas en TypeScript: habría que recorrer los lotes fuera de la base y cuidar la concurrencia a mano. Recalcular con una cola: deja un momento en que el trabajo está hecho y la tarea sigue pendiente.

**Consecuencias.** Las reglas valen igual para cualquier versión de la app y no hay estados intermedios. A cambio, cambiar una regla exige una migración, y `sync_push` es una función larga que se reemplaza completa cada vez.

## ADR 013 — Las horas de motor viajan en la lectura de kilometraje

**Estado.** Propuesta el 22 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla.

**Contexto.** RF-13 y RN-04 piden que una tarea venza por km, horas o fecha, lo primero que se cumpla. El catálogo ya tenía `intervalo_horas`, pero nadie registraba las horas y una tarea por horas nunca se programaba.

**Decisión.**

- `lecturas_km` lleva un campo opcional `horas`: quien lee el tablero anota los dos números a la vez. Aplica a todo vehículo con motor; al principio, solo a tractocamiones (ADR 022).
- El vehículo guarda las últimas en `horas_actual`. Vacío significa que nunca se han leído, y entonces nada vence por horas.
- La primera lectura de horas programa las tareas por horas de ese vehículo desde ese valor.
- Si las horas o el kilometraje bajan, la lectura completa queda por revisar, como en RN-03.
- Al cerrar una tarea, la siguiente se cuenta desde la última lectura de horas, porque el trabajo registra kilometraje pero no horas.

**Alternativas descartadas.** Una tabla `lecturas_horas`: otra tabla que sincronizar y otra pantalla para un dato que se lee en el mismo tablero. Estimar las horas con el kilometraje: el ralentí es justo lo que el kilometraje no muestra. Pedir las horas en cada trabajo: un campo más para el técnico, en contra de RNF-03.

**Consecuencias.** No cambia `sync_push`, y una app anterior sigue funcionando porque el campo es opcional. Si la última lectura de horas es vieja, la siguiente tarea vence un poco antes de lo debido, nunca después. Si se cambia el horómetro por uno en cero, sus lecturas quedan por revisar; ese caso no está resuelto, igual que con el odómetro.

## ADR 014 — Los avisos salen del celular, no de Firebase, mientras no haya nube

**Estado.** Propuesta el 22 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla.

**Contexto.** RF-15 pide avisar de tareas próximas y vencidas. La arquitectura preveía Firebase, que exige un proyecto en la nube, y la ADR 011 no permite crearlo sin una carta de intención. Además, la app solo sincronizaba mientras estaba abierta.

**Decisión.**

- WorkManager despierta la app cerca de una vez por hora y también cuando vuelve la señal si quedó algo por enviar. Sincroniza y compara las tareas con la última revisión.
- El celular muestra el aviso. Al técnico, lo que tiene asignado; al jefe, los vencimientos de la flota y las novedades. Una vez por cambio.
- Si la app está viva, el trabajo en segundo plano se lo pide a ella: nunca hay dos sincronizaciones a la vez, y un token renovado no invalida al otro.

**Alternativas descartadas.** Firebase desde ya: requiere la nube. Un servicio permanente: gasta batería y Android obliga a mostrar una notificación fija.

**Consecuencias.** Un aviso puede tardar una hora o más, y algunos fabricantes detienen estos trabajos para ahorrar batería: hay que probarlo en los celulares del piloto. Si alguien fuerza el cierre de la app, no hay avisos hasta que la vuelva a abrir. Con Firebase, el mensaje solo tendría que despertar esta misma revisión.

## ADR 015 — En una edición simultánea gana, por campo, el cambio que se hizo más tarde

**Estado.** Propuesta el 22 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla.

**Contexto.** RNF-02 pide que gane el registro más reciente y que el otro quede en el historial. El servidor aplicaba los cambios en orden de llegada: una edición de ayer, enviada hoy al recuperar la señal, pisaba una de esta mañana.

**Decisión.**

- `ediciones_campo` guarda cuándo se hizo el último cambio de cada campo. La llena un trigger, así que también cuentan las ediciones en línea.
- `sync_push` compara `hecho_en` con esa hora, campo por campo. El valor que pierde va a la bitácora como `DESCARTADO`.
- Una hora futura se recorta a la hora de llegada, para que un reloj adelantado no gane para siempre.
- Si un cambio pierde completo, la fila avanza su `seq` igual: así el celular que lo envió recibe el valor vigente.

**Alternativas descartadas.** Comparar la fila entera: dos personas que editan campos distintos se pisarían. Preguntarle al usuario cuál vale: quien sincroniza en carretera no tiene cómo decidirlo.

**Consecuencias.** Se confía en el reloj del celular: uno atrasado puede perder un cambio que sí era el último. Los cambios anteriores a esta migración no tienen hora anotada, y el primero que llegue les gana.

## ADR 016 — Google confirma quién es la persona, pero no decide su empresa

**Estado.** Propuesta el 22 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla y crear el proyecto en Google.

**Contexto.** Se pidió poder entrar con la cuenta de Google, sin costo. En Tractotag cada usuario pertenece a una empresa y su rol decide qué ve.

**Decisión.**

- La app pide a Google un token de identidad y la API comprueba su firma, emisor, destinatario y vencimiento con las llaves públicas de Google. No hay dependencias nuevas en el servidor.
- Entra quien ya tiene usuario con ese correo. A un correo desconocido se le indica pedirlo a su administrador o, si maneja su propio camión, crear una cuenta individual (ADR 017).
- Se aceptan cuentas de Gmail y de Google Workspace. En otros correos Google no garantiza que el dueño siga siendo el mismo.
- La contraseña sigue funcionando. Los conductores entran con teléfono y muchos no tendrán su correo registrado.
- Sin `GOOGLE_CLIENT_ID`, el botón no aparece y la ruta responde 503.

**Alternativas descartadas.** Crear la cuenta al entrar por primera vez: cualquiera con Gmail quedaría en el sistema sin empresa ni rol. Firebase Authentication: agrega otro servicio que guarda datos personales para algo que se resuelve con una firma.

**Consecuencias.** Solo pide correo y perfil básico. Si el mismo correo está en dos empresas, hay que entrar con contraseña. Falta probarlo con una cuenta real en un celular con servicios de Google. Esta decisión no cambia la ADR 011: el ingreso con Google no usa servidores en la nube.

## ADR 017 — El plan individual es una empresa de una sola persona

**Estado.** Propuesta el 22 de diciembre de 2026. Describe cómo quedó construido; falta confirmarla. El precio lo puso el dueño el 24 de diciembre: $ 60.000 al mes.

**Contexto.** Se pidió que quien maneja su propio camión pueda usar Tractotag sin pertenecer a una empresa. Hasta ahora las empresas solo se creaban a mano en la base.

**Decisión.**

- `empresas.plan` vale `empresa` o `individual`. El dueño tiene el rol `jefe_taller`: registra kilometraje, trabajos, novedades, piezas y pide reportes. Además edita su catálogo, que en una empresa es del administrador.
- Un tractocamión activo por cuenta, con hasta 5 remolques activos (límite que puso el dueño el 24 de diciembre). Lo exige un trigger, también para lo que llega por sincronización. Si vende el camión, lo da de baja y registra el nuevo.
- Una sola persona: nadie de la cuenta tiene permiso para crear usuarios.
- Se registra con Google y confirma antes de crear la cuenta. Desde la ADR 024 también puede con contraseña, y siempre con su documento. Empieza con el catálogo inicial.

**Alternativas descartadas.** Un rol nuevo `propietario`: obliga a revisar cada permiso de la base, la API y la app para terminar con casi los mismos del jefe. Registro con teléfono y contraseña: sin administrador ni SMS pagados, quien olvide la clave pierde el acceso, y cualquiera podría registrar un número ajeno.

**Consecuencias.** Hereda el aislamiento entre empresas ya probado. Pasar a plan de empresa es cambiar `plan` y nombrar un administrador; hoy se hace a mano en la base. Cuesta $ 60.000 al mes, con 30 días de prueba; el cobro está hecho y apagado (ADR 028). Desde la ADR 022 el vehículo también puede ser un camión o un bus. En este plan Tractotag trata directamente los datos de la persona, sin una empresa cliente en medio: el abogado debe revisarlo. Google Play exige poder borrar la cuenta desde la app: ya se puede (ADR 026).

## ADR 018 — La demo es otra versión de la misma app, no un plan

**Estado.** Decidida por el dueño del proyecto el 23 de diciembre de 2026.

**Contexto.** Hay que mostrarle la app a clientes sin tener un servidor publicado (ADR 011). La app completa no pasa del ingreso sin él.

**Decisión.**

- `--dart-define=DEMO=true` arma una versión sin servidor: se elige un papel, trae una flota ficticia y guarda todo cifrado en el celular.
- `lib/demo/demo.dart` imita lo que hace la base: cerrar una tarea y programar la siguiente, crear el requinteo y mover el estado de las piezas.
- Se instala con otro nombre e identificador, al lado de la app completa, y dice en pantalla que los datos son ficticios.
- El código está en los dos repositorios. El APK y la página de descarga se publican solo desde el público.
- No es un plan de suscripción. Los planes son `empresas.plan`, dentro de la app completa (ADR 017).
- Lo que hace el servidor se muestra sin fingir que ocurrió: el reporte se arma en pantalla, el cobro es de ejemplo, y crear o borrar una cuenta dice que no cambió nada (CAM-11).

**Alternativas descartadas.** Publicar el servidor para mostrarla: tiene costo y no hay carta de intención. Mantener la demo como una app aparte: cada cambio se haría dos veces.

**Consecuencias.** Si cambia una de las reglas que imita, hay que cambiarla también ahí; `test/demo_test.dart` comprueba las principales. No hay forma de pasar los datos de una demo a una cuenta real.

## ADR 019 — El equipo del vehículo decide sus posiciones

**Estado.** Decidida el 24 de diciembre de 2026.

**Contexto.** La plantilla suponía ballestas en todos los ejes. Muchos tractocamiones llevan bolsas de aire atrás, con amortiguadores hidráulicos que controlan el rebote; el peso lo cargan las bolsas. Los motores a gas llevan bujías y los diésel no.

**Decisión.** Una sola plantilla 3S2. Las posiciones que dependen del equipo llevan `solo` y se crean según `vehiculos.suspension` y `vehiculos.combustible`. El eje direccional conserva ballesta y amortiguador. Las piezas de motor cuelgan de la posición Motor y no se dibujan. La suspensión se pregunta siempre: el modelo solo la sugiere.

**Alternativas descartadas.** Una plantilla por combinación: cuatro archivos casi iguales que mantener. Deducirla del modelo: un mismo modelo se vende con las dos.

**Consecuencias.** Un tracto pasa de 51 a entre 69 y 77 posiciones y tiene más tareas al día, que se muestran plegadas. La demo repite esta regla en `lib/demo/demo.dart`.

## ADR 020 — El desgaste se guarda siempre y se comparte solo con permiso

**Estado.** En exploración. La autorización y el cálculo existen; no se vende nada.

**Decisión.** La duración sale de `instalaciones`, sin copiarla a otra tabla. La empresa autoriza desde la app y puede retirarse. `desgaste_agregado()` solo devuelve promedios de al menos 5 empresas y 30 repuestos, aunque se le pida menos, y deja por fuera los planes individuales. La API no tiene permiso para llamarla.

**Alternativas descartadas.** Copiar los datos sin nombre a una tabla aparte: retirar el permiso obligaría a buscarlos y borrarlos. Activado por defecto: el cliente se enteraría tarde.

**Consecuencias.** Los promedios se calculan al momento. Lo que ya se haya entregado a un comprador no se puede recoger, y la app lo dice.

## ADR 021 — La app avisa que hay una versión nueva; Android la instala

**Estado.** Decidida el 24 de diciembre de 2026.

**Contexto.** Todavía no se distribuye por Google Play, que actualiza sola.

**Decisión.** Cada APK lleva un número de construcción. La app completa pregunta en `GET /v1/version`; la demo lee `version.json` junto a su descarga. Si hay una más nueva, lo avisa y abre la descarga en el navegador. Solo se aceptan direcciones `https`.

**Alternativas descartadas.** Descargar e instalar desde la app: exige el permiso de instalar paquetes, que Google Play restringe.

**Consecuencias.** Android solo instala encima si las dos versiones tienen la misma firma. La demo ya se firma con una llave fija, guardada en los secretos de GitHub y creada con `scripts/crear-llave-demo.sh`. Quien tenga una demo anterior a esa llave debe desinstalarla primero. Falta crear la llave de la app definitiva.

## ADR 022 — Camiones y buses con el mismo modelo

**Estado.** Decidida el 24 de diciembre de 2026.

**Contexto.** Se pidió manejar también camiones pequeños y buses. Todo suponía un tractocamión 3S2.

**Decisión.** `camion` y `bus` son tipos nuevos de `vehiculos`. Cada configuración de ejes es una plantilla y dice para qué tipos sirve. Los frenos, de aire o hidráulicos, y la gasolina se suman al equipo que decide las posiciones. Una tarea del catálogo puede limitarse a unos tipos con `aplica_a`: un camión cambia el aceite antes que un tractocamión y sus ruedas llevan menos torque.

**Alternativas descartadas.** Un catálogo por tipo de vehículo: casi todas las tareas se repetirían. Una app para buses: duplica todo.

**Consecuencias.** El diagrama del bus dibuja el motor atrás; en los que lo llevan adelante cambia el dibujo, no las piezas. No hay vehículos eléctricos ni articulados. Los remolques pueden ser de 2 o 3 ejes; faltan los de 1 y los tractocamiones de 2 (CAM-07). El plan individual permite un vehículo con motor, sea cual sea.

## ADR 023 — Torques y compatibilidad con fuente, o no se muestran

**Estado.** Decidida el 24 de diciembre de 2026.

**Contexto.** Se pidió recomendar torques y repuestos según el modelo. Un torque equivocado puede soltar una rueda o partir un tornillo.

**Decisión.** Cada torque guarda para qué modelo, marca o tipo es, la medida del tornillo y la dirección de donde salió. La app usa el más específico. Si se buscó un modelo y no apareció, queda anotado y la app dice que no hay ficha en vez de dar el de otro. Los muestra en N·m y en lb-pie, avisa si lo escrito se sale y deja guardar, porque el manual del vehículo manda. Un repuesto se marca "Para este vehículo" solo si coinciden el motor y el modelo que dice la fuente.

**Alternativas descartadas.** Usar 450 a 500 lb-pie para todos: es demasiado para una NPR. Bloquear lo que esté fuera del rango: la ficha puede estar equivocada.

**Consecuencias.** Faltan torques importantes, como las grapas de Kenworth. Los catálogos van en la app, así que corregir uno exige publicar una versión.

## ADR 024 — Cada cuenta se identifica con su NIT o su documento, y el registro nace apagado

**Estado.** Que la empresa se identifique con el NIT y la persona con su documento lo decidió el dueño del proyecto el 24 de diciembre de 2026. Lo demás describe cómo quedó construido y falta confirmarlo.

**Contexto.** Hasta ahora las empresas las creaba Tractotag a mano en la base, y el plan individual se creaba solo con Google.

**Decisión.**

- `POST /auth/registro` crea una cuenta de empresa, con NIT, o personal, con cédula, cédula de extranjería o PPT. Con Google también se pide el documento.
- La base no admite dos cuentas con el mismo NIT o documento, ni un plan personal con NIT o uno de empresa con documento.
- Del NIT se comprueba el dígito de verificación con el cálculo de la DIAN. Se guardan sin puntos.
- Si el documento ya tiene cuenta, la respuesta no lo dice: con la cédula de otro se sabría si esa persona usa Tractotag.
- El registro con contraseña solo funciona con `REGISTRO_ABIERTO=1`, y la app lo ofrece solo si el servidor lo tiene encendido.

**Alternativas descartadas.** Entrar con el NIT o la cédula en lugar del correo: son datos públicos y no prueban quién es la persona; eso lo hace la contraseña o Google. Consultar un registro externo: agrega un servicio de otros al ingreso.

**Consecuencias.** El NIT y el documento dicen de quién es la cuenta, pero no se comprueba que quien los escribe sea esa persona o represente a la empresa. Tampoco se comprueba el correo, y en una cuenta personal con contraseña nadie puede dar una nueva si se olvida. Antes de abrirlo al público hay que enviar un correo de confirmación, permitir recuperar la contraseña, decidir cómo se reclama un NIT ocupado y cerrar los puntos de `revision-legal.md`. El documento es un dato personal más que proteger y suprimir.

## ADR 025 — Las traducciones van dentro de la app, con el español como llave

**Estado.** Los cinco idiomas los pidió el dueño del proyecto el 24 de diciembre de 2026. La forma de hacerlo la propuso Claude, está en el código y falta que el dueño la confirme.

**Contexto.** RF-41 pide la app en español, inglés, portugués, alemán y francés. Tiene unos 900 textos, y una parte se arma fuera de las pantallas: vencimientos, avisos en segundo plano y nombres del catálogo.

**Decisión.**

- `tr('texto en español', [valores])` busca la traducción en una lista que viene dentro de la app. Si no está, muestra el español.
- La base, la sincronización y la API siguen en español. Los nombres que trae Tractotag se traducen al mostrarlos.
- El idioma se guarda en el celular, no en la cuenta: el trabajo en segundo plano lo necesita sin señal.

**Alternativas descartadas.** Los archivos ARB de Flutter: piden un nombre para cada texto y el contexto de una pantalla, que los avisos y las reglas no tienen. Traducir en el servidor: no funciona sin señal. Un servicio de traducción automática: cuesta, necesita señal y nadie revisaría las indicaciones de seguridad.

**Consecuencias.** Cambiar un texto en español obliga a cambiar su llave en las cuatro listas; una prueba avisa si se olvida. Un texto igual con dos sentidos distintos necesita redactarse diferente. El servidor todavía responde en español.

## ADR 026 — Borrar una persona la vuelve anónima; borrar una cuenta la elimina completa

**Estado.** El borrado lo pidió el dueño del proyecto el 24 de diciembre de 2026. Cómo hacerlo lo propuso Claude, está en el código, y falta que el dueño lo confirme y un abogado lo revise.

**Contexto.** Google Play y Apple exigen poder borrar la cuenta. Pero los registros no se borran (RN-09), y el historial de un vehículo es de la empresa, no de quien hizo el trabajo.

**Decisión.**

- A una persona de una empresa se le quitan nombre, contacto y contraseña, también de la bitácora. La fila queda para que sus trabajos sigan teniendo autor.
- Un plan personal, o una empresa cuyo único administrador se va, se elimina con todas sus filas y sus archivos.
- Lo hace una función de la base que corre como dueña de las tablas. La API sigue sin permiso de `DELETE` sobre los registros.
- Es inmediato, con la contraseña o Google.

**Alternativas descartadas.** Borrar también los trabajos de la persona: deja huecos en el mantenimiento de una empresa que no lo pidió. Impedir que el único administrador se vaya: las tiendas no lo aceptan. Esperar unos días antes de borrar: protege de un arrepentimiento, pero necesita un proceso que corra solo y conserva los datos de quien ya pidió borrarlos.

**Consecuencias.** No se puede deshacer sin una copia de seguridad, y al restaurar una copia hay que repetir los borrados posteriores. Quien tenga la contraseña del único administrador puede borrar la empresa. Una tabla nueva con `empresa_id` debe agregarse a la función; una prueba falla si se olvida.

**Ampliada el 28 de diciembre de 2026 (CAM-18).** El administrador también puede quitar los datos de otra persona de su empresa, para quien ya no puede entrar. Usa la misma función y no sirve para la cuenta propia.

## ADR 027 — Claude entra como conector del usuario, no como servicio de Tractotag

**Estado.** El conector lo pidió el dueño del proyecto el 25 de diciembre de 2026. Cómo hacerlo lo propuso Claude, está en el código y falta que el dueño lo confirme y probarlo con un Claude real.

**Contexto.** Registrar una flota a mano es lento y las empresas ya la tienen en Excel. Muchos dueños ya usan Claude.

**Decisión.** Tractotag ofrece un servidor MCP en la misma API, con su propio permiso (OAuth 2.1 con PKCE). El usuario conecta su Claude y este usa el registro de vehículos de siempre. El registro de clientes no se guarda: el identificador va firmado y solo admite volver a `claude.ai` o al propio computador.

**Alternativas descartadas.** Leer el Excel en el servidor con una llave de Claude: Tractotag paga cada lectura, guarda un secreto y envía los datos a un tercero en nombre del cliente. Pedirle al usuario una clave de API para pegarla en Claude: queda escrita en la conversación. Un servicio de identidad externo: otro proveedor y otro costo para tres herramientas.

**Consecuencias.** Hace falta el servidor en internet con `https`. Quien tenga el Claude conectado de otra persona puede registrar vehículos en su nombre, y cada vehículo activo se cobra. Conectar un programa distinto de Claude exige agregar su dirección de regreso.

## ADR 028 — El cobro se calcula en la base y el pago lo anota el dueño

**Estado.** Los precios y las reglas los aprobó el dueño del proyecto el 24 y el 25 de diciembre de 2026 (CAM-03). Cómo hacerlo lo propuso Claude, está en el código y falta que el dueño lo confirme.

**Contexto.** Se cobra por vehículo activo, también los que entran a mitad de mes, y un celular puede enviar registros días después. No hay empresa constituida ni pasarela de pagos.

**Decisión.**

- La base guarda cuándo estuvo activo cada vehículo, calcula el cobro del día 1 y lo deja fijo. La aplicación solo puede leerlo.
- El dueño confirma cada pago con `make pago`. No se guarda ningún dato bancario.
- Una cuenta atrasada recibe 402 al registrar. Puede ver, descargar y borrar su cuenta, y lo guardado sin señal espera en el celular.
- Todo está apagado hasta poner `COBROS=1`.

**Alternativas descartadas.** Calcularlo en la API: un error o un acceso indebido podría cambiar lo cobrado. Cobrar al agregar cada vehículo: muchos pagos pequeños. Bloquear la cuenta completa: deja a la empresa sin su historial de mantenimiento.

**Consecuencias.** Anotar pagos a mano sirve para pocos clientes. El siguiente paso es una pasarela con PSE, que tampoco dejaría datos bancarios en Tractotag. Faltan la facturación y confirmar el IVA con el contador.

## ADR 029 — El correo sale por SMTP y se confirma con un código

**Estado.** El dueño del proyecto pidió elegir la mejor opción el 27 de diciembre de 2026. La propuso Claude y falta que el dueño la confirme al abrir la cuenta.

**Contexto.** El registro no se puede abrir sin comprobar el correo, y quien tiene una cuenta personal no puede recuperar su contraseña.

**Decisión.**

- Resend como servicio, conectado por SMTP con `nodemailer`. El código no sabe qué servicio hay detrás.
- Códigos de 6 números, de 15 minutos y 5 intentos, con límites por correo guardados en la base.
- La base guarda huellas (HMAC con una clave del servidor), no correos ni códigos.
- La cuenta se crea después de comprobar el correo, no antes.

**Alternativas descartadas.** La API propia de Resend: ahorra una librería, pero amarra al proveedor. Enlaces en vez de códigos: necesitan una página web y fallan si el correo se abre en otro aparato. Crear la cuenta y confirmarla después: deja cuentas a nombre de correos ajenos. Enviar desde un servidor propio: los mensajes suelen terminar en correo no deseado.

**Consecuencias.** Hacen falta un dominio y una cuenta. Quien controle el correo de una persona puede entrar a su cuenta, como en cualquier servicio. Alguien puede gastar los 10 códigos diarios de otra persona, y esta tendría que esperar o pedir la contraseña a su administrador. Si el servicio de correo se cae, no se pueden crear cuentas con contraseña ni recuperarla, pero quien ya entró sigue trabajando.
