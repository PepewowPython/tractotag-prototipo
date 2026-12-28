# Tractotag — Manual de identidad visual (v1.2)

28 de diciembre de 2026. Se agregaron la presentación y el video.

Reglas para la app, los documentos y el material comercial. La muestra está en `diseno/identidad.html` y se abre en el navegador. Las pantallas de la app están en `diseno/capturas/`. Las 14 de `diseno/index.html` son la primera versión: sirven para saber qué datos lleva cada una, pero su aspecto ya no vale. En Flutter, estos valores ya están en `apps/mobile/lib/app/theme.dart`.

## Nombre

Se escribe **Tractotag**, con una sola mayúscula. No "TractoTag" ni "TRACTOTAG".

## Logo

El símbolo es un eje visto desde arriba, igual que en el diagrama de la app. Cuatro llantas y el chasis forman una **T**. La llanta de la izquierda tiene otro color y un ojal, como una etiqueta: es la pieza marcada, lo que la app hace con cada parte del camión.

| Archivo en `diseno/logo/` | Cuándo se usa |
| --- | --- |
| `logo.svg` | Primera opción, sobre fondo claro |
| `logo-negativo.svg` | Sobre `tinta` o un fondo oscuro |
| `logo-una-tinta.svg` | Sellos, facturas, bordados, fotocopias |
| `simbolo.svg`, `simbolo-negativo.svg`, `simbolo-una-tinta.svg` | Donde el nombre ya aparece cerca, o no cabe |
| `icono-app.svg` | Ícono de la app y de la tienda |
| `icono-app-frente.svg`, `icono-app-monocromo.svg` | Capas del ícono adaptable de Android; el fondo es `tinta` |

- **Espacio libre:** a cada lado, el ancho del chasis (la pieza central).
- **Tamaño mínimo:** logo completo, 96 px o 25 mm de ancho; símbolo, 20 px o 6 mm.
- **No se permite:** cambiar los colores, poner la llanta marcada en verde, amarillo o rojo (son estados), girarlo, estirarlo, agregar sombra o ponerlo sobre una foto sin fondo liso.

Los archivos salen de `python3 tools/generar_logo.py`. El nombre está dibujado, no escrito con una fuente. Antes de registrar la marca hay que buscar antecedentes en la SIC.

## Principios

1. **El color informa, no decora.** Verde, amarillo y rojo se reservan para el estado de mantenimiento.
2. **Se lee al sol y se toca con guantes** (RNF-04): contraste AA y botones de 48 px o más.
3. **El estado nunca va solo en color.** Siempre lleva texto o ícono, para quien no distingue rojo y verde.
4. **El camión es el mapa.** Como en las apps de transporte, lo que se mira llena la pantalla y un panel que se desliza muestra lo que se tocó.
5. **Una acción principal por pantalla**, en negro, a lo ancho. Lo secundario va en gris.
6. **Listas, no tarjetas.** Las filas van de borde a borde y las separa una línea. Un fondo de color significa que algo está pendiente.

## Color

### Neutros y marca

| Nombre | Valor | Uso | Contraste |
| --- | --- | --- | --- |
| `tinta` | `#1B1F1D` | Texto principal y fondo del botón principal | 16,7:1 con blanco |
| `tintaSuave` | `#3A423E` | Texto de botones secundarios, leyendas | |
| `textoSecundario` | `#56605B` | Datos de apoyo, íconos | 6,0:1 sobre `fondo` |
| `fondo` | `#F4F5F2` | Fondo del diagrama y de las piezas al día | |
| `superficie` | `#FFFFFF` | Fondo de pantalla, panel y campos | |
| `borde` | `#D7DBD8` | Línea entre filas | Decorativo |
| `bordeCampo` | `#7A837D` | Borde de campos y botones secundarios | 3,9:1 con blanco |
| `seleccion` | `#E3E6E3` | Botón secundario, filtro sin elegir | |
| `lineaDibujo` | `#B4BBB6` | Chasis y contornos del diagrama | Decorativo |
| `marca` | `#1F4FD1` | Llanta marcada del logo, enlaces, eje y pieza elegidos en el diagrama | 6,8:1 con blanco |
| `marcaClara` | `#8FB0FF` | Llanta marcada sobre fondo oscuro | 7,8:1 sobre `tinta` |

### Tema oscuro (RF-48)

El claro es el normal, porque se lee mejor al sol. Cada nombre tiene su valor en los dos temas y las pantallas solo usan el nombre.

| Nombre | Oscuro | | Nombre | Oscuro |
| --- | --- | --- | --- | --- |
| `tinta` | `#F1F3F1` | | `borde` | `#363D39` |
| `sobreTinta` (blanco en el claro) | `#1B1F1D` | | `bordeCampo` | `#8A948E` |
| `tintaSuave` | `#C9D0CC` | | `seleccion` | `#2D332F` |
| `textoSecundario` | `#AAB4AE` | | `lineaDibujo` | `#59625D` |
| `fondo` | `#1F2421` | | `marca` | `#8FB0FF` |
| `superficie` | `#161917` | | `error` | `#FFB4A2` |

| Estado | Fondo | Texto | Borde |
| --- | --- | --- | --- |
| Al día | `#1B3523` | `#9BDCAE` | El mismo |
| Próxima | `#3D3010` | `#F5D27A` | El mismo |
| Vencida | `#46211A` | `#FFB4A2` | El mismo |

El encabezado del ingreso es oscuro en los dos temas (`noche`, `#1B1F1D`), y lleva el logo en negativo. En el diagrama oscuro las llantas al día son claras con el labrado verde. `ajustes_test.dart` revisa el contraste AA de los dos temas.

### Estado de mantenimiento (RN-06)

| Estado | Fondo | Texto | Borde | Punto | Se escribe |
| --- | --- | --- | --- | --- | --- |
| Al día | `#E6F4EA` | `#1F5C30` | `#2F7D43` | `#2F7D43` | "Al día" |
| Próxima | `#FFF4CC` | `#7A4F0A` | `#B7791F` | `#B7791F` | "Próxima" |
| Vencida | `#FDE2DD` | `#9A3412` | `#C2410C` | `#C2410C` | "Vencida" |

Los textos sobre su fondo van de 6,0:1 a 7,0:1. En la API y la base, estos estados se llaman `verde`, `amarillo` y `rojo`.

Cada estado lleva su ícono: visto bueno, reloj y triángulo. En el diagrama, donde no cabe texto, la pieza próxima lleva un círculo y la vencida un signo de admiración. Las llantas al día son negras con el labrado verde, como en el logo; las demás piezas al día van apenas teñidas. Así lo pendiente es lo único lleno de color.

El aviso "Sin señal" usa los colores de *Próxima*: no es un error, el registro queda guardado.

## Tipografía

| Uso | Fuente | Tamaño y peso |
| --- | --- | --- |
| Título de pantalla y placa del vehículo abierto | Space Grotesk | 26–34, 700 |
| Dato que se está escribiendo | Space Grotesk | 30, 700 |
| Placa y cifras destacadas | Space Grotesk | 18–24, 700 |
| Botón principal | Inter | 16, 600 |
| Texto y campos | Inter | 14–16, 400 |
| Apoyo y etiquetas | Inter | 12–13, 400 o 600 |
| Códigos de posición | Monoespaciada del sistema | 14 |

Nada por debajo de 12. En Configuración la persona puede agrandar todo 1,15 o 1,3 veces, sobre el tamaño de su celular. Las dos fuentes tienen licencia libre (SIL OFL) y **van incluidas en el APK**: la app no puede depender de descargarlas.

## Espacio, forma y tamaño

- Separaciones: 4, 8, 12, 16 y 20 px. Margen lateral de pantalla: 20.
- Esquinas: 12 en campos y botones, 14 en tarjetas y botón principal, 16 en zonas grandes, redondo completo en etiquetas.
- Altura: 56 el botón principal, 48 como mínimo para todo lo que se toca.
- Sin sombra, salvo lo que flota sobre el diagrama: el panel, volver y el selector de tracto o remolque.
- Íconos de línea, trazo 2, 18 a 26 px. Si el ícono va sin texto, lleva etiqueta para lectores de pantalla.

## Voz y formatos

- Español de Colombia, trato de usted y palabras del taller: "requinteo", "labrado", "remolque".
- Primero qué pasa y luego qué hacer: "Requinteo de tuercas · vencido hace 40 km".
- Los mensajes sin señal tranquilizan: "Se guarda en el celular y se envía después".
- Kilometraje con punto de miles (`152.140 km`, o `94.535 mi` si la persona eligió millas), dinero en pesos (`$ 850.000`), placa con espacio (`TTA 001`) aunque se guarde sin él.
- Los botones dicen lo que hacen: "Guardar requinteo", "Asignar técnico". No "Aceptar" ni "Enviar".
- Títulos y etiquetas en minúscula normal, sin mayúsculas sostenidas.

## Presentación y video

Están en `docs/presentacion/`.

- **Fondos:** `noche` para abrir, separar partes y cerrar; claro para el contenido. Solo se enseña la app real, dentro de un celular con marco `tinta`, sin sombra.
- **Gráficas:** en `tinta` y, si hay dos series, `marca`. Verde, amarillo y rojo siguen reservados para el estado.
- **Títulos:** dicen la idea, no el tema: "La app dice cuánto apretar", no "Módulo de torque". Space Grotesk 700, a la izquierda.
- **Movimiento:** los textos y pantallas suben desde abajo, llegan rápido y frenan. El toque es un círculo `marca`.
- **Siempre:** datos ficticios, y ninguna cifra que no se pueda respaldar.

## Pantallas

| Pantalla | Rol | De dónde salen los datos |
| --- | --- | --- |
| Iniciar sesión | Todos | `POST /auth/login`, `POST /auth/politica` |
| Flota, Diagrama, Piezas de un eje, Ficha de posición | Técnico, jefe, administrador | Base local; posiciones de `configuraciones` y color de `tareas_programadas` |
| Registrar trabajo, Cambiar pieza | Técnico, jefe | Cola local: `intervenciones`, `instalaciones`, `fotos` |
| Mis tareas | Técnico | Base local: tareas con `asignada_a` igual al usuario |
| Historial | Técnico, jefe, administrador | Base local y, para más de 12 meses, `/vehiculos/{id}/historial` |
| Descargar PDF | Jefe, administrador | `POST /reportes/vehiculo/{id}`. Se oculta al técnico |
| Mi vehículo, Novedad | Conductor (la novedad, todos menos el administrador) | Base local y cola: `lecturas_km`, `novedades`, `fotos` |
| Tareas (vencimientos) | Jefe, administrador | Base local; asignar, solo el jefe, por la cola |
| Configuración: idioma, tema, letra y distancia | Todos | Solo el celular |
| Recuperar la contraseña | Todos, sin sesión | `POST /auth/codigo`, `POST /auth/recuperar` |
| Perfil, Por enviar | Todos | Cola local, `/auth/clave`, `/auth/logout` |

### Reglas de interacción

1. **El diagrama se toca por eje, no por pieza.** Una llanta mide unos 25 px en pantalla y no se acierta con guantes. Tocar la franja del eje (48 px o más) abre sus piezas en botones de 72 px. Tocar fuera de los ejes abre el motor, la cabina y el chasis.
2. **Guardar nunca espera a la red.** El registro queda en el celular y la pantalla lo confirma.
3. **Un registro rechazado no se pierde.** Aparece en "Por enviar", con el motivo y el botón "Corregir".
4. **Cerrar sesión avisa** si hay registros sin enviar, y no los borra.
5. **La política de datos se acepta a mano:** la casilla nunca viene marcada.
6. **Pantalla vacía:** dice qué hacer. "No tiene tareas asignadas. El jefe de taller se las asigna."
7. **Carga inicial:** muestra el avance y permite salir. Con un 410 se repite sola, sin mensaje de error.
