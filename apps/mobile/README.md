# apps/mobile — App de Tractotag

Flutter, Riverpod, Drift sobre SQLCipher, Dio y go_router (ADR 001 y 002). Android 9 o superior. iOS 15 está en preparación: ver [iPhone](#iphone).

**Ya hace:** todo el MVP: flota de tractocamiones, camiones, buses y remolques, diagramas, tareas, repuestos con precio, ficha técnica, novedades con foto, catálogo, usuarios y reportes, con o sin señal. El detalle está en `docs/estado-de-requerimientos.md`.

**Falta:** avisos inmediatos con Firebase, la llave de firma de la app definitiva y probarla en celulares.

## Usarla

Con la API corriendo (`make db` y `make api`) y un celular con la depuración USB activa:

```bash
make app
```

`make app` corre `adb reverse tcp:3000 tcp:3000`, que se pierde al desconectar el cable: hay que repetirlo. La API solo escucha en este computador, a propósito, para no exponer en la red las claves de desarrollo.

Sin Flutter instalado, se descarga el artefacto `tractotag-debug-apk` de una corrida de CI y se instala así:

```bash
adb reverse tcp:3000 tcp:3000
adb install -r app-debug.apk
```

En el emulador sirve `flutter run`: la dirección por defecto es `http://10.0.2.2:3000`. Los usuarios ficticios están en
`apps/api/README.md`. La versión de entrega exige una dirección `https://` en `--dart-define=API_URL=...`.

## Demostración sin servidor

`--dart-define=DEMO=true` arma una versión que no necesita servidor ni cuenta: se elige con qué papel entrar, trae una flota ficticia y guarda
todo cifrado en el celular. `lib/demo/demo.dart` imita lo que hace la base del servidor (cerrar una tarea y programar la siguiente, crear el
requinteo). Si cambia una de esas reglas, cambia ahí también. El reporte PESV no está, porque lo arma el servidor.

Los datos salen de `node tools/generar_demo.mjs`. El flujo `demo.yml` arma el APK, lo prueba en emulador sin red y lo publica en Releases.

## iPhone

El proyecto está en `ios/`, pero **todavía no se ha compilado ni probado en un iPhone**: hace falta un Mac. El flujo `iOS` de GitHub Actions lo compila sin firmar, a mano o en un PR que toque `ios/`.

- **Segundo plano:** los nombres `revisar` y `enviar` están en `segundo_plano.dart`, `Info.plist` y `AppDelegate.swift`; se cambian en los tres. iOS decide cuándo corren.
- **Google:** el botón está oculto. Falta el cliente OAuth de iOS y ofrecer al lado otro ingreso que proteja el correo (regla 4.8 de Apple).
- **Idiomas:** el permiso de la cámara todavía se pide en español en todos.
- **Copias:** la base queda fuera de iCloud, como en Android.
- **Ícono:** sale de `diseno/logo/icono-app.svg`, recortado al cuadro visible y sin transparencia.

## Pruebas

| Comando | Qué comprueba |
| --- | --- |
| `make app-pruebas` | Análisis, cifrado de la base, motor de sincronización, vencimientos y pantallas |
| `make app-api` | La app contra la API real: sesión, carga inicial, colores iguales a los del servidor, envío y permisos |
| `make app-emulador` | La app completa en un emulador: Keystore, SQLCipher, cortes de señal, reinicios y envío. En CI se lanza a mano |

`CAPTURAS=/ruta flutter test --update-goldens test/pantallas_test.dart` guarda una imagen de cada pantalla.

Los dibujos salen de `assets/plantillas/`, copia de `plantillas/`; CI comprueba que sean iguales. Los modelos, repuestos, torques y motores están en `assets/catalogo/`: todo torque lleva su fuente y `ficha_test.dart` lo exige.

## Cómo está organizada

| Carpeta | Contiene |
| --- | --- |
| `lib/app` | Tema, rutas, logo, piezas visuales comunes y proveedores de Riverpod |
| `lib/core/db` | `esquema.drift` (tablas y consultas) y `BaseLocal`: guardar con cola, aplicar un pull, rechazar |
| `lib/core/sync` | `MotorSync`: el ciclo de `docs/sincronizacion.md` |
| `lib/core/idioma.dart`, `lib/core/idiomas` | El idioma elegido, `tr` y las cuatro listas de traducción (RF-41, ADR 025) |
| `lib/core/network` | `ClienteApi`: peticiones y renovación de la sesión |
| `lib/core/domain` | Vencimientos y colores (RN-06), tipos de vehículo, plantillas y ficha técnica, en Dart puro |
| `lib/features` | Una carpeta por función: `auth`, `flota`, `tareas`, `registros`, `vehiculo`, `piezas`, `admin`, `administracion`, `cuenta` |
| `lib/demo` | La versión sin servidor |

## Reglas para seguir construyendo

- Todo texto que se muestre va en `tr('texto en español {0}', [valor])` y se agrega a las cuatro listas de `lib/core/idiomas`: `idioma_test.dart` falla si falta uno. Los nombres que vienen de la base se muestran con `trDato`. Lo que se guarda o se envía queda en español.
- Una pantalla lee de `BaseLocal` y guarda con `BaseLocal.guardar`. No llama a la API, salvo para lo que solo puede hacer el servidor, como registrar un vehículo.
- Lo que deba viajar junto se guarda en una sola llamada a `guardar`: así va en el mismo lote (RN-08).
- Lo que calcula el servidor va en `soloLocal`: se ve de inmediato, pero no se envía.
- Después de cambiar `esquema.drift`, correr `make app-codigo`. Además, subir `schemaVersion` y escribir la migración: ya hay celulares con datos.
- Cada usuario tiene su propia base y su propia llave, guardada en el Keystore. Cerrar la sesión borra las dos.
- Las fotos van con su registro: `guardar(..., fotos:, fotosDe:)`. El motor sube el archivo cuando la fila ya está en el servidor.
- Con la app cerrada, `core/avisos/segundo_plano.dart` sincroniza cada hora y cuando vuelve la señal, y avisa. Si la app está viva, se lo pide a ella: nunca sincronizan dos a la vez.
- Los widgets vienen de `package:material_ui/material_ui.dart`, no de `package:flutter/material.dart`.
