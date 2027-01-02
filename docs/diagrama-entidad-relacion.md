# Tractotag — Diagrama entidad-relación

Generado desde la base con `make diagrama-er`: no se edita a mano. Son 39 tablas del esquema `tt`. Qué guarda cada una y sus reglas están en el [modelo de datos](modelo-de-datos.md); los demás diagramas, en [diagramas](diagramas.md).

- **PK** es llave primaria y **FK**, llave foránea. "Opcional" es que puede quedar vacío.
- Una tabla dibujada sin campos tiene los suyos en otro grupo.
- No se dibujan las líneas de `empresa_id` (casi todas las tablas la llevan y apunta a `empresas`), `creado_por` ni `anulado_por` (apuntan a `usuarios`).

## 1. Organización y acceso

La empresa es la raíz: todo lo demás le pertenece.

```mermaid
erDiagram
  dispositivos |o--o{ refresh_tokens : "dispositivo_id"
  empresas ||--o{ usuarios : "empresa_id"
  usuarios |o--o{ codigos_correo : "usuario_id"
  usuarios ||--o{ dispositivos : "usuario_id"
  usuarios |o--o{ empresas : "comparte_desgaste_por"
  usuarios ||--o{ refresh_tokens : "usuario_id"
  usuarios |o--o{ usuarios : "jefe_id"
  empresas {
    uuid id PK
    text nombre
    text nit "opcional"
    text zona_horaria
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    text plan
    bool comparte_desgaste
    timestamptz comparte_desgaste_en "opcional"
    uuid comparte_desgaste_por FK "opcional"
    text documento_tipo "opcional"
    text documento "opcional"
    int4 aprobar_desde "opcional"
    bool admin_agrega_vehiculos
  }
  usuarios {
    uuid id PK
    uuid empresa_id FK
    text nombre
    citext correo "opcional"
    text telefono "opcional"
    rol_usuario rol
    text hash_clave "opcional"
    bool activo
    timestamptz acepto_politica "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int8 acceso_seq
    text politica_version "opcional"
    timestamptz borrado_en "opcional"
    timestamptz acepto_terminos "opcional"
    text terminos_version "opcional"
    uuid jefe_id FK "opcional"
    bool superusuario
  }
  dispositivos {
    uuid id PK
    uuid empresa_id FK
    uuid usuario_id FK
    text token_push "opcional"
    text plataforma
    text version_app "opcional"
    int8 ultimo_pull_seq
    timestamptz ultimo_contacto "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int8 carga_seq
  }
  refresh_tokens {
    uuid id PK
    uuid empresa_id FK
    uuid usuario_id FK
    uuid dispositivo_id FK "opcional"
    uuid familia
    timestamptz vence_en
    timestamptz usado_en "opcional"
    timestamptz revocado_en "opcional"
    timestamptz creado_en
  }
  codigos_correo {
    uuid id PK
    uuid pedido
    text correo
    text motivo
    uuid usuario_id FK "opcional"
    text codigo "opcional"
    int4 fallos
    timestamptz creado_en
    timestamptz cerrado_en "opcional"
  }
```

## 2. Flota

Cada vehículo toma sus posiciones de la configuración de ejes.

```mermaid
erDiagram
  configuraciones |o--o{ vehiculos : "configuracion"
  empresas ||--o{ vehiculos : "empresa_id"
  inventarios |o--o{ reportes : "inventario_id"
  posiciones |o--o{ posiciones : "padre_id"
  usuarios ||--o{ reportes : "pedido_por"
  usuarios |o--o{ vehiculos : "conductor_id"
  vehiculos ||--o{ acoples : "remolque_id"
  vehiculos ||--o{ acoples : "tracto_id"
  vehiculos ||--o{ lecturas_km : "vehiculo_id"
  vehiculos ||--o{ posiciones : "vehiculo_id"
  vehiculos |o--o{ reportes : "vehiculo_id"
  configuraciones {
    text codigo PK
    text nombre
    int4 version
    jsonb plantilla
    timestamptz actualizado_en
  }
  vehiculos {
    uuid id PK
    uuid empresa_id FK
    tipo_unidad tipo
    text placa
    text marca "opcional"
    text modelo "opcional"
    int4 anio "opcional"
    text vin "opcional"
    text configuracion FK "opcional"
    int4 km_actual
    bool activo
    timestamptz creado_en
    uuid creado_por FK "opcional"
    timestamptz actualizado_en
    int8 seq
    uuid conductor_id FK "opcional"
    int4 horas_actual "opcional"
    text suspension
    text combustible
    text frenos
    text motor "opcional"
    date parado_desde "opcional"
    text parado_motivo "opcional"
  }
  posiciones {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    text codigo
    text nombre
    text sistema
    text tipo
    int4 eje "opcional"
    bpchar lado "opcional"
    uuid padre_id FK "opcional"
    bool activo
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  acoples {
    uuid id PK
    uuid empresa_id FK
    uuid tracto_id FK
    uuid remolque_id FK
    timestamptz desde
    timestamptz hasta "opcional"
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  lecturas_km {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    int4 km
    fuente_km fuente
    timestamptz leido_en
    bool por_revisar
    uuid anulado_por FK "opcional"
    text motivo_anulacion "opcional"
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int4 horas "opcional"
  }
  reportes {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK "opcional"
    text formato
    date desde "opcional"
    date hasta "opcional"
    bool incluir_fotos
    text estado
    uuid pedido_por FK
    timestamptz creado_en
    timestamptz terminado_en "opcional"
    text tipo
    uuid inventario_id FK "opcional"
  }
```

## 3. Catálogo y piezas

Una pieza se monta en una posición mediante una instalación, que guarda desde y hasta cuándo. La factura de compra agrupa lo que llegó junto.

```mermaid
erDiagram
  facturas_compra |o--o{ piezas : "factura_compra_id"
  piezas ||--o{ instalaciones : "pieza_id"
  posiciones ||--o{ instalaciones : "posicion_id"
  proveedores |o--o{ facturas_compra : "proveedor_id"
  proveedores |o--o{ piezas : "proveedor_id"
  proveedores |o--o{ precios_repuesto : "proveedor_id"
  tipos_pieza ||--o{ piezas : "tipo_pieza_id"
  tipos_pieza ||--o{ precios_repuesto : "tipo_pieza_id"
  tipos_pieza {
    uuid id PK
    uuid empresa_id FK
    text codigo
    text nombre
    text sistema
    text tipo_posicion "opcional"
    int4 vida_util_km "opcional"
    int4 vida_util_dias "opcional"
    bool activo
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int4 minimo_bodega "opcional"
  }
  plantillas_tarea {
    uuid id PK
    uuid empresa_id FK
    text codigo
    text nombre
    text sistema
    text tipo_posicion "opcional"
    int4 intervalo_km "opcional"
    int4 intervalo_dias "opcional"
    int4 intervalo_horas "opcional"
    int4 aviso_pct
    text disparador "opcional"
    int4 km_tras_disparo "opcional"
    jsonb datos_requeridos
    bool activo
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    text_lista aplica_a "opcional"
  }
  proveedores {
    uuid id PK
    uuid empresa_id FK
    text nombre
    text nit "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    text tipo_documento "opcional"
    int2 dv "opcional"
    text direccion "opcional"
    text municipio "opcional"
    text pais "opcional"
  }
  precios_repuesto {
    uuid id PK
    uuid empresa_id FK
    uuid tipo_pieza_id FK
    text marca
    text referencia
    uuid proveedor_id FK "opcional"
    numeric precio_cop
    date fecha
    bool activo
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  facturas_compra {
    uuid id PK
    uuid empresa_id FK
    uuid proveedor_id FK "opcional"
    text numero
    date fecha
    text tipo_soporte "opcional"
    text codigo_unico "opcional"
    numeric subtotal_cop "opcional"
    numeric iva_cop "opcional"
    numeric total_cop "opcional"
    text forma_pago "opcional"
    numeric retencion_cop "opcional"
    uuid anulado_por FK "opcional"
    text motivo_anulacion "opcional"
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  piezas {
    uuid id PK
    uuid empresa_id FK
    uuid tipo_pieza_id FK
    text codigo "opcional"
    text marca "opcional"
    text referencia "opcional"
    uuid proveedor_id FK "opcional"
    text lote "opcional"
    numeric costo_cop "opcional"
    date fecha_compra "opcional"
    estado_pieza estado
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    text factura "opcional"
    uuid factura_compra_id FK "opcional"
  }
  instalaciones {
    uuid id PK
    uuid empresa_id FK
    uuid pieza_id FK
    uuid posicion_id FK
    timestamptz desde
    int4 km_desde
    timestamptz hasta "opcional"
    int4 km_hasta "opcional"
    text motivo_retiro "opcional"
    bool por_revisar
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
```

## 4. Mantenimiento

La tarea es lo que hay que hacer; la intervención, lo que se hizo.

```mermaid
erDiagram
  intervenciones |o--o{ fotos : "intervencion_id"
  intervenciones |o--o{ novedades : "cerrada_por_intervencion"
  novedades |o--o{ fotos : "novedad_id"
  piezas |o--o{ intervenciones : "pieza_entra_id"
  piezas |o--o{ intervenciones : "pieza_sale_id"
  plantillas_tarea ||--o{ tareas_programadas : "plantilla_id"
  posiciones |o--o{ intervenciones : "posicion_id"
  posiciones |o--o{ novedades : "posicion_id"
  posiciones |o--o{ tareas_programadas : "posicion_id"
  tareas_programadas |o--o{ intervenciones : "tarea_id"
  usuarios ||--o{ intervenciones : "realizado_por"
  usuarios ||--o{ novedades : "reportado_por"
  usuarios |o--o{ tareas_programadas : "asignada_a"
  vehiculos ||--o{ intervenciones : "vehiculo_id"
  vehiculos ||--o{ novedades : "vehiculo_id"
  vehiculos ||--o{ tareas_programadas : "vehiculo_id"
  tareas_programadas {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    uuid posicion_id FK "opcional"
    uuid plantilla_id FK
    int4 vence_km "opcional"
    date vence_fecha "opcional"
    estado_tarea estado
    uuid asignada_a FK "opcional"
    uuid origen_id "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int4 vence_horas "opcional"
    text motivo_cancelacion "opcional"
  }
  intervenciones {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    uuid posicion_id FK "opcional"
    uuid tarea_id FK "opcional"
    tipo_intervencion tipo
    uuid pieza_sale_id FK "opcional"
    uuid pieza_entra_id FK "opcional"
    int4 km
    timestamptz realizado_en
    uuid realizado_por FK
    resultado_insp resultado "opcional"
    jsonb mediciones
    text observaciones "opcional"
    uuid anulado_por FK "opcional"
    text motivo_anulacion "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int4 segundos_registro "opcional"
  }
  novedades {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    uuid posicion_id FK "opcional"
    text descripcion
    int4 km "opcional"
    timestamptz reportado_en
    uuid reportado_por FK
    estado_novedad estado
    uuid cerrada_por_intervencion FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    int4 segundos_registro "opcional"
  }
  fotos {
    uuid id PK
    uuid empresa_id FK
    uuid intervencion_id FK "opcional"
    uuid novedad_id FK "opcional"
    text ruta
    int4 bytes "opcional"
    bool subida
    timestamptz tomada_en
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
```

## 5. Cobro

Solo las escribe la base o el dueño; la aplicación las lee.

```mermaid
erDiagram
  empresas ||--o| suscripciones : "empresa_id"
  vehiculos ||--o{ periodos_vehiculo : "vehiculo_id"
  periodos_vehiculo {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    timestamptz desde
    timestamptz hasta "opcional"
  }
  precios {
    date desde PK
    int4 motor
    int4 remolque
    int4 individual
  }
  suscripciones {
    uuid empresa_id PK, FK
    date prueba_hasta
  }
  anos_pagados {
    uuid empresa_id PK, FK
    date desde PK
  }
  cobros {
    uuid empresa_id PK, FK
    date mes PK
    int4 valor
    jsonb lineas
    timestamptz creado_en
  }
  pagos {
    uuid id PK
    uuid empresa_id FK
    int4 valor
    text medio
    text referencia
    date recibido_el
    timestamptz anotado_en
  }
  uvt {
    int4 ano PK
    int4 valor
    text fuente
  }
```

## 6. Administración

Papeles que vencen, compras por aprobar, inventarios y lo que se paga además de los repuestos.

```mermaid
erDiagram
  facturas_compra |o--o{ gastos : "factura_compra_id"
  proveedores |o--o{ gastos : "proveedor_id"
  usuarios |o--o{ documentos : "usuario_id"
  usuarios ||--o{ solicitudes : "pedido_por"
  usuarios |o--o{ solicitudes : "respondida_por"
  vehiculos |o--o{ documentos : "vehiculo_id"
  vehiculos |o--o{ gastos : "vehiculo_id"
  vehiculos |o--o{ solicitudes : "vehiculo_id"
  documentos {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK "opcional"
    uuid usuario_id FK "opcional"
    text tipo
    text nombre "opcional"
    text numero "opcional"
    text entidad "opcional"
    date vence
    bool activo
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  solicitudes {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK "opcional"
    text descripcion
    int4 cantidad
    int4 valor_cop "opcional"
    text estado
    uuid pedido_por FK
    uuid respondida_por FK "opcional"
    timestamptz respondida_en "opcional"
    text respuesta "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
  gastos {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK "opcional"
    text categoria
    text descripcion "opcional"
    int4 valor_cop
    date fecha
    text proveedor "opcional"
    text factura "opcional"
    uuid anulado_por FK "opcional"
    text motivo_anulacion "opcional"
    uuid creado_por FK "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
    uuid factura_compra_id FK "opcional"
    uuid proveedor_id FK "opcional"
  }
  inventarios {
    uuid id PK
    uuid empresa_id FK
    timestamptz contado_en
    jsonb lineas
    text nota "opcional"
    uuid creado_por FK "opcional"
    uuid anulado_por FK "opcional"
    text motivo_anulacion "opcional"
    timestamptz creado_en
    timestamptz actualizado_en
    int8 seq
  }
```

## 7. Mecánicos externos

Un trabajo da acceso a un solo vehículo por unos días. El mecánico manda cotizaciones con fotos, y quien lo llamó las aprueba o las rechaza.

```mermaid
erDiagram
  cotizaciones_externas |o--o{ fotos_externas : "cotizacion_id"
  trabajos_externos ||--o{ cotizaciones_externas : "trabajo_id"
  trabajos_externos ||--o{ fotos_externas : "trabajo_id"
  usuarios |o--o{ cotizaciones_externas : "decidida_por"
  usuarios ||--o{ cotizaciones_externas : "enviada_por"
  usuarios |o--o{ trabajos_externos : "cerrado_por"
  usuarios |o--o{ trabajos_externos : "mecanico_id"
  vehiculos ||--o{ trabajos_externos : "vehiculo_id"
  trabajos_externos {
    uuid id PK
    uuid empresa_id FK
    uuid vehiculo_id FK
    text descripcion
    text nombre
    text celular
    uuid mecanico_id FK "opcional"
    text codigo_huella "opcional"
    timestamptz codigo_vence_en "opcional"
    int2 dias
    timestamptz activado_en "opcional"
    timestamptz vence_en "opcional"
    text estado
    timestamptz aviso_terminado "opcional"
    uuid creado_por FK
    timestamptz creado_en
    uuid cerrado_por FK "opcional"
    timestamptz cerrado_en "opcional"
    text motivo_cierre "opcional"
    timestamptz actualizado_en
  }
  cotizaciones_externas {
    uuid id PK
    uuid empresa_id FK
    uuid trabajo_id FK
    numeric mano_obra_cop
    numeric repuestos_cop
    text detalle "opcional"
    int2 dias_estimados "opcional"
    uuid_lista novedades
    text estado
    uuid enviada_por FK
    timestamptz enviada_en
    uuid decidida_por FK "opcional"
    timestamptz decidida_en "opcional"
    text motivo "opcional"
  }
  fotos_externas {
    uuid id PK
    uuid empresa_id FK
    uuid trabajo_id FK
    uuid cotizacion_id FK "opcional"
    text ruta
    int4 bytes "opcional"
    bool subida
    timestamptz creado_en
  }
```

## 8. Control

Trazabilidad y sincronización.

```mermaid
erDiagram
  dispositivos ||--o{ lotes_sync : "dispositivo_id"
  bitacora {
    int8 id PK
    uuid empresa_id
    text tabla
    uuid fila_id
    text operacion
    uuid usuario_id "opcional"
    jsonb antes "opcional"
    jsonb despues "opcional"
    timestamptz en
  }
  lotes_sync {
    uuid id PK
    uuid empresa_id FK
    uuid dispositivo_id FK
    timestamptz recibido_en
    int4 cambios
    int4 rechazados
    jsonb resultado "opcional"
  }
  ediciones_campo {
    uuid empresa_id FK
    text tabla PK
    uuid fila_id PK
    text campo PK
    timestamptz hecho_en
  }
```
