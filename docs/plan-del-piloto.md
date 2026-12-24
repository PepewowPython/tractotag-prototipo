# Tractotag — Plan del piloto

28 de noviembre de 2026

## Objetivo y criterios de éxito

El piloto prueba en 4 semanas si un taller real usa Tractotag todos los días y si el cliente está dispuesto a pagar. No busca probar todas las funciones, sino la adopción y el valor.

| Criterio | Meta para declarar éxito |
| --- | --- |
| Intervenciones registradas en la app | 80% o más de las que hizo el taller en los vehículos del piloto |
| Tiempo para registrar una intervención | 2 minutos o menos en promedio |
| Datos perdidos o duplicados por la sincronización | Cero |
| Novedades reportadas por los conductores | Al menos una por vehículo en el mes |
| Intención de pago al final | El cliente confirma por escrito el precio de la carta de intención |

Si se cumplen los cinco, el piloto es exitoso. Si falla el primero, el problema es de adopción, no de funciones.

## Alcance, participantes y preparación

**Alcance:** 1 a 3 vehículos de un solo cliente: tractocamiones 3S2 con sus remolques, camiones o buses. Solo las funciones del MVP (ver el backlog); nada de checklist diario completo.

| Participante | Qué hace en el piloto |
| --- | --- |
| Jefe de taller | Asigna tareas, revisa la lista de vencidos y valida el catálogo |
| 1 a 3 técnicos | Registran cambios de pieza, tareas e inspecciones con foto |
| Conductores de los vehículos del piloto | Actualizan el kilometraje y reportan novedades |
| Equipo de Tractotag | Soporte diario por WhatsApp, visita semanal y medición |

**Preparación (la semana antes):**

- [ ] Firmar la carta de intención y la aceptación de la política de datos
- [ ] Ajustar el catálogo, los intervalos y la duración de los repuestos con el jefe de taller
- [ ] Confirmar con el manual los torques de cada modelo, sobre todo donde la app dice "Sin ficha"
- [ ] Registrar los vehículos y cargar solo las piezas que se conozcan (el resto se completa en el camino)
- [ ] Instalar la app desde la pista de pruebas de Google Play en los celulares de todos
- [ ] Capacitación de 30 minutos en el taller, con un registro de prueba por persona
- [ ] Acordar acceso a las salidas de repuestos y las facturas de los vehículos del piloto: es la base para medir el 80%

## Semana a semana

1. **Semana 1 — Arranque.** Uso acompañado: alguien de Tractotag está en el taller los primeros dos días. Se corrigen errores de uso y del catálogo. Meta: que cada técnico haya hecho al menos 3 registros solo.
2. **Semana 2 — Uso normal.** Soporte solo por WhatsApp. Visita al final de la semana para revisar las métricas con el jefe de taller y ajustar lo que estorbe.
3. **Semana 3 — Prueba de valor.** Se revisa con el jefe de taller qué tareas vencidas detectó la app (requinteos, aceite) que antes se habrían pasado. Se prueba la exportación del historial para auditoría.
4. **Semana 4 — Cierre.** Medición final, entrevista de cierre con el dueño, el jefe de taller y un conductor, y conversación sobre el precio y la suscripción.

Las correcciones se publican a la pista de pruebas como máximo una vez por semana, para no cambiarle la app al taller todos los días.

## Métricas y cómo se miden

| Métrica | Cómo se mide |
| --- | --- |
| % de intervenciones registradas | Registros en la app frente a las salidas de repuestos de bodega y las facturas de compra de los vehículos del piloto, revisadas en la visita semanal |
| Tiempo de registro | La app guarda cuándo se abre y se guarda cada formulario; se calcula el promedio |
| Errores de sincronización | Registros duplicados o con `por_revisar` en la base, y errores en Sentry |
| Novedades de conductores | Conteo de la tabla de novedades por vehículo |
| Tareas detectadas a tiempo | Tareas que pasaron a rojo y se cerraron en menos de 3 días |
| Satisfacción | Entrevista de cierre: ¿seguirían usando la app si se la quitamos mañana? |

La medición contra repuestos y facturas reemplaza la doble anotación en papel, que cansa al taller y distorsiona el resultado.

## Decisión al final del piloto

| Resultado | Decisión |
| --- | --- |
| Se cumplen los 5 criterios | Convertir al cliente en pago y buscar 2 clientes más con el caso del piloto |
| Uso de 60% a 79% y el cliente quiere seguir | Extender el piloto 4 semanas corrigiendo lo que frena el registro |
| Uso menor a 60% | Parar el desarrollo de funciones nuevas y entender por qué el taller no registra |
| Hay uso, pero el cliente no paga el precio | Revisar el precio y el segmento antes de seguir construyendo |
| Pérdida o duplicación de datos | Detener el piloto y corregir la sincronización antes de cualquier otro cliente |
