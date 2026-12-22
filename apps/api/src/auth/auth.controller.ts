import { BadRequestException, Body, Controller, HttpCode, Ip, Post } from '@nestjs/common';
import { esObjeto, texto, uuid } from '../comun/validar';
import { AuthService } from './auth.service';
import { claveNueva } from '../comun/validar';
import { DbService } from '../db/db.service';
import { Publico, Sesion, SesionActual } from './sesion';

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
    return this.auth.registrarIndividual(texto(b.id_token, 'id_token', 4000), dispositivo, ip);
  }

  @Publico()
  @Post('refresh')
  @HttpCode(200)
  refresh(@Body() body: unknown) {
    const b = esObjeto(body) ? body : {};
    return this.auth.renovar(texto(b.refresh_token, 'refresh_token', 4000));
  }

  // Cierra la sesión de este celular: su refresh token deja de servir.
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

  // RNF-12: deja constancia de qué versión de la política aceptó y cuándo. La anterior queda en la bitácora.
  // Una app vieja no envía la versión: solo cuenta si es su primera aceptación.
  @Post('politica')
  @HttpCode(204)
  async politica(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    const v = esObjeto(body) ? body.version : undefined;
    if (v !== undefined && (typeof v !== 'string' || !/^[\w.-]{1,40}$/.test(v))) throw new BadRequestException('version no es válida');
    await this.db.escribir(sesion, (c) => c.query(
      `UPDATE tt.usuarios SET acepto_politica = now(), politica_version = $2::text
       WHERE id = $1 AND (acepto_politica IS NULL OR ($2::text IS NOT NULL AND politica_version IS DISTINCT FROM $2::text))`,
      [sesion.usuarioId, v ?? null]));
  }
}
