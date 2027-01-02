# Tractotag — Modelo de datos

Guía corta del esquema `tt` en PostgreSQL 16. La fuente son las migraciones de `db/migrations/`; `db/schema.sql` es la copia de referencia que CI compara.

## Relaciones principales

Resumen de las relaciones principales. Todas las tablas con sus campos están en el [diagrama entidad-relación](diagrama-entidad-relacion.md).

```mermaid
erDiagram
  empresas ||--o{ usuarios : tiene
  empresas ||--o{ vehiculos : tiene
  usuarios |o--o{ vehiculos : conduce
  usuarios ||--o{ refresh_tokens : "inicia sesión"
  vehiculos ||--o{ reportes : resume
  usuarios ||--o{ dispositivos : usa
  configuraciones |o--o{ vehiculos : define
  vehiculos ||--o{ posiciones : tiene
  posiciones |o--o{ posiciones : contiene
  vehiculos ||--o{ acoples : engancha
  vehiculos ||--o{ lecturas_km : registra
  vehiculos ||--o{ periodos_vehiculo : "estuvo activo"
  empresas ||--o| suscripciones : paga
  tipos_pieza ||--o{ piezas : clasifica
  proveedores |o--o{ piezas : vende
  proveedores |o--o{ precios_repuesto : cobra
  tipos_pieza ||--o{ precios_repuesto : es
  usuarios |o--o{ inventarios : cuenta
  inventarios |o--o{ reportes : resume
  piezas ||--o{ instalaciones : "se monta en"
  posiciones ||--o{ instalaciones : recibe
  plantillas_tarea ||--o{ tareas_programadas : genera
  vehiculos ||--o{ tareas_programadas : tiene
  tareas_programadas |o--o{ intervenciones : "se cumple con"
  vehiculos ||--o{ intervenciones : recibe
  vehiculos ||--o{ novedades : reporta
  intervenciones |o--o{ fotos : adjunta
  novedades |o--o{ fotos : adjunta
```

## Tablas

| Grupo | Tabla | Qué guarda |
| --- | --- | --- |
| Organización | `empresas`, `usuarios`, `dispositivos` | Cada empresa, su gente con rol (el `externo` no tiene contraseña ni celular guardado: su acceso es el trabajo) y sus celulares. `superusuario` marca a un administrador por empresa y lo escribe solo la base (RN-25) |
| Flota | `configuraciones` | Plantillas de ejes, una por archivo de `plantillas/`. Global, sin empresa. Una posición con `solo` existe únicamente en los vehículos con ese equipo |
| | `vehiculos`, `posiciones` | Tractocamiones, camiones, buses y remolques con su conductor, motor, suspensión, frenos y combustible, y cada lugar donde va una pieza |
| | `acoples` | Qué remolque lleva cada tracto y desde cuándo |
| | `lecturas_km` | Kilometrajes y, si el tablero las muestra, horas de motor; lo vigente queda en `vehiculos.km_actual` y `horas_actual` |
| Catálogo | `tipos_pieza`, `plantillas_tarea`, `proveedores` | Qué se instala y cuánto suele durar, cada cuánto se revisa y en qué tipos de vehículo (`aplica_a`), y quién lo vende |
| | `precios_repuesto` | Lo que cobra cada proveedor por una referencia, con su fecha (RF-50) |
| Piezas | `piezas`, `instalaciones` | Cada pieza física y dónde ha estado |
| Mantenimiento | `tareas_programadas` | Lo que hay que hacer, con vencimiento por km, fecha u horas; si se canceló, por qué |
| | `intervenciones` | Lo que se hizo y cuántos segundos tomó registrarlo. Es un hecho: no se edita, se anula |
| | `novedades`, `fotos` | Reportes y evidencias (la foto guarda solo la ruta) |
| Administración | `documentos`, `solicitudes`, `gastos` | Lo que vence de un vehículo o una persona, las compras por aprobar y lo que se paga además de los repuestos |
| | `inventarios` | Cada conteo de la bodega, con sus líneas en `jsonb`. No se edita, se anula; `aplicar_inventario` saca de bodega lo que falta (RN-24) |
| Mecánicos externos | `trabajos_externos`, `cotizaciones_externas`, `fotos_externas` | El acceso de un mecánico de afuera a un solo vehículo, con su código de un solo uso (solo la huella) y hasta cuándo; lo que cotiza y qué se decidió; sus fotos. No se sincronizan: van en línea (CAM-30) |
| Cobro | `periodos_vehiculo` | Cuándo estuvo activo cada vehículo. La escribe solo la base; `vehiculos_por_dia` cuenta los de cada día |
| | `precios` | Precio mensual y desde qué mes vale. Global, sin empresa. `cobro_del_mes` calcula el pago del día 1 |
| | `suscripciones`, `anos_pagados` | Hasta cuándo es la prueba gratis y qué años pagó por adelantado (RF-44) |
| | `cobros`, `pagos` | Lo que se cobró cada mes, ya fijo, y lo que se recibió, sin datos bancarios. La aplicación solo los lee; `estado_cuenta` dice cómo va la cuenta |
| Control | `bitacora` | Valor anterior y nuevo de cada cambio, y quién lo hizo |
| | `lotes_sync` | Lotes ya recibidos, para no aplicarlos dos veces |
| | `ediciones_campo` | Cuándo se hizo el último cambio de cada campo editable, para resolver conflictos (RNF-02) |
| | `refresh_tokens` | Sesiones abiertas, para poder cerrarlas |
| | `reportes` | Reportes pedidos y su estado: de un vehículo, de costos, de compras para el contador o de un inventario (`tipo`) |

La vista `estado_posiciones` calcula el color de cada posición (RN-06). La vista `desgaste_piezas` dice cuánto duró cada repuesto retirado; `desgaste_agregado()` saca de ahí los promedios que se podrían compartir y la API no puede llamarla (ADR 020).

## Lo que hace la base sola

| Función | Cuándo corre | Efecto |
| --- | --- | --- |
| `aplicar_lectura_km` | Nueva lectura | Sube el kilometraje vigente; si es menor, la deja `por_revisar` (RN-03) |
| `validar_jefe`, `soltar_grupo` | Se arma un grupo, o un jefe se va | Un técnico solo entra al grupo de un jefe activo; si el jefe se desactiva o cambia de rol, quedan sin grupo (RF-61) |
| `validar_solicitud` | Se pide o se responde una compra | Aprueba sola la de poco valor, exige al administrador para las demás y no deja cambiar lo respondido (RN-21) |
| `validar_acople` | Se engancha un remolque | Exige un tractocamión y un remolque (RN-14) |
| `ajustar_posiciones` | Cambian los ejes, la suspensión, los frenos o el combustible | Crea las posiciones que faltan, apaga las que sobran y cierra lo que tenían abierto (RN-11) |
| `validar_tarea` | Se crea o cambia una tarea | Exige vencimiento, motivo al cancelar y que la posición sea del vehículo (RN-10) |
| `crear_tareas_derivadas` | Cambio de pieza | Programa el requinteo (RN-07) |
| `cerrar_tarea` | Intervención con `tarea_id` | Cierra la tarea y programa la siguiente (RN-05) |
| `revertir_tareas` | Se anula una intervención | Reabre la tarea y cancela lo que generó |
| `actualizar_estado_pieza` | Se abre o cierra una instalación | Pieza `instalada` o `retirada` (RN-02) |
| `programar_iniciales` | La API registra un vehículo | Programa sus tareas recurrentes (RF-13) |
| `cambio_conductor`, `cambio_acople`, `cambio_rol` | Cambia lo que alguien puede ver | Su siguiente pull responde 410 |
| `limitar_plan` | Activar un vehículo | En el plan individual permite uno con motor y 5 remolques |
| `anotar_periodo` | Registrar, dar de baja o reactivar un vehículo | Abre o cierra su período en `periodos_vehiculo` (RF-43) |
| `iniciar_prueba` | Se crea una cuenta | Le da 30 días gratis (RF-44) |
| `anotar_ediciones` | Editar datos maestros y tareas | Anota la hora en que se cambió cada campo (RNF-02) |
| `registrar_bitacora` | Todo cambio | Guarda el antes y el después, sin claves (RNF-09) |
| `prohibir_borrado` | Intento de borrar un hecho | Lo impide (RN-09) |
| `ordenar_sync` | Toda escritura | Asigna `seq`, el cursor de la sincronización |

## Reglas para quien escriba código

1. **La empresa la pone la sesión.** Row Level Security filtra por `app.empresa_id`, que sale del token. Sin empresa fijada no se ve nada.
2. **Las llaves foráneas no pasan por RLS.** Si se recibe un id del cliente, hay que comprobar que sea visible, como hace `sync_validar_referencias`.
3. **Antes de escribir, el candado.** En la API se usa `DbService.escribir`, que llama a `tt.bloquear_escritura()`. Sin él puede haber un bloqueo mutuo con `/sync/pull`.
4. **Un cambio de esquema son dos archivos:** una migración nueva con su `migrate:down` y el mismo cambio en `db/schema.sql`. Una migración ya fusionada no se edita.
5. **Los id son UUIDv7** y los puede generar el celular.
