# Tractotag — Diagramas

27 de diciembre de 2026. Muestran lo que está construido; lo previsto se marca así. Las tablas con todos sus campos están en el [diagrama entidad-relación](diagrama-entidad-relacion.md), que se genera desde la base.

## Qué revisar después de un cambio

| Si cambió | Revise |
| --- | --- |
| Lo que puede hacer un rol, o un requerimiento | [Casos de uso](#1-casos-de-uso) |
| Una tabla o una columna | `make diagrama-er` |
| Una clase del núcleo de la app o un módulo de la API | [Clases](#2-clases) |
| El ingreso, la sincronización, un registro o el conector | [Secuencias](#3-secuencias) |
| Los pasos de un trabajo de mantenimiento | [Actividad](#4-actividad) |
| Un estado o quién lo mueve | [Estados](#5-estados) |
| Un servicio, un puerto o dónde corre algo | [Componentes y despliegue](#6-componentes-y-despliegue) |

## 1. Casos de uso

Mermaid no tiene un dibujo propio para casos de uso: las personas van en rectángulos y los casos, en óvalos. Los permisos exactos están en la [matriz](matriz-de-requerimientos.md#roles-y-permisos).

### Taller y carretera

```mermaid
flowchart LR
  C[Conductor]
  T[Técnico]
  J[Jefe de taller]
  subgraph Tractotag
    U01([CU-01 Ingresar])
    U02([CU-02 Ver el vehículo y sus piezas])
    U03([CU-03 Actualizar kilometraje y horas])
    U04([CU-04 Reportar novedad])
    U05([CU-05 Cambiar una pieza])
    U06([CU-06 Registrar una tarea])
    U07([CU-07 Inspeccionar una posición])
    U08([CU-08 Atender novedad])
    U09([CU-09 Enganchar remolque])
    U10([CU-10 Adjuntar foto])
    U11([CU-11 Asignar tarea])
    U30([CU-30 Ver precios de una referencia])
  end
  C --- U01 & U02 & U03 & U04
  U01 & U02 & U03 & U04 --- T
  T --- U05 & U06 & U07 & U08 & U09
  U05 & U06 & U07 & U08 & U09 & U11 --- J
  U04 -.->|puede incluir| U10
  U05 -.->|al escribir la referencia| U30
  U05 -.->|puede incluir| U10
  U06 -.->|si se rechaza, incluye| U10
  U07 -.->|si se rechaza, incluye| U10
```

El técnico también pide compras (CU-26). El jefe de taller hace todo lo que hace el técnico. El administrador entra, ve la flota, actualiza el kilometraje y engancha remolques, pero no registra trabajos.

### Administración

```mermaid
flowchart LR
  J[Jefe de taller]
  A[Administrador]
  N[Visitante]
  K[Claude del usuario]
  D[Dueño de Tractotag]
  subgraph Tractotag
    U12([CU-12 Registrar y editar vehículos])
    U13([CU-13 Administrar repuestos])
    U14([CU-14 Crear, reprogramar y cancelar tareas])
    U15([CU-15 Ver vencimientos y costos])
    U16([CU-16 Pedir reporte])
    U17([CU-17 Configurar catálogo])
    U18([CU-18 Administrar usuarios])
    U19([CU-19 Autorizar datos de desgaste])
    U20([CU-20 Ver el plan y los pagos])
    U21([CU-21 Crear cuenta])
    U22([CU-22 Conectar Claude])
    U23([CU-23 Registrar la flota desde Excel])
    U24([CU-24 Anotar pagos])
    U25([CU-25 Llevar los papeles])
    U26([CU-26 Pedir una compra])
    U27([CU-27 Aprobar compras])
    U28([CU-28 Anotar gastos y ver el resumen])
    U29([CU-29 Ver quién cambió qué])
    U31([CU-31 Llevar la lista de precios])
    U32([CU-32 Costos y compras para el contador])
    U33([CU-33 Hacer el inventario])
    U34([CU-34 Decidir quién agrega vehículos])
  end
  J --- U12 & U13 & U14 & U15 & U16 & U22 & U25 & U26 & U28 & U31 & U32 & U33
  U12 & U13 & U14 & U15 & U16 & U17 & U18 & U19 & U20 & U22 & U25 & U26 & U27 & U28 & U29 & U31 & U32 & U33 & U34 --- A
  U27 -.->|responde| U26
  U34 -.->|limita| U12
  N --- U21
  U22 -.->|permite| U23
  U23 --- K
  U23 -.->|usa| U12
  U24 --- D
```

El dueño de un plan individual reúne al conductor, al técnico, al jefe y al administrador en una sola persona, sin crear usuarios.

### Seguimiento de los casos de uso

El detalle de cada requerimiento está en su [estado](estado-de-requerimientos.md).

| Caso de uso | Requerimientos | Sin señal | Estado |
| --- | --- | --- | --- |
| CU-01 Ingresar, cambiar o recuperar la contraseña, borrar la cuenta | RF-22, RF-23, RF-34, RF-42, RF-46 | No; ya adentro, sí | Hecho. Recuperarla necesita el servicio de correo |
| CU-02 Ver el vehículo y sus piezas | RF-04, RF-05, RF-06, RF-27, RF-37, RF-38 | Sí | Hecho. Faltan los tractocamiones de 2 ejes |
| CU-03 Actualizar kilometraje y horas | RF-03, RF-35 | Sí | Hecho |
| CU-04 Reportar novedad | RF-31, RF-39 | Sí | Hecho |
| CU-05 Cambiar una pieza | RF-09, RF-10, RF-14, RF-28 | Sí | Hecho |
| CU-06 Registrar una tarea | RF-11, RF-13, RF-38 | Sí | Hecho |
| CU-07 Inspeccionar una posición | RF-32 | Sí | Hecho |
| CU-08 Atender novedad | RF-31 | Sí | Hecho |
| CU-09 Enganchar remolque | RF-02 | Sí | Hecho |
| CU-10 Adjuntar foto | RF-12 | Sí | Hecho |
| CU-11 Asignar tarea | RF-15, RF-16 | Sí | Hecho. El aviso al instante necesita Firebase |
| CU-12 Registrar y editar vehículos | RF-01, RF-27, RF-28, RF-37 | Registrar, no; editar, sí | Hecho |
| CU-13 Administrar repuestos | RF-08, RF-28, RF-33 | Sí | Hecho |
| CU-14 Crear, reprogramar y cancelar tareas | RF-26 | Sí | Hecho |
| CU-15 Ver vencimientos y costos | RF-13, RF-19, RF-20, RF-33, RF-51 | Sí; descargar el informe, no | Hecho. Falta la mano de obra |
| CU-16 Pedir reporte | RF-21 | No | Hecho |
| CU-17 Configurar catálogo | RF-07 | Sí | Hecho |
| CU-18 Administrar usuarios | RF-22 | No | Hecho |
| CU-19 Autorizar datos de desgaste | RF-29 | No | En exploración |
| CU-20 Ver el plan y los pagos | RF-43, RF-44 | No | Hecho, apagado. Falta el pago automático |
| CU-21 Crear cuenta | RF-34, RF-40, RF-47 | No | Hecho, apagado hasta publicar |
| CU-22 Conectar Claude y CU-23 Registrar la flota desde Excel | RF-45 | No | Hecho. Falta el servidor en internet |
| CU-24 Anotar pagos | RF-44 | No | Hecho, desde la base |
| CU-25 Llevar los papeles | RF-55 | Sí | Hecho |
| CU-26 Pedir una compra y CU-27 Aprobar compras | RF-57 | Sí | Hecho |
| CU-28 Anotar gastos y ver el resumen | RF-56, RF-58, RF-59 | Sí | Hecho |
| CU-29 Ver quién cambió qué | RF-60 | No | Hecho |
| CU-30 Ver precios de una referencia y CU-31 Llevar la lista de precios | RF-50 | Sí | Hecho |
| CU-32 Ver costos y descargar las compras para el contador | RF-51, RF-62 | La descarga, no | Hecho |
| CU-33 Hacer el inventario | RF-63 | La descarga, no | Hecho |
| CU-34 Decidir quién agrega vehículos (solo el superusuario) | RF-64 | No | Hecho |

Sin caso de uso propio, porque son de toda la app: RF-30 (aviso de versión), RF-36 (demostración), RF-41 (idiomas), RF-48 (tema y letra) y RF-49 (millas). Sin empezar: RF-17, RF-18, RF-24 y RF-25.

## 2. Clases

### Núcleo de la app

Lo que permite trabajar sin señal. No están las pantallas.

```mermaid
classDiagram
  class Espacio {
    +BaseLocal base
    +MotorSync motor
    +cerrar()
  }
  class BaseLocal {
    +guardar(cambios, titulo, detalle, fotos)
    +aplicarPagina(cambios, cursor)
    +vaciarDescargado()
    +rechazar(motivos)
    +descartar(grupo)
    +fotoSubida(id)
  }
  class CambioLocal {
    +String tabla
    +String operacion
    +String id
    +Map datos
  }
  class MotorSync {
    +String dispositivoId
    +avance AvanceSync
    +sincronizar()
    +detener()
  }
  class ApiSync {
    <<interface>>
    +push(lote)
    +pull(cursor)
    +subirFoto(id, jpeg)
  }
  class ClienteApi {
    +ingresar(usuario, clave)
    +crearVehiculo(datos)
    +reporte(vehiculo, opciones)
    +cuenta()
  }
  class ApiDemo
  class EnLinea {
    +crearVehiculo(datos)
    +crearUsuario(datos)
    +cambiarClave(actual, nueva)
    +borrarCuenta(visto)
  }
  class EnLineaDemo
  class AlmacenSesion {
    +Sesion actual
    +guardar(sesion)
    +borrar()
  }
  class Boveda {
    <<interface>>
    +leer(clave)
    +escribir(clave, valor)
    +borrar(clave)
  }
  class Ajustes {
    +Tema tema
    +Letra letra
    +Distancia distancia
    +leer(boveda)
    +guardar(boveda)
  }
  class BovedaSegura
  Espacio *-- BaseLocal
  Espacio *-- MotorSync
  MotorSync --> BaseLocal : lee la cola
  MotorSync --> ApiSync : envía y recibe
  BaseLocal ..> CambioLocal : guarda
  ApiSync <|.. ClienteApi
  ApiSync <|.. ApiDemo
  EnLinea <|.. EnLineaDemo
  EnLinea --> ClienteApi : lo que exige señal
  ClienteApi --> AlmacenSesion : token
  AlmacenSesion --> Boveda : guarda cifrado
  Boveda <|.. BovedaSegura
  Ajustes --> Boveda : guarda
```

### Diagrama y ficha del vehículo

```mermaid
classDiagram
  class Plantilla {
    +double ancho
    +para(equipo) Plantilla
    +visibles(unidad)
    +estadosVisibles(unidad, estados)
    +franjas(unidad)
  }
  class PiezaDibujo {
    +String codigo
    +String unidad
    +String tipo
    +int eje
    +String padre
    +Rect forma
    +Map solo
  }
  class Estado {
    <<enumeration>>
    verde
    amarillo
    rojo
  }
  class Diagrama
  class MiniVehiculo
  class FichaTecnica
  class TorqueDeFicha
  class MotorDeFicha
  class Tablero
  class LuzTablero
  Plantilla *-- "muchas" PiezaDibujo
  Plantilla ..> Estado
  Diagrama --> Plantilla : dibuja
  MiniVehiculo ..> Estado
  FichaTecnica *-- TorqueDeFicha
  FichaTecnica *-- MotorDeFicha
  Tablero *-- LuzTablero
```

### Módulos de la API

Cada controlador revisa la petición y el rol; las reglas están en la base. Además de los dibujados, todos los que guardan datos usan `DbService`.

```mermaid
classDiagram
  class JwtGuard {
    exige sesión en todo lo no público
  }
  class DbService {
    +enSesion(sesion, fn)
    +escribir(sesion, fn)
    +exigirAlDia(c)
    +sinSesion(sql)
  }
  class AuthService {
    +identificar()
    +abrirConector()
    +rotar()
    +pedirCodigo(correo, motivo)
    +recuperar(correo, codigo, nueva)
  }
  class CorreoService {
    +enviar(para, mensaje)
  }
  class ConectorService {
    +peticion(q)
    +permitir(p, usuario, clave)
    +canjear(f)
    +sesion(token)
  }
  class AlmacenService {
    +url(metodo, ruta, usuario)
  }
  class ReportesService
  class AuthController
  class UsuariosController
  class SyncController
  class VehiculosController
  class TareasController
  class PiezasController
  class CatalogoController
  class FotosController
  class ArchivosController
  class ReportesController
  class CuentaController
  class PermisoController
  class McpController
  AuthController --> AuthService
  UsuariosController --> AuthService
  AuthService --> DbService
  AuthService --> CorreoService : códigos
  SyncController --> DbService
  VehiculosController --> DbService
  TareasController --> DbService
  PiezasController --> DbService
  CatalogoController --> DbService
  CuentaController --> DbService
  FotosController --> AlmacenService
  ArchivosController --> AlmacenService
  ReportesController --> ReportesService
  ReportesService --> AlmacenService
  ReportesService --> DbService
  PermisoController --> ConectorService
  McpController --> ConectorService
  McpController ..> VehiculosController : mismo registro de vehículos
  ConectorService --> AuthService
```

## 3. Secuencias

### Ingresar

```mermaid
sequenceDiagram
  actor P as Persona
  participant A as App
  participant S as API
  participant B as PostgreSQL
  P->>A: usuario y contraseña
  A->>S: POST /v1/auth/login
  S->>B: busca a la persona y revisa los intentos
  S->>S: compara con Argon2id
  S->>B: guarda la sesión del celular
  S-->>A: acceso de 15 minutos y renovación
  A->>A: guarda la sesión en el Keystore
  A->>A: abre la base cifrada de esa persona
  loop hasta que no haya más
    A->>S: GET /v1/sync/pull
    S-->>A: página de datos y cursor
  end
```

### Recuperar la contraseña

Crear una cuenta con contraseña usa el mismo código, con `motivo: registro`, y termina en `POST /v1/auth/registro`.

```mermaid
sequenceDiagram
  actor P as Persona
  participant A as App
  participant S as API
  participant B as PostgreSQL
  participant C as Servicio de correo
  P->>A: Olvidé mi contraseña, y su correo
  A->>S: POST /v1/auth/codigo
  S->>B: tt.pedir_codigo guarda solo la huella y revisa los límites
  S-->>A: 202, exista o no la cuenta
  S->>C: código de 6 números, en el idioma de la app
  C-->>P: correo
  P->>A: código y contraseña nueva
  A->>S: POST /v1/auth/recuperar
  S->>B: prueba el código, cambia la contraseña y cierra las sesiones
  S-->>A: 204
  A-->>P: vuelve al ingreso para entrar con la nueva
```

### Registrar un trabajo sin señal y sincronizar

```mermaid
sequenceDiagram
  actor T as Técnico
  participant A as App
  participant L as Base local
  participant M as MotorSync
  participant S as API
  participant B as PostgreSQL
  participant F as Archivos
  T->>A: guarda el trabajo con foto
  A->>L: registro, foto y cola, en una transacción
  A-->>T: guardado
  Note over M,S: cuando vuelve la señal
  M->>L: toma hasta 500 cambios y les pone lote_id
  M->>S: POST /v1/sync/push
  S->>B: tt.sync_push con la empresa del token
  B->>B: revisa rol y reglas, cierra la tarea y programa la siguiente
  B-->>S: aplicados, duplicados, rechazados y conflictos
  S-->>M: resultado
  M->>L: quita lo aplicado y deja lo rechazado en Por corregir
  M->>S: GET /v1/sync/pull
  S-->>M: tareas nuevas y estados
  M->>S: POST /v1/fotos/subida
  S-->>M: dirección firmada
  M->>F: PUT de la foto
```

Si se corta la red, el lote se reenvía con el mismo `lote_id` y el servidor no lo aplica dos veces. Las demás respuestas están en [sincronización](sincronizacion.md).

### Conectar Claude y registrar la flota

```mermaid
sequenceDiagram
  actor U as Jefe o administrador
  participant C as Su Claude
  participant S as API
  participant B as PostgreSQL
  U->>C: agrega el conector de Tractotag
  C->>S: POST /mcp sin permiso
  S-->>C: 401 y dónde pedirlo
  C->>U: abre la página /conectar
  U->>S: correo y contraseña, en la página de Tractotag
  S-->>C: código, de vuelta a claude.ai
  C->>S: POST /conectar/token con la prueba PKCE
  S-->>C: permiso de 15 minutos y renovación
  U->>C: adjunta el Excel y pide subir la flota
  C->>S: ver_cuenta y listar_vehiculos
  C-->>U: lista y datos que faltan
  U->>C: responde y confirma
  C->>S: registrar_vehiculos, hasta 50
  S->>B: el mismo registro de la app, uno por uno
  S-->>C: registrado, ya existía o rechazado con su motivo
  C-->>U: resultado
```

## 4. Actividad

Un cambio de pieza, desde que se detecta hasta que queda programado lo siguiente.

```mermaid
flowchart TD
  I((Inicio)) --> A[El conductor reporta una novedad o vence una tarea]
  A --> B[La posición o la tarea aparece pendiente]
  B --> C[El jefe asigna la tarea a un técnico]
  C --> D[El técnico abre el vehículo y toca la posición]
  D --> E{¿Cambia la pieza?}
  E -->|No| F[Registra la tarea o la inspección]
  E -->|Sí| G[Elige la que entra y el motivo de la que sale]
  G --> H[La que sale queda retirada y la que entra, instalada]
  F --> R{¿Quedó rechazada?}
  R -->|Sí| K[Exige foto y observación; la posición queda en rojo]
  K --> D
  R -->|No| S[Se guarda en el celular y se envía al haber señal]
  H --> S
  S --> P{¿Era llanta o ballesta?}
  P -->|Sí| Q[La base programa el requinteo]
  P -->|No| V{¿Cerró una tarea que se repite?}
  Q --> V
  V -->|Sí| W[La base programa la siguiente]
  V -->|No| X((Fin))
  W --> X
```

## 5. Estados

### Tarea programada

```mermaid
stateDiagram-v2
  [*] --> pendiente : se programa
  pendiente --> asignada : el jefe la asigna
  asignada --> pendiente : se quita el técnico
  pendiente --> cerrada : se registra el trabajo
  asignada --> cerrada : se registra el trabajo
  cerrada --> pendiente : se anula el trabajo, sin técnico
  cerrada --> asignada : se anula el trabajo, con técnico
  pendiente --> cancelada : con motivo
  asignada --> cancelada : con motivo
  cancelada --> [*]
```

Un trabajo rechazado no cierra la tarea.

### Pieza

```mermaid
stateDiagram-v2
  [*] --> en_bodega : se registra
  en_bodega --> instalada : se monta
  instalada --> retirada : se quita
  retirada --> instalada : se vuelve a montar
```

La base también admite `desechada`, pero ninguna pantalla la usa todavía.

### Novedad

```mermaid
stateDiagram-v2
  [*] --> abierta : se reporta
  abierta --> cerrada : el técnico o el jefe la atiende
  cerrada --> [*]
```

La base también admite `en_proceso`, sin uso en la app.

### Registro en la cola del celular

```mermaid
stateDiagram-v2
  state "por enviar" as pe
  state "en un lote" as lote
  state "por corregir" as pc
  [*] --> pe : se guarda
  pe --> lote : hay señal
  lote --> lote : se cortó la red, mismo lote_id
  lote --> [*] : aplicado o duplicado
  lote --> pc : rechazado
  pc --> [*] : la persona lo descarta
```

### Cuenta que paga

Solo con `COBROS=1`.

```mermaid
stateDiagram-v2
  state "al día" as al_dia
  state "por pagar" as por_pagar
  [*] --> prueba : se crea, 30 días
  prueba --> al_dia : termina la prueba
  al_dia --> por_pagar : día 1, con un cobro sin pagar
  por_pagar --> al_dia : se anota el pago
  por_pagar --> limitada : desde el día 11
  limitada --> al_dia : se anota el pago
```

La cuenta limitada ve y descarga todo, pero no registra.

## 6. Componentes y despliegue

### Componentes

```mermaid
flowchart LR
  subgraph Celular
    PA[Pantallas Flutter] --> ES[Espacio: base local y MotorSync]
    PA --> EL[EnLinea]
    SP[Segundo plano: WorkManager] --> ES
    ES --> DB1[(SQLCipher)]
    CT[Catálogos y plantillas en la app] --> PA
  end
  subgraph Servidor
    API[API NestJS] --> DB2[(PostgreSQL 16)]
    API --> AR[Archivos]
  end
  CL[Claude del usuario] -->|MCP y OAuth| API
  ES -->|push, pull y fotos| API
  EL -->|HTTPS| API
  API -->|valida el ingreso| GO[Google]
  API -.->|SMTP, apagado hasta configurarlo| CO[Servicio de correo]
```

### Despliegue actual

No hay servidor en internet. La demo funciona sola, sin servidor.

```mermaid
flowchart TB
  subgraph PC[Computador de desarrollo, Docker Compose]
    A1[api, puerto 3000] --> D1[(db: PostgreSQL 16, puerto 5432)]
    A1 --> V1[/volumen datos-archivos/]
    MI[migrar: dbmate] --> D1
    SE[semillas] --> D1
  end
  subgraph GH[GitHub]
    R1[Repositorio privado] --> CI[Actions: base, API, app, emulador]
    R2[Repositorio público de la demo] --> RE[Release con el APK firmado]
  end
  CE[Celular o emulador] -->|desarrollo| A1
  RE -->|descarga| DE[Celular con la demo, sin servidor]
```

### Despliegue previsto

Es el diseño de la ADR 011. **No está hecho** y falta decidir la región.

```mermaid
flowchart LR
  AP[App Android y iPhone] -->|HTTPS| CR[Cloud Run: API]
  CL[Claude del usuario] -->|HTTPS| CR
  CR --> SQ[(Cloud SQL: PostgreSQL)]
  CR --> ST[Cloud Storage: fotos y reportes]
  SM[Secret Manager] --> CR
  CR -->|SMTP| RS[Resend: códigos por correo]
```
