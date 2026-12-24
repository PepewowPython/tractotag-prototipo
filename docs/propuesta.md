# Tractotag — Propuesta de aplicación móvil

28 de noviembre de 2026

## Resumen ejecutivo

> **Diciembre de 2026.** Esta es la propuesta original, para tractocamiones. La app también maneja camiones y buses. Lo construido está en `docs/estado-de-requerimientos.md`.

Tractotag es una aplicación móvil para que conductores, técnicos y jefes de taller controlen las piezas reemplazables y las tareas de mantenimiento sencillo de cada tractocamión. Cada vehículo se ve como un diagrama 2D: se toca una pieza o un punto de servicio, se ve su estado y se registra la intervención en menos de dos minutos, con foto y sin necesidad de señal.

El foco no es el overhaul de motor ni las reparaciones mayores. Es lo que más se repite y más se olvida: grapas y tuercas que hay que requintear, aceite y filtros, pastillas y bandas de freno, bujes, bombillos, plumillas, correas y llantas. Si esto se controla bien, se evitan varadas, se alarga la vida de las piezas y se tiene evidencia de mantenimiento para auditorías.

## Problema y oportunidad

En la mayoría de flotas pequeñas y medianas, el mantenimiento menor se controla con cuadernos, hojas de Excel o la memoria del conductor. Por eso:

- Se pasan los kilómetros de cambio de aceite o de filtros sin que nadie lo note.
- No se requintean las tuercas de rueda ni las grapas en U después de un cambio de llanta o de ballesta.
- No se sabe qué marca o proveedor de una pieza dura más, porque no hay historial por pieza.
- Cuando llega una auditoría o un cliente pide soportes, no hay evidencia ordenada.

Una varada en carretera por una falla que se podía prevenir cuesta mucho más que la pieza: grúa, carga retrasada, días sin facturar y riesgo de accidente. La oportunidad es una herramienta móvil, simple y visual, pensada para quien está al lado del camión y no frente a un computador.

## Solución y alcance

La app cubre dos cosas: **piezas reemplazables** (se instalan, se desgastan y se cambian) y **tareas de mantenimiento sencillo** (se repiten cada cierto kilometraje o tiempo). Todo lo que exige desarmar el motor, la caja o el diferencial queda fuera del alcance inicial.

| Sistema | Piezas reemplazables | Tareas recurrentes |
| --- | --- | --- |
| Suspensión y muelles | Hojas de ballesta, grapas en U, bujes, pasadores, gemelos, bolsas de aire, amortiguadores | Requinteo de grapas, revisión de bujes y de flecha |
| Ruedas y llantas | Llantas, tuercas y espárragos | Requinteo de tuercas, presión, rotación, profundidad de labrado |
| Lubricación y filtros | Filtros de aceite, combustible, aire y secador de aire | Cambio de aceite de motor, caja y diferencial; engrase de quinta rueda y crucetas |
| Frenos | Bandas o pastillas, campanas, rachas | Ajuste de rachas, purga de tanques de aire |
| Eléctrico y cabina | Bombillos, plumillas, baterías | Revisión de luces y nivel de batería |
| Motor (servicio menor) | Correas, mangueras, refrigerante | Revisión de tensión de correas y niveles |

El catálogo es configurable: cada empresa puede agregar piezas y tareas, y definir sus propios intervalos por kilometraje, por horas o por fecha.

## Funcionalidades principales

1. **Diagrama 2D del vehículo** por configuración de ejes (2S2, 3S2, 3S3), con cada pieza en verde, amarillo o rojo según su estado.
2. **Registro rápido de intervenciones** con foto, kilometraje, responsable y observaciones; torque en tareas críticas como el requinteo.
3. **Alertas por kilometraje, horas o fecha**, con intervalos definidos por cada empresa.
4. **Historial por pieza** (código, marca, proveedor, fecha de instalación), que viaja con la pieza si cambia de posición.
5. **Checklist preoperacional** corto para el conductor.
6. **Funciona sin conexión** y sincroniza al volver la señal.
7. **Panel para el jefe de taller**: vencidas, piezas en riesgo, costo por km, duración por proveedor.
8. **Reportes exportables** en PDF o Excel para auditorías y clientes.

## Usuarios y flujo de uso

Tres usuarios: el **conductor** (checklist y novedades), el **técnico** (ejecuta y registra) y el **jefe de taller** (asigna y revisa el panel). El trabajo entra por una falla reportada por el conductor o por una alerta automática; el jefe asigna, el técnico registra desde el diagrama, y el estado, el historial y el panel quedan al día.

## Beneficios

| Para quién | Qué gana |
| --- | --- |
| Dueño o gerente de flota | Menos varadas y días sin facturar; costo de mantenimiento por kilómetro y por vehículo; evidencia ordenada para auditorías y clientes |
| Jefe de taller | Sabe qué está vencido sin perseguir a nadie; planea compras de repuestos; compara la duración de piezas por marca y proveedor |
| Técnico | Registra desde el celular junto al camión, con foto; menos papeleo |
| Conductor | Checklist diario corto; recordatorios claros; respaldo de que reportó a tiempo |

Frente a un software de flota genérico, Tractotag se diferencia por el diagrama 2D como forma de entrar a cada pieza, el foco en el mantenimiento menor que más se olvida y el uso sin conexión en patio y carretera.

## MVP, riesgos y próximos pasos

El MVP se valida con un piloto en un taller real antes de crecer (ver `docs/plan-del-piloto.md`).
