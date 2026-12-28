# Tractotag — Manual interno de datos personales

> **Borrador sin revisar por un abogado.** Es la guía de trabajo para quien opere Tractotag.

**Encargado de datos personales:** [nombre], [correo]. Responde las solicitudes, lleva el registro y decide qué hacer en un incidente.

## Consultas y reclamos

1. **Anotar** la solicitud el día que llega, en el registro de abajo.
2. **Ver de quién son los datos.** Si la persona trabaja para una empresa cliente, pasarle la solicitud a esa empresa en 2 días hábiles y contárselo a la persona. Si la cuenta es personal o es de quien contrató, responde Tractotag.
3. **Comprobar la identidad** sin pedir más de lo necesario. Basta que escriba desde el correo registrado o que confirme su documento.
4. **Si falta información**, pedirla dentro de los 5 días hábiles siguientes.
5. **Responder** dentro del plazo y guardar la respuesta.

| Tipo | Plazo | Prórroga, explicando la demora |
| --- | --- | --- |
| Consulta: qué datos tienen, para qué se usan, prueba de la autorización | 10 días hábiles | 5 días hábiles más |
| Reclamo: corregir, actualizar, borrar o revocar | 15 días hábiles | 8 días hábiles más |

| Le piden | Cómo se hace |
| --- | --- |
| Ver sus datos | Quien administra la cuenta: Perfil, Descargar los datos |
| Corregirlos | El administrador, en Perfil, Usuarios |
| Borrar los propios | La persona: Perfil, Borrar mi cuenta, o la página `/borrar-cuenta` |
| Borrar los de alguien que ya no puede entrar | El administrador: Perfil, Usuarios, Borrar sus datos |
| Prueba de la autorización | Está en la hoja Personas de la descarga: qué versión de la política aceptó y cuándo. El texto de cada versión está en el historial de `legal/` en Git |

| Fecha | Quién | Qué pidió | De quién son los datos | Vence | Respuesta y fecha |
| --- | --- | --- | --- | --- | --- |
|  |  |  |  |  |  |

## Incidentes

Un incidente es cualquier pérdida, robo, daño o acceso no autorizado a datos personales: una contraseña filtrada, un servidor expuesto, una copia perdida, una empresa que ve datos de otra.

1. **Contener** el mismo día: cerrar sesiones, cambiar claves, apagar lo expuesto. No borrar registros del servidor: son la evidencia.
2. **Anotar** qué pasó, cuándo se supo, qué datos y cuántas personas afecta.
3. **Avisar a las empresas afectadas** en máximo 2 días hábiles. A quien tiene cuenta personal se le avisa directamente.
4. **Reportar a la Superintendencia de Industria y Comercio** dentro de los 15 días hábiles siguientes a detectarlo. El abogado confirma si aplica y por qué canal cuando no se está obligado a inscribirse en el Registro Nacional de Bases de Datos.
5. **Corregir la causa** y dejarla escrita en `docs/pentest.md` o en una decisión de arquitectura.

## Cuánto se conserva cada cosa

| Dato | Mientras | Después |
| --- | --- | --- |
| Cuenta, flota, trabajos y fotos | Exista la cuenta | Se borra de inmediato al borrar la cuenta |
| Nombre y contacto de una persona | Tenga acceso o no se pida borrarlos | Sus trabajos quedan sin nombre |
| Copias de seguridad | [Número] días | Se vencen solas. **Al restaurar una, repetir los borrados** que salen en el registro del servidor como `Borrado:` |
| Descarga en Excel | Hasta la siguiente descarga o el borrado de una persona | Se reemplaza o se elimina |
| Códigos por correo | 15 minutos de validez | Se borran al pedir otro código, pasado un día |
| Autorizaciones y versión aceptada | Exista la cuenta | Se van con ella. [El abogado define si hay que guardar la prueba más tiempo] |
| Facturas y pagos | En la contabilidad, fuera de la app | 10 años es la lectura más común de las normas contables: lo confirma el contador. La app borra los pagos al borrar la cuenta, así que **la factura debe estar en la contabilidad** |

## Cobros y mensajes

Los recordatorios de pago se envían de lunes a viernes de 7 a. m. a 7 p. m. y los sábados de 8 a. m. a 3 p. m., nunca domingos ni festivos (Ley 2300 de 2023). No se envía publicidad sin permiso.

## Cada año

- Revisar quién tiene acceso a los servidores y quitar a quien ya no lo necesita.
- Restaurar una copia de seguridad para comprobar que sirve.
- Leer la política y los términos frente a lo que hace la app. Si cambian, editar `legal/` y correr `python3 tools/gen_legal.py`: la app pide aceptar la política nueva.
