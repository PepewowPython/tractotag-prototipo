# Tractotag — Matriz de requerimientos

28 de noviembre de 2026. Última revisión: 30 de diciembre de 2026 (se agregaron RF-26 a RF-51, RF-55 a RF-64, RN-10 a RN-16 y RN-20 a RN-25; los números de en medio no se usan).

Esta matriz traduce la propuesta de la app móvil Tractotag en requerimientos verificables, con prioridad y fase de entrega.

## Requerimientos funcionales

Son 61 requerimientos en 14 módulos. Los primeros 25 vienen de la propuesta y 18 de ellos entraron en el MVP; RF-26 a RF-30, RF-37 a RF-51 y RF-55 a RF-64 los pidió el dueño del proyecto entre el 24 y el 30 de diciembre, y RF-31 a RF-36 ya estaban construidos sin aparecer aquí. La prioridad sigue el método MoSCoW: **Debe** (sin esto no hay MVP), **Debería** (importante, pero se puede aplazar) y **Podría** (deseable).

| ID | Módulo | Requerimiento | Prioridad | Fase | Criterio de aceptación |
| --- | --- | --- | --- | --- | --- |
| RF-01 | Flota | Registrar vehículos con placa, marca, modelo, año, configuración de ejes y kilometraje | Debe | MVP | El vehículo aparece en la lista con el diagrama de su configuración |
| RF-02 | Flota | Asociar y desasociar un tráiler a un tractocamión | Debería | MVP | El diagrama muestra el tráiler enganchado; el historial guarda la fecha del cambio |
| RF-03 | Flota | Actualizar el kilometraje de forma manual, con el total del tablero o solo lo recorrido; quien maneja, desde la pantalla principal | Debe | MVP | No acepta un valor menor al anterior; las alertas se recalculan al guardar |
| RF-04 | Diagrama 2D | Mostrar el diagrama 2D de la configuración 3S2 con cada posición tocable | Debe | MVP | Al tocar una posición se abre la pieza instalada y su historial |
| RF-05 | Diagrama 2D | Colorear cada posición según su estado: verde, amarillo o rojo | Debe | MVP | Una tarea vencida pone la posición en rojo; una próxima, en amarillo |
| RF-06 | Diagrama 2D | Agregar plantillas para otras configuraciones (2S2, 3S3) | Podría | Crecimiento | Un remolque de 3 ejes muestra sus tres ejes y sus 12 llantas |
| RF-07 | Catálogo | Administrar tipos de pieza y tareas con su intervalo por km, horas o días | Debe | MVP | Un cambio de intervalo se aplica a las próximas alertas de toda la flota |
| RF-08 | Catálogo | Registrar cada pieza física con código, marca, proveedor, lote, costo y fecha de compra | Debe | MVP | La pieza se puede buscar por código y se ve su ficha |
| RF-09 | Catálogo | Mover una pieza a otra posición o vehículo conservando su historial | Debería | MVP | El historial de la pieza muestra todas sus posiciones anteriores |
| RF-10 | Intervenciones | Registrar un cambio de pieza: pieza que sale, pieza que entra, motivo y kilometraje | Debe | MVP | La pieza saliente queda retirada y la entrante, instalada en esa posición |
| RF-11 | Intervenciones | Registrar una tarea ejecutada con sus datos (torque en requinteos, referencia y cantidad en cambios de aceite) | Debe | MVP | La tarea queda cerrada y su próxima ejecución se programa sola |
| RF-12 | Intervenciones | Adjuntar fotos a cada registro | Debe | MVP | Si el resultado es "rechazado", no se puede guardar sin al menos una foto |
| RF-13 | Alertas | Calcular la próxima ejecución por km, horas o fecha, la que se cumpla primero | Debe | MVP | Con km y fecha definidos, la alerta salta con el primero que se cumpla |
| RF-14 | Alertas | Crear tareas derivadas, como el requinteo después de cambiar una llanta o una ballesta | Debería | MVP | Al registrar el cambio aparece la tarea de requinteo con su kilometraje límite |
| RF-15 | Alertas | Enviar notificaciones push de tareas próximas y vencidas | Debe | MVP | El responsable recibe el aviso al entrar en el umbral configurado |
| RF-16 | Órdenes | El jefe asigna tareas a un técnico y el técnico ve su lista del día | Debe | MVP | Una tarea asignada aparece en la app del técnico al sincronizar |
| RF-17 | Checklist | Checklist preoperacional diario configurable para el conductor | Debería | Crecimiento | El conductor completa el checklist en menos de 3 minutos |
| RF-18 | Checklist | Un hallazgo del checklist genera una novedad para el jefe de taller | Debería | Crecimiento | La novedad llega con foto, vehículo y posición |
| RF-19 | Panel | Panel con vehículos con tareas vencidas y piezas en riesgo | Debería | MVP | El panel se puede filtrar por vehículo, sistema y estado |
| RF-20 | Panel | Costo de mantenimiento por km y duración de piezas por marca y proveedor | Podría | Crecimiento | Muestra la duración promedio en km por marca para un tipo de pieza |
| RF-21 | Reportes | Exportar el historial de un vehículo a PDF y Excel | Debería | Crecimiento | El archivo incluye fechas, responsables, kilometraje y fotos |
| RF-22 | Usuarios | Inicio de sesión y roles: conductor, técnico, jefe de taller y administrador | Debe | MVP | Cada rol ve solo las acciones de la sección Roles y permisos |
| RF-23 | Usuarios | Varias empresas en la misma plataforma, cada una con su flota | Debe | MVP | Un usuario no puede ver datos de otra empresa |
| RF-24 | Integraciones | Identificar piezas o posiciones con etiquetas QR | Podría | Crecimiento | Al escanear el QR se abre la ficha de la pieza |
| RF-25 | Integraciones | Actualizar el kilometraje desde GPS o telemetría | Podría | Crecimiento | El kilometraje se actualiza al menos una vez al día sin intervención |
| RF-26 | Órdenes | Crear, consultar, reprogramar, asignar y cancelar tareas desde el camión y desde la lista | Debe | MVP | Las cinco acciones están en los dos lugares; una tarea cancelada guarda el motivo y no se borra |
| RF-27 | Flota | Registrar la suspensión trasera (ballesta o bolsas de aire con amortiguadores) y el combustible (diésel o gas), y revisar las piezas de motor y transmisión que dependen de ellos | Debe | MVP | Un tracto con aire no muestra ballestas atrás; uno a gas muestra bujías y no inyectores; embrague, turbo, filtros, correa, bomba, radiador, alternador, arranque, soportes y cardán tienen posición propia |
| RF-28 | Catálogo | Lista predeterminada de modelos de vehículo y de repuestos, con la opción de escribir otro y de registrar el que ya estaba instalado | Debe | MVP | Al registrar un repuesto se elige de la lista o se escribe; uno que ya estaba puesto no programa requinteo |
| RF-29 | Datos | Guardar el desgaste de los repuestos retirados y permitir que la empresa autorice o no su uso en promedios que se puedan vender | Podría | Exploración | Sin autorización no sale nada; con ella, solo promedios de al menos 5 empresas y 30 repuestos |
| RF-30 | Plataforma | Avisar en la app que hay una versión nueva y llevar a la descarga | Debe | MVP | Con una versión publicada más reciente, la app lo avisa y abre la descarga; sin señal no estorba |
| RF-31 | Novedades | Reportar una novedad con foto y marcarla atendida (historia HU-18) | Debe | MVP | El conductor la reporta sin señal; el técnico o el jefe la cierra y queda en el reporte |
| RF-32 | Intervenciones | Inspeccionar cualquier posición y dejarla aprobada, con observación o rechazada | Debe | MVP | Una inspección rechazada pone la posición en rojo hasta que otra la apruebe |
| RF-33 | Costos | Ver los repuestos con su precio: por lugar, por vehículo, los que no tienen precio y cuánto dura cada marca | Debe | MVP | El administrador y el jefe ven el total y el precio de cada repuesto sin abrir su ficha |
| RF-34 | Usuarios | Plan individual para quien maneja su propio camión, con ingreso por Google | Podría | Crecimiento | Una cuenta tiene un solo vehículo con motor activo, hasta 5 remolques activos y una sola persona |
| RF-35 | Flota | Registrar horas de motor junto con el kilometraje | Debería | MVP | Una tarea por horas vence con la lectura; las horas son opcionales |
| RF-36 | Plataforma | Versión de demostración sin servidor, con datos ficticios | Debería | MVP | Se instala al lado de la app, funciona sin señal y avisa que los datos son ficticios |
| RF-37 | Flota | Gestionar camiones y buses además de tractocamiones: sus ejes, frenos, piezas y tareas propias | Debe | MVP | Un camión de 2 ejes con frenos hidráulicos y un bus de 3 ejes muestran su diagrama, sin quinta rueda ni remolque, y reciben solo las tareas de su tipo |
| RF-38 | Catálogo | Ficha técnica por vehículo: torque de requinteo, intervalos del motor, repuestos compatibles y duración esperada, con su fuente | Debe | MVP | Al requintar se ve el torque del modelo en N·m y lb-pie y se avisa si lo escrito se sale; donde no hay ficha, la app lo dice |
| RF-39 | Novedades | Reportar las luces encendidas del tablero y el código de falla del motor (SPN y FMI), con lo que hay que hacer | Debe | MVP | Al elegir una luz la app dice si puede seguir; el código muestra su significado o avisa que no está en la lista, y los dos quedan en la novedad |
| RF-40 | Usuarios | Registro desde la app: la empresa con su NIT y la persona con su documento | Debería | Crecimiento | Cada NIT o documento tiene una sola cuenta; el NIT exige un dígito de verificación correcto; quien registra la empresa queda de administrador y agrega a su equipo |
| RF-41 | Usuarios | Usar la app en español, inglés, portugués, alemán o francés | Debería | Crecimiento | Al cambiar el idioma en el perfil cambian de inmediato las pantallas, los avisos y los nombres que trae Tractotag, también sin señal |
| RF-42 | Usuarios | Borrar la cuenta propia desde la app y desde una página web | Debe | Crecimiento | Con su contraseña, la persona borra sus datos y ya no puede entrar; el historial de la empresa sigue. Un plan personal o el único administrador borran la cuenta completa |
| RF-43 | Usuarios | Guardar cuántos vehículos activos tiene cada cuenta cada día, para saber qué cobrar | Debe | Crecimiento | Un vehículo agregado el día 10 cuenta desde el 10; uno dado de baja deja de contar ese día; la aplicación no puede cambiar el registro |
| RF-44 | Usuarios | Prueba gratis de 30 días, pago mensual o anual, y límite a la cuenta que no paga | Debe | Crecimiento | Desde el día 11 con un pago pendiente se puede ver y descargar todo, pero no registrar; lo guardado en un celular se envía al pagar. La app no pide datos bancarios |
| RF-45 | Flota | Conectar Tractotag con el Claude del usuario para registrar la flota desde un Excel | Podría | Crecimiento | El usuario da permiso en una página de Tractotag, sin darle su contraseña a Claude; los vehículos quedan registrados con las mismas reglas de la app y una placa no se repite |
| RF-46 | Usuarios | Recuperar la contraseña con un código que llega al correo | Debe | Crecimiento | Con el código, la persona pone una nueva y se cierran sus demás sesiones; vence a los 15 minutos y se bloquea a los 5 fallos; la respuesta no dice si el correo tiene cuenta |
| RF-47 | Usuarios | Comprobar el correo antes de crear una cuenta con contraseña | Debe | Crecimiento | Sin el código correcto no se crea la cuenta |
| RF-48 | Usuarios | Elegir el tema (claro, oscuro o el del celular) y el tamaño de la letra | Debería | Crecimiento | El cambio se ve de inmediato y sigue al reabrir la app; el contraste es AA en los dos temas y ningún texto se corta con la letra más grande |
| RF-49 | Usuarios | Usar la app en millas | Debería | Crecimiento | Todo lo que se ve y se escribe en la app va en millas; la base guarda kilómetros y dos personas con unidades distintas ven el mismo dato |
| RF-50 | Costos | Lista de precios por referencia y proveedor, que aparece al escribir la referencia en un cambio de pieza | Debería | Crecimiento | El técnico escribe la referencia, con o sin guiones, y ve primero los que coinciden y, entre ellos, del más barato al más caro; al tocar uno se llenan los datos. Funciona sin señal. El conductor no recibe precios |
| RF-51 | Costos | Informe de gasto en repuestos por período, y por vehículo, clase, marca o proveedor, en pantalla y en PDF o Excel | Debería | Crecimiento | Cada pieza cuenta una vez, en la fecha en que se instaló; dice cuántas no tienen precio y cuánto costó cada 1.000 km por vehículo |
| RF-55 | Administración | Papeles que vencen: SOAT, técnico-mecánica, pólizas, tarjeta de operación y licencias | Debe | Crecimiento | La app avisa 30 días antes y al vencer; el conductor ve los de su vehículo y los suyos |
| RF-56 | Administración | Resumen de la flota: gasto del mes, vehículos parados y lo que hay por revisar | Debería | Crecimiento | El administrador ve en una pantalla el gasto del mes y del anterior, y abre cada pendiente desde ahí |
| RF-57 | Administración | Pedir compras y aprobarlas | Debería | Crecimiento | El técnico pide; solo el administrador aprueba o rechaza con un motivo; las de menos de un valor se aprueban solas |
| RF-58 | Administración | Existencias en bodega con un mínimo por clase | Debería | Crecimiento | Cuando hay menos del mínimo aparece en el resumen; se registran varios repuestos iguales de una vez |
| RF-59 | Administración | Gastos que no son repuestos: mano de obra, talleres, grúas y trámites | Debería | Crecimiento | Cada gasto suma en su mes y su vehículo; no se borra, se anula con motivo |
| RF-60 | Administración | Ver quién cambió qué | Podría | Crecimiento | El administrador ve quién, cuándo, qué campo, qué decía antes y qué dice ahora; el jefe de taller ve lo mismo, solo de los técnicos de su grupo |
| RF-61 | Usuarios | Asignar un grupo de técnicos a cada jefe de taller | Debería | Crecimiento | El administrador elige los técnicos de cada jefe; un técnico tiene un solo jefe y al pasarlo de grupo cambia quién ve lo que hace |
| RF-62 | Costos | Guardar la factura de cada repuesto y el NIT del proveedor, y descargar la lista de compras para el contador | Debería | Crecimiento | El PDF y el Excel traen fecha, factura, proveedor, NIT y valor de lo comprado en el período, y dicen cuántos quedaron incompletos |
| RF-63 | Repuestos | Hacer el inventario de la bodega desde la app | Debería | Crecimiento | Se cuenta sin señal y por partes; cada faltante lleva su motivo y sale de bodega; queda un registro que no se edita y se descarga en PDF o Excel |
| RF-64 | Usuarios | El superusuario decide si los administradores pueden agregar vehículos | Debería | Crecimiento | Con el permiso apagado, ningún administrador distinto del superusuario registra ni reactiva un vehículo por ningún camino |

Nota: el backlog ajustó el alcance: el reporte PDF para auditoría PESV (RF-21) entró al MVP, el reporte de novedad del conductor también, y la multiempresa visible (RF-23) pasó a Crecimiento (la base de datos ya es multiempresa).

## Requerimientos no funcionales

| ID | Categoría | Requerimiento | Criterio de aceptación |
| --- | --- | --- | --- |
| RNF-01 | Sin conexión | Toda consulta y registro funciona sin señal y se sincroniza al recuperarla | Un registro hecho en modo avión aparece en el servidor al reconectar, sin duplicados |
| RNF-02 | Sincronización | Resolver conflictos cuando dos usuarios editan el mismo dato sin conexión | Gana el registro más reciente y el otro queda en el historial |
| RNF-03 | Usabilidad | Registrar una intervención en menos de 2 minutos | En pruebas con técnicos, el 90% lo logra en ese tiempo |
| RNF-04 | Usabilidad | Pantallas legibles al sol y usables con guantes | Botones de al menos 48 px y contraste AA |
| RNF-05 | Plataforma | Funcionar en Android 9 o superior; iOS en una fase posterior | Pruebas aprobadas en 3 equipos Android de gama baja y media |
| RNF-06 | Rendimiento | El diagrama 2D carga en menos de 2 segundos | Medido en un equipo de gama baja con 200 registros en el vehículo |
| RNF-07 | Almacenamiento | Fotos comprimidas antes de subir | Cada foto pesa menos de 500 KB sin perder lo que se necesita ver |
| RNF-08 | Seguridad | Comunicación cifrada y contraseñas protegidas | Todo el tráfico va por HTTPS; las contraseñas se guardan con hash |
| RNF-09 | Trazabilidad | Ningún registro se borra; las correcciones quedan en una bitácora | Cada cambio guarda usuario, fecha y valor anterior |
| RNF-10 | Disponibilidad | El servidor está disponible la mayor parte del tiempo | Disponibilidad mensual de al menos 99,5% |
| RNF-11 | Escalabilidad | Soportar flotas medianas sin perder rendimiento | Pruebas con 500 vehículos y 50 usuarios simultáneos |
| RNF-12 | Datos personales | Cumplir la ley colombiana de protección de datos (Ley 1581 de 2012) | Cada usuario acepta la política antes de entrar, y otra vez si cambia; quien crea la cuenta acepta los términos; el administrador descarga los datos y suprime los de una persona |

Las cifras de esta tabla son metas iniciales para discutir con el equipo, no compromisos cerrados.

## Roles y permisos

✓ = puede hacerlo; — = no puede.

| Acción | Conductor | Técnico | Jefe de taller | Administrador |
| --- | --- | --- | --- | --- |
| Ver el diagrama y el historial de su vehículo | ✓ | ✓ | ✓ | ✓ |
| Ver toda la flota | — | ✓ | ✓ | ✓ |
| Hacer el checklist preoperacional | ✓ | — | — | — |
| Reportar una novedad con foto | ✓ | ✓ | ✓ | — |
| Actualizar el kilometraje | ✓ | ✓ | ✓ | ✓ |
| Registrar cambios de pieza y tareas | — | ✓ | ✓ | — |
| Asignar tareas a técnicos | — | — | ✓ | — |
| Crear, reprogramar y cancelar tareas | — | — | ✓ | ✓ |
| Inspeccionar una posición | — | ✓ | ✓ | — |
| Marcar atendida una novedad | — | ✓ | ✓ | — |
| Ver los precios de la referencia que se instala | — | ✓ | ✓ | ✓ |
| Cambiar la lista de precios | — | — | ✓ | ✓ |
| Ver los totales y los informes de costo | — | — | ✓ | ✓ |
| Ver los papeles del vehículo | ✓ | ✓ | ✓ | ✓ |
| Agregar y renovar papeles, sacar un vehículo de servicio | — | — | ✓ | ✓ |
| Pedir una compra | — | ✓ | ✓ | ✓ |
| Aprobar o rechazar compras | — | — | — | ✓ |
| Anotar gastos y ver el resumen | — | — | ✓ | ✓ |
| Poner el mínimo en bodega | — | — | — | ✓ |
| Ver quién cambió qué | — | — | Solo de su grupo | ✓ |
| Autorizar que se compartan los datos de desgaste | — | — | — | ✓ |
| Ver el panel y exportar reportes | — | — | ✓ | ✓ |
| Registrar vehículos | — | — | ✓ | ✓, si el superusuario lo permite |
| Registrar piezas | — | Solo la pieza que instala | ✓ | ✓ |
| Hacer el inventario | — | — | ✓ | ✓ |
| Decidir si los administradores agregan vehículos | — | — | — | Solo el superusuario |
| Configurar catálogo e intervalos | — | — | — | ✓ |
| Crear usuarios y asignar roles | — | — | — | ✓ |

## Reglas de negocio

| ID | Regla |
| --- | --- |
| RN-01 | Una posición tiene como máximo una pieza instalada a la vez |
| RN-02 | Una pieza pertenece a una sola posición o está en bodega o retirada |
| RN-03 | El kilometraje de un vehículo nunca disminuye |
| RN-04 | Si una tarea tiene varios intervalos (km, horas, días), vence con el primero que se cumpla |
| RN-05 | Toda tarea cerrada programa su siguiente ejecución desde el kilometraje y la fecha reales del cierre |
| RN-06 | El estado de una posición es rojo si tiene una tarea vencida o una inspección rechazada; amarillo si una tarea está dentro del umbral de aviso; verde en los demás casos |
| RN-07 | Un cambio de llanta o de ballesta crea automáticamente la tarea de requinteo |
| RN-08 | Un resultado "rechazado" exige al menos una foto y una observación |
| RN-09 | Los registros no se borran: se anulan con motivo y quedan en la bitácora |
| RN-10 | Cancelar una tarea exige un motivo y no programa la siguiente; tampoco vuelve sola al cambiar el catálogo o el equipo del vehículo. Una tarea cerrada o cancelada no se modifica |
| RN-11 | Los ejes, la suspensión, los frenos y el combustible deciden qué posiciones tiene el vehículo. Al cambiarlos, las que sobran se ocultan, sus tareas se cancelan y sus repuestos quedan retirados; el historial se conserva |
| RN-12 | Un repuesto que ya estaba instalado se registra sin trabajo: no crea requinteo |
| RN-13 | Los datos de desgaste solo se comparten con autorización de la empresa, en promedios de al menos 5 empresas y 30 repuestos, y nunca de un plan individual |
| RN-14 | Solo un tractocamión lleva remolque, y cada configuración de ejes es para su tipo de vehículo |
| RN-15 | Un torque o una compatibilidad sin fuente no se muestra |
| RN-16 | Al borrar la cuenta de una persona se quitan sus datos y se conservan sus trabajos. Una empresa nunca queda sin administrador: si el único borra su cuenta, se borra la empresa completa |
| RN-20 | El gasto de un mes suma los repuestos que se instalaron por primera vez en él, a su precio, y los gastos sin anular. Un repuesto no se anota también como gasto |
| RN-21 | Solo el administrador aprueba o rechaza una compra, rechazar exige un motivo y lo respondido no se cambia. Una compra sin valor siempre espera |
| RN-22 | De la licencia de una persona solo se guarda cuándo vence, y se retira al borrar sus datos |
| RN-23 | En la bitácora, el jefe de taller ve solo lo que cambian los técnicos de su grupo y los que no tienen grupo: no lo del administrador, los conductores ni otros jefes, ni los datos de los usuarios. Si el jefe se desactiva o cambia de rol, sus técnicos quedan sin grupo |
| RN-24 | Un inventario terminado no se edita: se anula con un motivo. Cada faltante tiene motivo y sale de bodega; al anular, vuelve |
| RN-25 | Cada empresa tiene un superusuario, que es un administrador activo. Solo él decide si los demás administradores agregan vehículos, y ningún otro usuario cambia su cuenta |

## Datos principales

| Entidad | Qué guarda | Se relaciona con |
| --- | --- | --- |
| Empresa | Nombre, NIT, configuración | Usuarios, vehículos, catálogo |
| Usuario | Nombre, rol, contacto | Empresa, intervenciones |
| Vehículo | Placa, tipo (tractocamión, camión, bus o tráiler), configuración de ejes, suspensión, frenos, combustible, motor, kilometraje y horas | Posiciones, tráiler asociado |
| Posición | Sistema, eje, lado, ubicación en el diagrama | Vehículo, pieza instalada, tareas |
| Tipo de pieza | Nombre, sistema, intervalos de revisión y cambio | Piezas, plantillas de tarea |
| Pieza | Código, marca, proveedor, lote, costo, estado | Tipo de pieza, posición actual, historial |
| Plantilla de tarea | Nombre, intervalos, datos a registrar (torque, litros) | Tipo de pieza o sistema |
| Tarea programada | Vencimiento en km, fecha y horas, responsable, estado, motivo si se canceló | Vehículo, posición, plantilla |
| Intervención | Tipo, fecha, kilometraje, mediciones, resultado, fotos | Tarea, pieza, usuario |
| Novedad | Qué pasa, quién la reportó, fotos, estado | Vehículo, posición |
| Desgaste | Kilómetros y días que duró cada repuesto retirado, y lo que le quedaba | Pieza, vehículo |
| Checklist | Fecha, conductor, respuestas, hallazgos | Vehículo, novedades |
