# Tractotag — Matriz de requerimientos

28 de noviembre de 2026

Esta matriz traduce la propuesta de la app móvil Tractotag en requerimientos verificables, con prioridad y fase de entrega.

## Requerimientos funcionales

Son 25 requerimientos en 9 módulos; 18 entran en el MVP. La prioridad sigue el método MoSCoW: **Debe** (sin esto no hay MVP), **Debería** (importante, pero se puede aplazar) y **Podría** (deseable).

| ID | Módulo | Requerimiento | Prioridad | Fase | Criterio de aceptación |
| --- | --- | --- | --- | --- | --- |
| RF-01 | Flota | Registrar vehículos con placa, marca, modelo, año, configuración de ejes y kilometraje | Debe | MVP | El vehículo aparece en la lista con el diagrama de su configuración |
| RF-02 | Flota | Asociar y desasociar un tráiler a un tractocamión | Debería | MVP | El diagrama muestra el tráiler enganchado; el historial guarda la fecha del cambio |
| RF-03 | Flota | Actualizar el kilometraje de forma manual | Debe | MVP | No acepta un valor menor al anterior; las alertas se recalculan al guardar |
| RF-04 | Diagrama 2D | Mostrar el diagrama 2D de la configuración 3S2 con cada posición tocable | Debe | MVP | Al tocar una posición se abre la pieza instalada y su historial |
| RF-05 | Diagrama 2D | Colorear cada posición según su estado: verde, amarillo o rojo | Debe | MVP | Una tarea vencida pone la posición en rojo; una próxima, en amarillo |
| RF-06 | Diagrama 2D | Agregar plantillas para otras configuraciones (2S2, 3S3) | Podría | Crecimiento | Un vehículo 3S3 muestra su diagrama correcto |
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

Nota: después de la primera sesión del consejo, el backlog (`planeacion/`) ajustó el alcance: el reporte PDF para auditoría PESV (RF-21) entró al MVP, el reporte de novedad del conductor también, y la multiempresa visible (RF-23) pasó a Crecimiento (la base de datos ya es multiempresa).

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
| RNF-12 | Datos personales | Cumplir la ley colombiana de protección de datos (Ley 1581 de 2012) | Política de tratamiento aceptada por cada usuario al registrarse |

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
| Ver el panel y exportar reportes | — | — | ✓ | ✓ |
| Registrar vehículos y piezas | — | Solo la pieza que instala | ✓ | ✓ |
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

## Datos principales

| Entidad | Qué guarda | Se relaciona con |
| --- | --- | --- |
| Empresa | Nombre, NIT, configuración | Usuarios, vehículos, catálogo |
| Usuario | Nombre, rol, contacto | Empresa, intervenciones |
| Vehículo | Placa, tipo (tractocamión o tráiler), configuración de ejes, kilometraje | Posiciones, tráiler asociado |
| Posición | Sistema, eje, lado, ubicación en el diagrama | Vehículo, pieza instalada, tareas |
| Tipo de pieza | Nombre, sistema, intervalos de revisión y cambio | Piezas, plantillas de tarea |
| Pieza | Código, marca, proveedor, lote, costo, estado | Tipo de pieza, posición actual, historial |
| Plantilla de tarea | Nombre, intervalos, datos a registrar (torque, litros) | Tipo de pieza o sistema |
| Tarea programada | Vencimiento en km y fecha, responsable, estado | Vehículo, posición, plantilla |
| Intervención | Tipo, fecha, kilometraje, mediciones, resultado, fotos | Tarea, pieza, usuario |
| Checklist | Fecha, conductor, respuestas, hallazgos | Vehículo, novedades |
