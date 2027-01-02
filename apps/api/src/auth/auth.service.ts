import { createHmac, randomBytes, randomInt, randomUUID } from 'node:crypto';
import { PoolClient } from 'pg';
import { BadRequestException, ConflictException, ForbiddenException, HttpException, Inject, Injectable, Logger, NotFoundException, ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as argon2 from 'argon2';
import { Documento } from '../comun/identificacion';
import { CONFIG, Config } from '../config';
import { AlmacenService } from '../archivos/almacen.service';
import { CorreoService } from '../correo/correo.service';
import { Idioma, mensajeCodigo, mensajeYaTiene } from '../correo/textos';
import { DbService } from '../db/db.service';
import { VerificadorGoogle } from './google';
import { ContenidoToken, Rol, Sesion } from './sesion';

interface FilaLogin {
  id: string;
  empresa_id: string;
  nombre: string;
  correo: string | null;
  telefono: string | null;
  rol: Rol;
  hash_clave: string;
}

// Con nit y empresa es de una empresa; con documento, de una persona.
interface CuentaNueva {
  nombre: string;
  correo: string;
  clave: string;
  empresa?: string;
  nit?: string;
  documento?: Documento;
}

// Hash de una clave que no es de nadie: se verifica cuando el usuario no existe para que la respuesta
// tarde lo mismo y no delate qué correos están registrados.
const HASH_SEÑUELO =
  '$argon2id$v=19$m=19456,t=2,p=1$nFteQ9E42/tElMZxiQhKDQ$KtWgaRLvhywClKC/UMrKjsD2lOU58roEpS/8+boGmnM';

@Injectable()
export class AuthService {
  constructor(
    private readonly db: DbService,
    private readonly jwt: JwtService,
    @Inject(CONFIG) private readonly config: Config,
    private readonly almacen: AlmacenService,
    private readonly correos: CorreoService,
  ) {
    this.verificador = config.googleClientId ? new VerificadorGoogle(config.googleClientId, config.googleLlaves) : null;
  }

  private readonly verificador: VerificadorGoogle | null;

  // Fallos recientes de inicio de sesión, por usuario y dirección, y por dirección sola. Viven en la
  // memoria de este proceso: con varias instancias, el límite real se multiplica por el número de ellas.
  private readonly fallos = new Map<string, { n: number; hasta: number }>();

  private exigirIntentos(llaves: [string, number][]) {
    const ahora = Date.now();
    if (this.fallos.size > 10_000) for (const [k, f] of this.fallos) if (f.hasta <= ahora) this.fallos.delete(k);
    for (const [llave, maximo] of llaves) {
      const f = this.fallos.get(llave);
      if (f && f.hasta > ahora && f.n >= maximo) {
        throw new HttpException('Demasiados intentos fallidos. Espere 15 minutos antes de probar otra vez.', 429);
      }
    }
    // Se cuenta antes de verificar la clave, para que muchas peticiones simultáneas no pasen el límite.
    for (const [llave] of llaves) {
      const f = this.fallos.get(llave);
      if (f && f.hasta > ahora) f.n++;
      else this.fallos.set(llave, { n: 1, hasta: ahora + 15 * 60_000 });
    }
  }

  private devolverIntento(llaves: [string, number][]) {
    for (const [llave] of llaves) {
      const f = this.fallos.get(llave);
      if (f) f.n = Math.max(0, f.n - 1);
    }
  }

  async login(usuario: string, clave: string, dispositivoId: string | null, ip: string) {
    return this.abrir(await this.identificar(usuario, clave, ip), dispositivoId);
  }

  private async identificar(usuario: string, clave: string, ip: string): Promise<FilaLogin> {
    const llaves: [string, number][] = [[`${usuario.toLowerCase()}|${ip}`, 10], [ip, 100]];
    this.exigirIntentos(llaves);
    const candidatos = await this.db.sinSesion<FilaLogin>(
      'SELECT * FROM tt.usuario_para_login($1)',
      [usuario],
    );
    let encontrado: FilaLogin | undefined;
    for (const c of candidatos) {
      if (await argon2.verify(c.hash_clave, clave)) {
        encontrado = c;
        break;
      }
    }
    if (candidatos.length === 0) await argon2.verify(HASH_SEÑUELO, clave).catch(() => false);
    if (!encontrado) throw new UnauthorizedException('Usuario o clave incorrectos');
    this.devolverIntento(llaves);
    return encontrado;
  }

  // CAM-30: el mecánico externo entra con el código de su trabajo. No tiene contraseña: la sesión queda atada a este celular
  // y vence con el trabajo. Los códigos son de 8 caracteres entre 31 (más de 800.000 millones): con el límite por dirección
  // no se pueden adivinar.
  async activarExterno(codigo: string, dispositivoId: string, ip: string) {
    const llaves: [string, number][] = [[`externo|${ip}`, 10]];
    this.exigirIntentos(llaves);
    const [u] = await this.db.sinSesion<{ usuario_id: string; empresa_id: string; nombre: string }>(
      'SELECT * FROM tt.activar_trabajo_externo($1)', [this.huellaExterna(codigo)]);
    if (!u) throw new BadRequestException('El código no es correcto, ya se usó o venció. Pida uno nuevo a quien lo llamó.');
    this.devolverIntento(llaves);
    return this.abrir({ id: u.usuario_id, empresa_id: u.empresa_id, nombre: u.nombre, correo: null, telefono: null, rol: 'externo', hash_clave: '' }, dispositivoId);
  }

  // Huella del código de un trabajo externo. La base guarda solo esto: quien la copie no puede usar los códigos.
  huellaExterna(codigo: string): string {
    return this.huella('externo', codigo.toUpperCase());
  }

  async loginGoogle(token: string, dispositivoId: string | null, ip: string) {
    if (!this.verificador) throw new ServiceUnavailableException('El ingreso con Google no está activado. Entre con su contraseña.');
    const llaves: [string, number][] = [[`google|${ip}`, 100]];
    this.exigirIntentos(llaves);
    const { correo } = await this.verificador.identidad(token);
    const candidatos = await this.conCorreo(correo);
    // 404 y no 401: Google sí confirmó quién es. La app le ofrece el plan individual.
    if (candidatos.length === 0) {
      throw new NotFoundException(`${correo} no está registrado. Si trabaja en una empresa, pida al administrador que lo agregue.`);
    }
    // El mismo correo puede estar en varias empresas; ahí la clave dice a cuál entra.
    if (candidatos.length > 1) throw new ConflictException('Su correo está en más de una empresa. Entre con su contraseña.');
    this.devolverIntento(llaves);
    return this.abrir(candidatos[0], dispositivoId);
  }

  // Plan individual: el dueño de un camión se registra solo, con su documento. Google comprueba el correo.
  async registrarConGoogle(token: string, documento: Documento, dispositivoId: string | null, ip: string) {
    if (!this.verificador) throw new ServiceUnavailableException('El registro con Google no está activado.');
    this.exigirIntentos([[`registro|${ip}`, 10]]);
    const { correo, nombre } = await this.verificador.identidad(token);
    // Nadie conoce la clave: solo existe porque el ingreso ignora a los usuarios sin clave.
    return this.crearCuenta({ nombre, correo, clave: randomBytes(32).toString('base64url'), documento }, dispositivoId);
  }

  // El correo se comprueba con un código si el servidor puede enviarlos (RF-47). El NIT y el documento no se comprueban: por eso
  // el registro está apagado mientras REGISTRO_ABIERTO no sea 1.
  async registrarConClave(d: CuentaNueva, codigo: string | null, dispositivoId: string | null, ip: string) {
    if (!this.config.registroAbierto) throw new ServiceUnavailableException('El registro no está activado.');
    this.exigirIntentos([[`registro|${ip}`, 10]]);
    if (!this.correos.activo) return this.crearCuenta(d, dispositivoId);
    if (!codigo) throw new BadRequestException('Falta el código que llegó a su correo');
    return this.crearCuenta(d, dispositivoId, (await this.probarCodigo(d.correo, 'registro', codigo)).id);
  }

  // Huella con la clave del servidor: quien copie la base no puede probar correos ni códigos.
  private huella(...partes: string[]): string {
    return createHmac('sha256', this.config.jwtSecret).update(JSON.stringify(['codigo', ...partes])).digest('base64url');
  }

  async pedirCodigo(correo: string, motivo: 'clave' | 'registro', idioma: Idioma, ip: string) {
    if (!this.correos.activo) throw new ServiceUnavailableException('Este servidor no envía correos. Pida una contraseña nueva a su administrador.');
    if (motivo === 'registro' && !this.config.registroAbierto) throw new ServiceUnavailableException('El registro no está activado.');
    this.exigirIntentos([[`codigo|${ip}`, 30]]);
    const cuentas = await this.conCorreo(correo);
    const para: (FilaLogin | null)[] = motivo === 'clave' ? cuentas : cuentas.length ? [] : [null];
    const codigos = new Set<string>();
    while (codigos.size < para.length) codigos.add(String(randomInt(1_000_000)).padStart(6, '0'));
    const lista = [...codigos];
    // Sin destinatario se anota igual: los límites tampoco delatan quién tiene cuenta.
    const [{ espera }] = await this.db.sinSesion<{ espera: number }>('SELECT tt.pedir_codigo($1, $2, $3, $4) AS espera', [
      this.huella(correo), motivo, para.length ? para.map((u) => u?.id ?? null) : [null],
      para.length ? lista.map((c) => this.huella(correo, c)) : [null]]);
    if (espera > 0) {
      const minutos = Math.ceil(espera / 60);
      const cuanto = minutos === 1 ? 'un minuto' : minutos <= 60 ? `${minutos} minutos` : `${Math.ceil(minutos / 60)} horas`;
      throw new HttpException(`Ya se pidió un código para ese correo. Espere ${cuanto} para pedir otro.`, 429);
    }
    // Sin esperar: el tiempo de envío delataría que la cuenta existe.
    void this.enviarCodigos(correo, motivo, idioma, para, lista)
      .catch((e) => new Logger('Correo').error(`No se pudo preparar: ${e?.code ?? e?.name}`));
  }

  private async enviarCodigos(correo: string, motivo: 'clave' | 'registro', idioma: Idioma, para: (FilaLogin | null)[], codigos: string[]) {
    if (para.length === 0) {
      if (motivo === 'registro') await this.correos.enviar(correo, mensajeYaTiene(idioma));
      return;
    }
    const datos = await Promise.all(para.map(async (u, i) => ({
      codigo: codigos[i],
      empresa: u && para.length > 1 ? await this.nombreEmpresa(u) : undefined,
    })));
    await this.correos.enviar(correo, mensajeCodigo(motivo, idioma, datos));
  }

  private async nombreEmpresa(u: FilaLogin): Promise<string> {
    const r = await this.db.enSesion({ usuarioId: u.id, empresaId: u.empresa_id, rol: u.rol, dispositivoId: null },
      (c) => c.query('SELECT nombre FROM tt.empresas WHERE id = $1', [u.empresa_id]));
    return r.rows[0].nombre;
  }

  private async probarCodigo(correo: string, motivo: 'clave' | 'registro', codigo: string) {
    const [f] = await this.db.sinSesion<{ id: string; usuario_id: string | null }>('SELECT * FROM tt.probar_codigo($1, $2, $3)',
      [this.huella(correo), motivo, this.huella(correo, codigo)]);
    if (!f) throw this.codigoMalo();
    return f;
  }

  private codigoMalo() {
    return new BadRequestException('El código no es correcto o ya venció. Revíselo o pida otro.');
  }

  async recuperar(correo: string, codigo: string, nueva: string, ip: string) {
    if (!this.correos.activo) throw new ServiceUnavailableException('Este servidor no envía correos. Pida una contraseña nueva a su administrador.');
    const llaves: [string, number][] = [[`recuperar|${ip}`, 30]];
    this.exigirIntentos(llaves);
    const { id, usuario_id } = await this.probarCodigo(correo, 'clave', codigo);
    // Pudieron desactivarlo o cambiarle el correo después de pedirlo.
    const u = (await this.conCorreo(correo)).find((x) => x.id === usuario_id);
    if (!u) throw this.codigoMalo();
    const hash = await this.cifrar(nueva);
    await this.db.escribir({ usuarioId: u.id, empresaId: u.empresa_id, rol: u.rol, dispositivoId: null }, async (c) => {
      await this.gastarCodigo(c, id);
      await c.query('UPDATE tt.usuarios SET hash_clave = $2 WHERE id = $1', [u.id, hash]);
      await this.cerrarTodas(c, u.id);
    });
    this.devolverIntento(llaves);
    // Quien la olvidó suele venir de varios intentos fallidos.
    this.fallos.delete(`${correo}|${ip}`);
  }

  private async gastarCodigo(c: PoolClient, id: string) {
    if (!(await c.query('SELECT tt.gastar_codigo($1) AS ok', [id])).rows[0].ok) throw this.codigoMalo();
  }

  private async crearCuenta(d: CuentaNueva, dispositivoId: string | null, codigoId?: string) {
    const rol: Rol = d.nit ? 'administrador' : 'jefe_taller';
    const sesion: Sesion = { usuarioId: randomUUID(), empresaId: randomUUID(), rol, dispositivoId: null };
    const hash = await this.cifrar(d.clave);
    try {
      await this.db.escribir(sesion, async (c) => {
        // Dos toques seguidos no crean dos cuentas.
        await c.query('SELECT pg_advisory_xact_lock(7475, hashtext($1))', [d.correo]);
        // Con el mismo correo en dos cuentas, Google no sabría a cuál entrar.
        if ((await c.query('SELECT 1 FROM tt.usuario_para_login($1)', [d.correo])).rowCount) {
          throw new ConflictException('Ese correo ya tiene una cuenta. Entre con ella.');
        }
        await c.query(
          'INSERT INTO tt.empresas (id, nombre, plan, nit, documento_tipo, documento) VALUES ($1, $2, $3, $4, $5, $6)',
          [sesion.empresaId, d.empresa ?? d.nombre, d.nit ? 'empresa' : 'individual', d.nit ?? null, d.documento?.tipo ?? null, d.documento?.numero ?? null]);
        await c.query(
          'INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol, hash_clave) VALUES ($1, $2, $3, $4, $5, $6)',
          [sesion.usuarioId, sesion.empresaId, d.nombre, d.correo, rol, hash]);
        await c.query('SELECT tt.catalogo_inicial($1)', [sesion.empresaId]);
        // Aquí adentro: si el NIT ya existe, el código sigue sirviendo para corregirlo.
        if (codigoId) await this.gastarCodigo(c, codigoId);
      });
    } catch (e: any) {
      if (e?.code === '23505' && e.constraint === 'empresas_nit_key') {
        throw new ConflictException('Ese NIT ya tiene una cuenta. Pida al administrador de su empresa que lo agregue.');
      }
      // No dice que es el documento: con la cédula de otro se sabría si esa persona usa Tractotag.
      if (e?.code === '23505' && e.constraint === 'empresas_documento_key') {
        throw new ConflictException('No se pudo crear la cuenta con esos datos. Si ya tiene una, entre con ella.');
      }
      throw e;
    }
    return this.abrir((await this.conCorreo(d.correo))[0], dispositivoId);
  }

  private conCorreo(correo: string) {
    return this.db.sinSesion<FilaLogin>('SELECT * FROM tt.usuario_para_login($1)', [correo]);
  }

  private async abrir(encontrado: FilaLogin, dispositivoId: string | null) {
    const sesion: Sesion = {
      usuarioId: encontrado.id,
      empresaId: encontrado.empresa_id,
      rol: encontrado.rol,
      dispositivoId,
    };

    if (dispositivoId) {
      // Registra el celular a nombre de este usuario. Si el id ya es de un celular de otra empresa,
      // RLS impide tocarlo y respondemos 409 (el celular debe generar otro id).
      try {
        await this.db.enSesion(sesion, async (c) => {
          await c.query('SELECT tt.bloquear_escritura()');
          return c.query(
            `INSERT INTO tt.dispositivos (id, empresa_id, usuario_id, ultimo_contacto)
             VALUES ($1, $2, $3, now())
             ON CONFLICT (id) DO UPDATE SET usuario_id = EXCLUDED.usuario_id, ultimo_contacto = now()`,
            [dispositivoId, sesion.empresaId, sesion.usuarioId],
          );
        });
      } catch (e: any) {
        if (e?.code === '42501') throw new ConflictException('dispositivo_id ya está registrado en otra empresa');
        throw e;
      }
    }

    const { refresh, plan } = await this.db.enSesion(sesion, async (c) => {
      // Un celular tiene una sola sesión abierta: la anterior se cierra.
      if (dispositivoId) await this.revocar(c, 'dispositivo_id = $1', [dispositivoId]);
      const e = await c.query('SELECT plan FROM tt.empresas WHERE id = $1', [sesion.empresaId]);
      return { refresh: await this.guardarRefresh(c, sesion, randomUUID()), plan: e.rows[0].plan };
    });
    return this.emitir(sesion, refresh, {
      id: encontrado.id,
      empresa_id: encontrado.empresa_id,
      nombre: encontrado.nombre,
      correo: encontrado.correo,
      telefono: encontrado.telefono,
      rol: encontrado.rol,
      plan,
    });
  }

  async renovar(refreshToken: string) {
    let c: ContenidoToken;
    try {
      c = await this.jwt.verifyAsync<ContenidoToken>(refreshToken);
    } catch {
      throw new UnauthorizedException('Refresh token inválido o vencido');
    }
    if (c.typ !== 'refresh' || !c.jti) throw new UnauthorizedException('Se esperaba un refresh token');
    const r = await this.rotar(c, this.config.graciaRefreshSegundos);
    return this.emitir(r.sesion, r.refresh, r.usuario);
  }

  // Sesión para el Claude del usuario (RF-45). Queda junto a las demás: cambiar la clave o desactivar a la persona también la cierra.
  async abrirConector(usuario: string, clave: string, ip: string): Promise<{ sesion: Sesion; id: string }> {
    const u = await this.identificar(usuario, clave, ip);
    if (u.rol !== 'jefe_taller' && u.rol !== 'administrador') {
      throw new ForbiddenException('Solo el jefe de taller o el administrador pueden conectar Claude');
    }
    const sesion: Sesion = { usuarioId: u.id, empresaId: u.empresa_id, rol: u.rol, dispositivoId: null };
    return { sesion, id: await this.db.enSesion(sesion, (c) => this.guardarRefresh(c, sesion, randomUUID())) };
  }

  // Cambia un token de renovación por el siguiente. Uno ya cambiado se acepta durante la gracia; después, cierra toda la familia.
  async rotar(c: ContenidoToken, gracia: number) {
    // El usuario puede haber sido desactivado o cambiado de rol desde el último login.
    const sesionPrevia: Sesion = { usuarioId: c.sub, empresaId: c.emp, rol: c.rol, dispositivoId: c.dis };
    const r = await this.db.enSesion(sesionPrevia, async (cl) => {
      const t = (await cl.query(
        `SELECT familia, revocado_en IS NULL AND vence_en > now() AS vigente, usado_en IS NOT NULL AS usado,
                usado_en > now() - make_interval(secs => $2) AS en_gracia
         FROM tt.refresh_tokens WHERE id = $1 FOR UPDATE`,
        [c.jti, gracia],
      )).rows[0];
      if (!t?.vigente) return null;
      if (t.usado && !t.en_gracia) {
        // Alguien tiene una copia de un token ya cambiado. No se sabe quién es el dueño: se cierran ambas.
        await this.revocar(cl, 'familia = $1', [t.familia]);
        return null;
      }
      const u = (await cl.query(
        `SELECT u.id, u.empresa_id, u.nombre, u.correo::text, u.telefono, u.rol::text, e.plan
         FROM tt.usuarios u JOIN tt.empresas e ON e.id = u.empresa_id WHERE u.id = $1 AND u.activo
           AND (u.rol <> 'externo' OR EXISTS (SELECT tt.vehiculos_de_externo(u.id)))`,
        [c.sub],
      )).rows[0];
      if (!u) return null;
      await cl.query('UPDATE tt.refresh_tokens SET usado_en = coalesce(usado_en, now()) WHERE id = $1', [c.jti]);
      return { u, refresh: await this.guardarRefresh(cl, sesionPrevia, t.familia) };
    });
    // Fuera de la transacción: lanzar adentro desharía la revocación.
    if (!r) throw new UnauthorizedException('La sesión terminó. Inicie sesión otra vez.');
    return { sesion: { ...sesionPrevia, rol: r.u.rol as Rol }, refresh: r.refresh, usuario: r.u };
  }

  async cerrar(sesion: Sesion) {
    await this.db.enSesion(sesion, (c) => this.revocar(
      c, 'usuario_id = $1 AND dispositivo_id IS NOT DISTINCT FROM $2::uuid', [sesion.usuarioId, sesion.dispositivoId]));
  }

  // Cierra las sesiones de un usuario: al desactivarlo, cambiarle el rol o la clave. El token de acceso
  // que ya tenga sigue sirviendo hasta que venza (15 minutos).
  async cerrarTodas(c: PoolClient, usuarioId: string) {
    await this.revocar(c, 'usuario_id = $1', [usuarioId]);
  }

  async cambiarClave(sesion: Sesion, actual: string, nueva: string) {
    const llaves: [string, number][] = [[`clave|${sesion.usuarioId}`, 10]];
    this.exigirIntentos(llaves);
    const fila = await this.db.enSesion(sesion, (c) =>
      c.query('SELECT hash_clave FROM tt.usuarios WHERE id = $1 AND activo', [sesion.usuarioId]));
    const hash = fila.rows[0]?.hash_clave;
    if (!hash || !(await argon2.verify(hash, actual))) throw new ForbiddenException('La clave actual no es correcta');
    this.devolverIntento(llaves);
    const hashNueva = await this.cifrar(nueva);
    await this.db.escribir(sesion, async (c) => {
      await c.query('UPDATE tt.usuarios SET hash_clave = $2 WHERE id = $1', [sesion.usuarioId, hashNueva]);
      await this.cerrarTodas(c, sesion.usuarioId);
    });
  }

  // RF-42: qué se borraría si la persona de la sesión borra su cuenta.
  async loQueSeBorra(sesion: Sesion) {
    const r = await this.db.enSesion(sesion, (c) => c.query(
      `SELECT tt.alcance_borrado() AS alcance, e.nombre AS empresa, e.plan,
              (SELECT count(*)::int FROM tt.usuarios WHERE activo) AS personas,
              (SELECT count(*)::int FROM tt.vehiculos) AS vehiculos
       FROM tt.empresas e WHERE e.id = $1`, [sesion.empresaId]));
    if (!r.rows[0]?.alcance) throw new UnauthorizedException('La cuenta ya no está activa');
    return r.rows[0];
  }

  // Confirma con la clave, o con Google si la persona entra así. No se puede deshacer.
  async borrarCuenta(sesion: Sesion, alcance: string, prueba: { clave: string } | { idToken: string }) {
    const llaves: [string, number][] = [[`borrar|${sesion.usuarioId}`, 10]];
    this.exigirIntentos(llaves);
    const u = (await this.db.enSesion(sesion, (c) =>
      c.query('SELECT hash_clave, correo::text FROM tt.usuarios WHERE id = $1 AND activo', [sesion.usuarioId]))).rows[0];
    if (!u?.hash_clave) throw new UnauthorizedException('La cuenta ya no está activa');
    if ('clave' in prueba) {
      if (!(await argon2.verify(u.hash_clave, prueba.clave))) throw new ForbiddenException('La contraseña no es correcta');
    } else {
      if (!this.verificador) throw new ServiceUnavailableException('El ingreso con Google no está activado. Confirme con su contraseña.');
      const { correo } = await this.verificador.identidad(prueba.idToken);
      if (correo !== u.correo?.toLowerCase()) throw new ForbiddenException('Elija la misma cuenta de Google con la que entra');
    }
    this.devolverIntento(llaves);
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.borrar_cuenta($1)', [alcance]));
    const log = new Logger('Cuentas');
    // Sin datos personales. Sirve para repetir el borrado si se restaura una copia de seguridad.
    log.log(`Borrado: ${alcance} ${alcance === 'cuenta' ? sesion.empresaId : sesion.usuarioId}`);
    if (alcance === 'cuenta') {
      // La base ya no la tiene: si falla, la cuenta quedó borrada y la carpeta se quita a mano.
      await this.almacen.borrarCarpeta(sesion.empresaId).catch((e) => log.error(`Falta borrar la carpeta ${sesion.empresaId}: ${e}`));
    }
  }

  cifrar(clave: string): Promise<string> {
    return argon2.hash(clave, { type: argon2.argon2id, memoryCost: 19456, timeCost: 2, parallelism: 1 });
  }

  // condicion es siempre un texto fijo de este archivo.
  private async revocar(c: PoolClient, condicion: string, valores: unknown[]) {
    await c.query(`UPDATE tt.refresh_tokens SET revocado_en = now() WHERE revocado_en IS NULL AND ${condicion}`, valores);
  }

  private async guardarRefresh(c: PoolClient, sesion: Sesion, familia: string): Promise<string> {
    const id = randomUUID();
    // El del mecánico externo vence con su trabajo, no a los 30 días de los demás.
    await c.query(
      `INSERT INTO tt.refresh_tokens (id, empresa_id, usuario_id, dispositivo_id, familia, vence_en)
       VALUES ($1, $2, $3, $4, $5, least(now() + make_interval(days => $6),
         (SELECT t.vence_en FROM tt.trabajos_externos t WHERE t.mecanico_id = $3 AND t.estado = 'activo')))`,
      [id, sesion.empresaId, sesion.usuarioId, sesion.dispositivoId, familia, this.config.diasRefresh],
    );
    return id;
  }

  private emitir(sesion: Sesion, refreshId: string, usuario: Record<string, unknown>) {
    const base = { sub: sesion.usuarioId, emp: sesion.empresaId, rol: sesion.rol, dis: sesion.dispositivoId };
    const segundos = this.config.minutosToken * 60;
    return {
      token_acceso: this.jwt.sign({ ...base, typ: 'acceso' }, { expiresIn: segundos }),
      refresh_token: this.jwt.sign({ ...base, typ: 'refresh', jti: refreshId }, { expiresIn: this.config.diasRefresh * 86400 }),
      expira_en: new Date(Date.now() + segundos * 1000).toISOString(),
      usuario,
    };
  }
}
