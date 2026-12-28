# Documentación de Tractotag

Por dónde empezar, según lo que necesite.

| Si quiere | Lea |
| --- | --- |
| **Mostrar el proyecto** | [Presentación y videos](presentacion/README.md) |
| Probar la app | [Descargar la demo](https://github.com/PepewowPython/tractotag-prototipo/releases/tag/demo) |
| Saber en qué va | [Estado de los requerimientos](estado-de-requerimientos.md) |
| Hacer un piloto | [Plan del piloto](plan-del-piloto.md) |
| Entender cómo está hecho | [Arquitectura](arquitectura.md) · [diagramas](diagramas.md) · [decisiones](registro-de-decisiones-de-arquitectura-adr.md) |
| Hablar con el abogado | [Revisión legal](revision-legal.md) · [textos](legal/) |

## Todo lo que hay

**El producto**

| Documento | Qué responde |
| --- | --- |
| [propuesta.md](propuesta.md) | Cuál fue la idea original |
| [matriz-de-requerimientos.md](matriz-de-requerimientos.md) | Qué se pidió, qué puede hacer cada rol y qué reglas se cumplen |
| [estado-de-requerimientos.md](estado-de-requerimientos.md) | Qué está hecho, qué falta y qué prueba lo comprueba |
| [identidad-visual.md](identidad-visual.md) | Logo, colores, letras, voz y reglas de las pantallas |
| [repuestos-y-modelos.md](repuestos-y-modelos.md) | Modelos, torques, motores, luces y repuestos, con sus fuentes |

**La técnica**

| Documento | Qué responde |
| --- | --- |
| [arquitectura.md](arquitectura.md) | Cómo está hecho y qué falta para producción |
| [modelo-de-datos.md](modelo-de-datos.md) | Tablas, reglas y cómo cambiar el esquema |
| [diagrama-entidad-relacion.md](diagrama-entidad-relacion.md) | Todas las tablas con sus campos. Se genera con `make diagrama-er` |
| [diagramas.md](diagramas.md) | Casos de uso, clases, secuencias, actividad, estados y despliegue |
| [sincronizacion.md](sincronizacion.md) | Qué viaja entre el celular y el servidor |
| [registro-de-decisiones-de-arquitectura-adr.md](registro-de-decisiones-de-arquitectura-adr.md) | Por qué se decidió así |
| [pentest.md](pentest.md) | Qué se atacó y cómo respondió |
| [s0.md](s0.md) | Mediciones y lecciones del prototipo |

**El negocio**

| Documento | Qué responde |
| --- | --- |
| [presentacion/](presentacion/README.md) | Presentación, video y versión para WhatsApp |
| [kit-de-validacion-comercial.md](kit-de-validacion-comercial.md) | Preguntas para entrevistar y carta de intención |
| [plan-del-piloto.md](plan-del-piloto.md) | Cuatro semanas, cinco criterios y cómo se miden |
| [ejemplo-de-reporte.pdf](ejemplo-de-reporte.pdf), [.xlsx](ejemplo-de-reporte.xlsx) | El reporte de un vehículo ficticio |
| [plantilla-de-flota.xlsx](plantilla-de-flota.xlsx) | El Excel para cargar una flota |

**Lo legal** (borradores, falta un abogado)

| Documento | Qué responde |
| --- | --- |
| [revision-legal.md](revision-legal.md) | Qué está confirmado, qué no y qué preguntar |
| [legal/politica-de-datos.md](legal/politica-de-datos.md), [terminos-de-uso.md](legal/terminos-de-uso.md) | Lo que acepta cada persona. Se generan desde `legal/` |
| [legal/contrato-de-encargo.md](legal/contrato-de-encargo.md) | Entre Tractotag y la empresa cliente |
| [legal/autorizacion-de-empleados.md](legal/autorizacion-de-empleados.md) | La que la empresa pide a su gente |
| [legal/manual-de-datos-personales.md](legal/manual-de-datos-personales.md) | Cómo se manejan los datos por dentro |
