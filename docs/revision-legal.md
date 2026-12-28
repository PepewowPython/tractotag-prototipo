# Tractotag — Revisión legal previa

22 de diciembre de 2026. Compara lo que la app hace con la Ley 1581 de 2012 y las reglas de Google Play. **No es asesoría legal**: sirve para llegar al abogado con el trabajo adelantado.

## Conclusión

Se puede mostrar con datos ficticios. **No se deben cargar datos de personas reales** hasta cerrar los puntos marcados como bloqueantes.

## Corregido en el código

| Problema | Norma | Qué se hizo |
| --- | --- | --- |
| Se exigía aceptar la política sin mostrarla | Artículos 9 y 12: la autorización debe ser previa e informada | Se lee antes de entrar y desde Perfil |
| Solo se guardaba la fecha de aceptación, no qué texto se aceptó | Artículo 12, parágrafo: conservar prueba de lo informado | `usuarios.politica_version`; las aceptaciones anteriores quedan en la bitácora |
| El borrador dejaba sin confirmar el plazo de los reclamos | Artículo 15 | 15 días hábiles, y 8 más si se explica la demora |
| Faltaba el aviso de licencia de SQLCipher | Su licencia lo exige al distribuir la app | Está en Perfil, Versión y licencias |

## Bloqueante antes del primer cliente

| Punto | Quién |
| --- | --- |
| Identificar al responsable: razón social, NIT, dirección, correo y teléfono (artículo 12, literal d). Hoy dice "por definir" | Dueño |
| Revisar la política, los términos y el contrato de encargo con cada empresa cliente | Abogado |
| Elegir el país de los servidores. El artículo 26 prohíbe transferir a países sin nivel adecuado de protección, con excepciones | Abogado y dueño |
| El servicio de correo (Resend, CAM-12) guarda en Estados Unidos el correo de la persona y el mensaje. Decirlo en la política de la app y confirmar el sustento para enviarlo allá | Abogado |
| Definir cuánto se conservan los datos después de terminar el contrato | Abogado |
| **Suprimir los datos de una persona.** Cada quien ya puede borrar su cuenta: se quitan sus datos y se conservan sus trabajos sin nombre (ADR 026). Confirmar que basta, cuánto duran las copias de seguridad y si la empresa debe conservar algo por el PESV. Falta que el administrador pueda suprimir los datos de quien ya no puede entrar | Abogado, luego código |
| Manual interno para atender consultas y reclamos (artículo 18, literal f) | Dueño |

## Datos de desgaste (RF-29)

La app guarda cuánto dura cada repuesto y el administrador puede autorizar promedios. Está apagado para todas las empresas y no se vende nada. Antes de vender el primero:

- El contrato con cada empresa debe decir qué se comparte, para qué y cómo se retira. La política actual no lo menciona.
- Preguntar si un promedio de 5 empresas y 30 repuestos basta para considerarlo anónimo, y si la duración de los repuestos puede ser secreto empresarial del cliente.
- Preguntar si publicar cuánto dura una marca expone a reclamos del fabricante.


## El borrador promete cosas que hoy no existen

`docs/borrador-de-politica-de-datos-y-terminos-de-uso.md` no se debe firmar mientras falten:

- Copias de seguridad diarias y tráfico cifrado: llegan con el despliegue.
- Exportar todos los datos de la empresa "en cualquier momento": solo existe el reporte por vehículo.
- Disponibilidad de 99,5%: nadie la mide.

## Google Play

| Regla | Estado |
| --- | --- |
| Apuntar a Android 16 (API 36), obligatorio desde el 31 de agosto de 2026 | Cumple |
| Política de privacidad en una página web pública y dentro de la app | Falta la página web |
| Borrado de cuenta desde la app y desde una página web, si la app permite crear cuentas. Aplica: el plan individual y el registro de empresas crean cuentas desde la app | Hecho (ADR 026); la página necesita el servidor publicado |
| Firma propia. Hoy se usa la de prueba | Falta |
| Prueba cerrada con 12 personas durante 14 días para cuentas personales creadas después del 13 de noviembre de 2023 | Falta la cuenta |

## Sin riesgo encontrado

- **Permisos de Android:** solo internet, estado de la red y notificaciones. No pide ubicación ni contactos.
- **Ubicación en fotos:** se quita antes de enviarlas.
- **Copia en el celular:** cifrada, fuera de las copias de seguridad de Android y borrada al cerrar sesión.
- **Licencias de la API:** permisivas. `buffers`, que no declaraba licencia, salió al actualizar las dependencias el 24 de diciembre; las licencias de las versiones nuevas no se han vuelto a revisar.

## Para preguntar al abogado, además de lo que ya está en el borrador

- La inscripción en el Registro Nacional de Bases de Datos aplica a sociedades con activos de más de 100.000 UVT, según el Decreto 1074 de 2015. ¿Las empresas cliente deben inscribir la suya?
- Hay un proyecto de ley estatutaria en la Cámara (282 de 2026) que cambia la Ley 1581. ¿Qué convendría prever?
- En el plan individual no hay empresa cliente: ¿Tractotag es el responsable directo? ¿Cambian los términos por ser un consumidor?
- ¿El nombre Tractotag está libre como marca? No se ha consultado en la Superintendencia de Industria y Comercio.

## Fuentes

- [Ley 1581 de 2012](https://www.alcaldiabogota.gov.co/sisjur/normas/Norma1.jsp?i=49981)
- [Decreto 1074 de 2015 y su modificación sobre el registro](https://www.funcionpublica.gov.co/eva/gestornormativo/norma_pdf.php?i=85039)
- [Proyecto de Ley Estatutaria 282 de 2026](https://vlex.com.co/vid/proyecto-ley-estatutaria-numero-1134555141)
- [Google Play: nivel de API](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Google Play: borrado de cuentas](https://support.google.com/googleplay/android-developer/answer/13327111)
- [Google Play: prueba cerrada](https://support.google.com/googleplay/android-developer/answer/14151465)
