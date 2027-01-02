import { BadRequestException, Body, Controller, Get, HttpCode, Ip, Post } from '@nestjs/common';
import { esObjeto, texto, uuid } from '../comun/validar';
import { AuthService } from './auth.service';
import { claveNueva, correo } from '../comun/validar';
import { documento, nit } from '../comun/identificacion';
import { IDIOMAS, Idioma } from '../correo/textos';
import { DbService } from '../db/db.service';
import { ParaExterno, Publico, Sesion, SesionActual } from './sesion';

function codigo(v: unknown): string {
  const c = typeof v === 'string' ? v.replace(/\s/g, '') : '';
  if (!/^\d{6}$/.test(c)) throw new BadRequestException('Escriba los 6 números del código que llegó a su correo');
  return c;
}

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService, private readonly db: DbService) {}

  @Publico()
  @Post('login')
  @HttpCode(200)
  login(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    const dispositivo = b.dispositivo_id === undefined ? null : uuid(b.dispositivo_id, 'dispositivo_id');
    // La clave no se recorta: los espacios son parte de ella.
    if (typeof b.clave !== 'string' || b.clave.length === 0 || b.clave.length > 200) {
      throw new BadRequestException('clave es obligatoria (máximo 200 caracteres)');
    }
    return this.auth.login(texto(b.usuario, 'usuario'), b.clave, dispositivo, ip);
  }

  // Entra quien ya tiene usuario: Google confirma el correo, pero no decide la empresa ni crea cuentas.
  @Publico()
  @Post('google')
  @HttpCode(200)
  google(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    const dispositivo = b.dispositivo_id === undefined ? null : uuid(b.dispositivo_id, 'dispositivo_id');
    return this.auth.loginGoogle(texto(b.id_token, 'id_token', 4000), dispositivo, ip);
  }

  // Crea la cuenta de quien maneja su propio camión y la deja abierta.
  @Publico()
  @Post('google/registro')
  @HttpCode(201)
  registro(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    const dispositivo = b.dispositivo_id === undefined ? null : uuid(b.dispositivo_id, 'dispositivo_id');
    return this.auth.registrarConGoogle(texto(b.id_token, 'id_token', 4000), documento(b.documento), dispositivo, ip);
  }

  // RF-40: crea una cuenta y la deja abierta. Con NIT es de una empresa y su primer administrador; con documento, de una persona.
  @Publico()
  @Post('registro')
  @HttpCode(201)
  registroConClave(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    if ((b.nit === undefined) === (b.documento === undefined)) {
      throw new BadRequestException('Envíe el NIT de la empresa o el documento de la persona, uno de los dos');
    }
    const datos = {
      ...(b.nit === undefined ? { documento: documento(b.documento) } : { empresa: texto(b.empresa, 'empresa', 120), nit: nit(b.nit) }),
      nombre: texto(b.nombre, 'nombre', 120),
      correo: correo(b.correo),
      clave: claveNueva(b.clave, 'clave'),
    };
    const dispositivo = b.dispositivo_id === undefined ? null : uuid(b.dispositivo_id, 'dispositivo_id');
    return this.auth.registrarConClave(datos, b.codigo === undefined ? null : codigo(b.codigo), dispositivo, ip);
  }

  // Envía un código al correo (RF-46, RF-47). Responde igual exista o no la cuenta.
  @Publico()
  @Post('codigo')
  @HttpCode(202)
  async pedirCodigo(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    if (b.motivo !== 'clave' && b.motivo !== 'registro') throw new BadRequestException('motivo debe ser clave o registro');
    const idioma = IDIOMAS.includes(b.idioma as Idioma) ? (b.idioma as Idioma) : 'es';
    await this.auth.pedirCodigo(correo(b.correo), b.motivo, idioma, ip);
  }

  // Pone una contraseña nueva con el código y cierra todas las sesiones de esa persona.
  @Publico()
  @Post('recuperar')
  @HttpCode(204)
  async recuperar(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    await this.auth.recuperar(correo(b.correo), codigo(b.codigo), claveNueva(b.nueva, 'nueva'), ip);
  }

  // CAM-30: el mecánico externo entra con el código que le mandó quien lo llamó. Sin dispositivo no: la sesión es de ese celular.
  @Publico()
  @Post('externo')
  @HttpCode(200)
  externo(@Body() body: unknown, @Ip() ip: string) {
    const b = esObjeto(body) ? body : {};
    const c = typeof b.codigo === 'string' ? b.codigo.replace(/[\s-]/g, '').toUpperCase() : '';
    if (!/^[A-Z0-9]{8}$/.test(c)) throw new BadRequestException('Escriba las 8 letras y números del código de su trabajo');
    return this.auth.activarExterno(c, uuid(b.dispositivo_id, 'dispositivo_id'), ip);
  }

  @Publico()
  @Post('refresh')
  @HttpCode(200)
  refresh(@Body() body: unknown) {
    const b = esObjeto(body) ? body : {};
    return this.auth.renovar(texto(b.refresh_token, 'refresh_token', 4000));
  }

  // Cierra la sesión de este celular: su refresh token deja de servir.
  @ParaExterno()
  @Post('logout')
  @HttpCode(204)
  async logout(@SesionActual() sesion: Sesion) {
    await this.auth.cerrar(sesion);
  }

  // Cambia la clave propia y cierra todas las sesiones, también la de este celular.
  @Post('clave')
  @HttpCode(204)
  async clave(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    const b = esObjeto(body) ? body : {};
    if (typeof b.actual !== 'string' || b.actual.length > 200) throw new BadRequestException('actual es obligatoria');
    await this.auth.cambiarClave(sesion, b.actual, claveNueva(b.nueva, 'nueva'));
  }

  // RF-42: qué se borraría, para mostrarlo antes de confirmar.
  @Get('borrado')
  loQueSeBorra(@SesionActual() sesion: Sesion) {
    return this.auth.loQueSeBorra(sesion);
  }

  // Borra los datos de la persona o la cuenta completa. alcance es lo que la persona vio en GET /auth/borrado.
  @Post('borrado')
  @HttpCode(204)
  async borrar(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    const b = esObjeto(body) ? body : {};
    if (b.alcance !== 'persona' && b.alcance !== 'cuenta') throw new BadRequestException('alcance debe ser persona o cuenta');
    if ((b.clave === undefined) === (b.id_token === undefined)) throw new BadRequestException('Confirme con la clave o con Google, uno de los dos');
    if (b.clave !== undefined && (typeof b.clave !== 'string' || !b.clave || b.clave.length > 200)) throw new BadRequestException('clave no es válida');
    await this.auth.borrarCuenta(sesion, b.alcance, b.clave === undefined ? { idToken: texto(b.id_token, 'id_token', 4000) } : { clave: b.clave as string });
  }

  // RNF-12: deja constancia de qué versión de la política aceptó y cuándo. La anterior queda en la bitácora.
  // Una app vieja no envía la versión: solo cuenta si es su primera aceptación.
  @Post('politica')
  @HttpCode(204)
  async politica(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    const b = esObjeto(body) ? body : {};
    const version = (x: unknown, campo: string) => {
      if (x === undefined) return null;
      if (typeof x !== 'string' || !/^[\w.-]{1,40}$/.test(x)) throw new BadRequestException(`${campo} no es válida`);
      return x;
    };
    const v = version(b.version, 'version');
    // Los términos los acepta quien crea la cuenta, no cada empleado (CAM-18).
    const terminos = version(b.terminos, 'terminos');
    await this.db.escribir(sesion, async (c) => {
      if (terminos) {
        await c.query(
          `UPDATE tt.usuarios SET acepto_terminos = now(), terminos_version = $2::text WHERE id = $1 AND terminos_version IS DISTINCT FROM $2::text`,
          [sesion.usuarioId, terminos]);
      }
      await c.query(
      `UPDATE tt.usuarios SET acepto_politica = now(), politica_version = $2::text
       WHERE id = $1 AND (acepto_politica IS NULL OR ($2::text IS NOT NULL AND politica_version IS DISTINCT FROM $2::text))`,
      [sesion.usuarioId, v]);
    });
  }
}
