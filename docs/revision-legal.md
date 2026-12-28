# Tractotag — Revisión legal

28 de diciembre de 2026. Compara lo que hace la app con las normas colombianas y las reglas de Google Play. **No es asesoría legal**: sirve para llegar al abogado con el trabajo adelantado.

## Conclusión

Se puede mostrar con datos ficticios. **No se deben cargar datos de personas reales ni cobrar** hasta cerrar lo que está en "Falta". El servidor ayuda a cumplirlo: en producción no abre el registro mientras los textos sean un borrador.

## Documentos

| Documento | Quién lo acepta | Dónde |
| --- | --- | --- |
| [Política de datos](legal/politica-de-datos.md) | Todos, al entrar. Si cambia, la app la vuelve a pedir | App y página `/privacidad` |
| [Términos de uso](legal/terminos-de-uso.md) | Quien crea la cuenta | App y página `/terminos` |
| [Contrato de encargo](legal/contrato-de-encargo.md) | Cada empresa cliente | Se firma aparte |
| [Autorización de empleados](legal/autorizacion-de-empleados.md) | Conductores y técnicos, ante su empresa | La guarda la empresa |
| [Manual interno](legal/manual-de-datos-personales.md) | Quien opere Tractotag | Este repositorio |

La política y los términos salen de `legal/`. Los datos que faltan se escriben una sola vez en `legal/datos.json` y `python3 tools/gen_legal.py` los lleva a la app, las páginas y los documentos.

## Falta

| Qué | Quién |
| --- | --- |
| Razón social, NIT, dirección, correo y teléfono | Dueño |
| País de los servidores y cuántos días duran las copias de seguridad | Dueño, con el abogado |
| Revisar los cinco documentos y poner `revisado_por_abogado` en `true` | Abogado |
| Tope de responsabilidad en los términos y en el contrato | Abogado |
| IVA, facturación electrónica y cuánto se guardan las facturas | Contador |
| Nombrar a la persona encargada de datos personales | Dueño |
| Publicar el servidor, para que las páginas `/privacidad`, `/terminos` y `/borrar-cuenta` tengan dirección | Dueño |

## Lo que ya cumple la app

| Tema | Cómo |
| --- | --- |
| Autorización previa, informada y con prueba | Se lee antes de aceptar, la casilla empieza vacía y el servidor guarda la versión y la fecha |
| Cambios en la política | Avisa a quien ya había entrado y le pide aceptarla, sin impedirle trabajar |
| Conocer y llevarse los datos | El administrador descarga todo en Excel, también con un pago atrasado |
| Corregir | El administrador, en Usuarios |
| Borrar | Cada quien su cuenta; el administrador, los datos de quien ya no puede entrar. Los trabajos quedan sin nombre |
| Pedir lo mínimo | Sin ubicación, contactos ni datos bancarios. A las fotos se les quita la ubicación |
| Seguridad | Base cifrada en el celular, contraseñas con Argon2id, empresas separadas ([pentest](pentest.md)) |
| Licencias | Perfil, Versión y licencias |

## Preguntas para el abogado

**Datos personales**

1. ¿Es correcto que Tractotag sea encargado de los datos de los empleados del cliente y responsable en las cuentas personales?
2. ¿Basta quitar el nombre y conservar los trabajos, o la empresa debe guardar algo más por el plan de seguridad vial? No encontramos un plazo en la Resolución 40595 de 2022.
3. ¿El contrato de encargo alcanza para tener servidores y correo en Estados Unidos, sin otro permiso?
4. ¿Cómo y ante quién se reporta un incidente si no hay obligación de inscribirse en el Registro Nacional de Bases de Datos?
5. Al borrar una cuenta se borra también la prueba de que aceptó. ¿Hay que conservarla?
6. ¿Un promedio de 5 empresas y 30 repuestos es anónimo? ¿La duración de los repuestos puede ser secreto empresarial? ¿Publicar la de una marca expone a reclamos?
7. ¿Conviene adelantarse al proyecto de ley estatutaria 282 de 2026, que cambia la Ley 1581? No encontramos que se haya aprobado.

**Contrato y consumidor**

8. ¿Quien maneja su propio camión es consumidor? La ley excluye lo ligado intrínsecamente a la actividad económica. Por prudencia los términos le reconocen el retracto.
9. ¿La prueba gratis de 30 días cambia desde cuándo corre el retracto?
10. ¿Qué tope de responsabilidad sirve, sobre todo si hay un accidente con una tarea que la app mostraba al día o con un torque que la app sugirió?
11. ¿Basta aceptar los términos con una casilla? ¿Qué más hay que mostrar antes de contratar por la app?
12. ¿Conviene la cláusula de no usar los registros como única prueba para sancionar?

**Otros**

13. ¿El nombre Tractotag está libre como marca? No se ha consultado.
14. ¿Se pueden nombrar marcas de camiones y repuestos como referencia de compatibilidad?
15. Revisar la carta de intención del [kit de validación](kit-de-validacion-comercial.md).

## Qué tan seguros estamos de cada norma

No se pudieron abrir las normas completas desde este ambiente. Lo de la primera tabla salió en el texto que mostró el buscador; lo de la segunda, no.

| Punto | Fuente |
| --- | --- |
| Si cambian el responsable o las finalidades, se comunica antes; si cambia la finalidad, se pide otra autorización | [Decreto 1377 de 2013](https://www.funcionpublica.gov.co/eva/gestornormativo/norma.php?i=53646), artículo 5 |
| Con un contrato de transmisión no hace falta informar al titular ni pedirle permiso para enviar los datos a un encargado | [Decreto 1377 de 2013](https://www.funcionpublica.gov.co/eva/gestornormativo/norma.php?i=53646), artículos 24 y 25 |
| Estados Unidos está en la lista de países con nivel adecuado. Falta confirmar que la lista siga igual | [Circular 008 de 2017](https://cancilleria.gov.co/sites/default/files/Normograma/docs/circular_superindustria_0008_2017.htm) |
| Un incidente se reporta en 15 días hábiles | [Instructivo de la SIC](https://sigi.sic.gov.co/SIGI/files/mod_documentos/documentos/PD01-I01/versiones//PD01-I01_V2_copia_no_controlada.pdf) |
| Retracto: 5 días hábiles; en servicios, desde que se contrata | [Artículo 47, Ley 1480 de 2011](https://leyes.co/el_estatuto_del_consumidor/47.htm) |
| La devolución por retracto es en máximo 15 días calendario | [Sentencia C-192 de 2026](https://www.corteconstitucional.gov.co/relatoria/2026/C-192-26.htm) |
| Qué es un consumidor | [Ley 1480 de 2011](https://cancilleria.gov.co/sites/default/files/Normograma/docs/ley_1480_2011.htm), artículo 5 |
| Horarios para cobrar | [Ley 2300 de 2023](https://www.funcionpublica.gov.co/eva/gestornormativo/norma.php?i=213990), artículo 3 |
| La política de privacidad va en una página pública, que no sea PDF, y dentro de la app; con contacto, seguridad, conservación y borrado | [Google Play](https://support.google.com/googleplay/android-developer/answer/10144311) |

| Por confirmar en el texto oficial | Norma |
| --- | --- |
| Qué debe informar quien vende por medios electrónicos, incluido el enlace a la SIC | Ley 1480 de 2011, artículo 50, cambiado por la Ley 2439 de 2024 |
| Casos en que se reversa un pago | Ley 1480 de 2011, artículo 51 |
| Qué cláusulas son abusivas al limitar la responsabilidad | Ley 1480 de 2011, artículos 42 y 43 |
| Contenido mínimo de la política y formas de autorizar | Decreto 1377 de 2013, artículos 7 y 13 |
| Validez de aceptar con una casilla | Ley 527 de 1999 |
| Quién debe inscribir sus bases de datos | Decreto 1074 de 2015: sociedades con activos de más de 100.000 UVT |

## Google Play

| Regla | Estado |
| --- | --- |
| Apuntar a Android 16 (API 36) | Cumple |
| Política en una página pública y dentro de la app | Hecho; la página necesita el servidor publicado |
| Borrar la cuenta desde la app y desde una página | Hecho (ADR 026); igual |
| Declarar los datos en "Seguridad de los datos" | Falta: se llena con la política |
| Firma propia | Falta la de la app definitiva; la demo ya la tiene |
| Prueba cerrada con 12 personas durante 14 días | Falta la cuenta |
