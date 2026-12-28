# Material para presentar Tractotag

28 de diciembre de 2026.

[![Ver el video](portada-video.jpg)](tractotag-video.mp4)

| Archivo | Para qué | Tamaño |
| --- | --- | --- |
| [tractotag-video.mp4](tractotag-video.mp4) | Video de 1 min 52 s, horizontal: reuniones, página web, YouTube | 17 MB |
| [tractotag-video-vertical.mp4](tractotag-video-vertical.mp4) | Versión de 38 s, vertical: WhatsApp, estados y redes | 6 MB |
| [tractotag-presentacion.pptx](tractotag-presentacion.pptx) | 31 láminas, editable, con el video adentro | 9 MB |
| [tractotag-presentacion.pdf](tractotag-presentacion.pdf) | La misma, para enviar por correo o WhatsApp. No trae el video | |

Todo lo que se ve es la app de verdad con la flota de la demo. Las empresas, personas, marcas de repuestos y valores son ficticios; la música y los efectos se hicieron para este video y no tienen derechos de terceros.

## La presentación

| Láminas | Parte | Para quién |
| --- | --- | --- |
| 1 a 3 | Resumen y video | Todos |
| 4 a 6 | El problema | Dueño, gerente, jefe de taller |
| 7 a 18 | El producto, función por función | Todos |
| 19 a 23 | Cómo está hecho: arquitectura, datos, seguridad y pruebas | Quien pregunte por lo técnico |
| 24 a 27 | PESV, precio y la cuenta de la varada | Dueño, gerente |
| 28 a 31 | En qué va, piloto, riesgos y cierre | Quien decide |

- **En 10 minutos:** láminas 1 a 3, 8, 11, 14, 26, 27 y 31.
- **En 30 minutos:** todas, menos 19 a 23.
- **Letras:** usa Space Grotesk e Inter. Para verla igual en otro computador, instale las dos desde `apps/mobile/assets/fonts/`. Sin ellas se abre bien, pero con otra letra; el PDF siempre se ve igual.

## El video

No tiene voz: se entiende sin sonido, con los textos en pantalla. Si quiere grabarla, este es el libreto, con el segundo en que empieza cada parte.

| Tiempo | Se ve | Voz sugerida |
| --- | --- | --- |
| 0:00 | Un tractocamión rodando; el kilometraje sube y una llanta se pone roja | Aquí tocaba apretar estas tuercas. Pasaron ciento cuarenta kilómetros. Nadie lo anotó. |
| 0:08 | El logo se arma | Tractotag. El mantenimiento de cada camión, pieza por pieza. |
| 0:12 | La flota | Toda la flota, en una lista. Lo vencido va primero. |
| 0:17 | Vehículo, eje, llanta | El camión es el mapa. Toque el eje, toque la llanta, y ahí está su historia. |
| 0:26 | Requinteo | ¿Cuánto se aprieta? La app lo dice, y avisa si se quedó corto. |
| 0:33 | Cambio de llanta | Sale una, entra otra. Cada una conserva lo que rodó. |
| 0:42 | Sin señal | ¿Sin señal? Igual trabaja. Todo se guarda y sale solo cuando vuelve. |
| 0:52 | Luz del tablero | El conductor avisa, y la app le dice si debe parar. |
| 1:00 | Asignar | El jefe reparte el trabajo con un toque. |
| 1:06 | Repuestos | ¿Qué marca dura más? Compárelo con sus propios datos. |
| 1:14 | Resumen | Sepa en qué se fue el dinero del mes. |
| 1:20 | Papeles, compras y cambios | Papeles, compras y quién cambió qué, en un solo sitio. |
| 1:28 | Reporte | ¿Llegó la auditoría? Aquí está. |
| 1:34 | Los cuatro dibujos | Tractocamiones, camiones y buses, cada uno con su dibujo. |
| 1:39 | Idiomas y tema oscuro | En cinco idiomas. |
| 1:43 | Pregunta y código QR | ¿Cuál de sus camiones pondría primero? |

El código QR lleva a la [descarga de la demo](https://github.com/PepewowPython/tractotag-prototipo/releases/tag/demo).

## Cómo se vuelve a hacer el video

Cuando cambien las pantallas. Necesita Flutter, Node con Playwright, ffmpeg y Python con numpy, scipy y Pillow.

```bash
cd apps/mobile && GRABAR=/tmp/clips flutter test tool/grabar_video.dart   # graba la app, cuadro a cuadro
```

```bash
python3 tools/video/a_jpg.py /tmp/clips /tmp/jpg
node tools/video/hacer.mjs /tmp/jpg /tmp/cuadros              # con --vertical, el corto
python3 tools/video/musica.py /tmp/cuadros/datos.json /tmp/musica.wav
ffmpeg -framerate 30 -i /tmp/cuadros/%05d.jpg -i /tmp/musica.wav -af loudnorm=I=-15:TP=-1.5 -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac -movflags +faststart -shortest tractotag-video.mp4
```

Los textos y los tiempos están en `tools/video/guion.js`. La presentación se edita directamente en PowerPoint.
