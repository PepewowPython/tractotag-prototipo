import { randomBytes, randomUUID } from 'node:crypto';
import { PoolClient } from 'pg';
import { ConflictException, ForbiddenException, HttpException, Inject, Injectable, NotFoundException, ServiceUnavailableException, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as argon2 from 'argon2';
import { CONFIG, Config } from '../config';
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
    return this.abrir(encontrado, dispositivoId);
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

  // Plan individual: el dueño de un camión se registra solo. Únicamente con Google, porque así el correo está
  // comprobado y nadie queda sin poder recuperar el acceso: no tiene un administrador que le dé otra clave.
  async registrarIndividual(token: string, dispositivoId: string | null, ip: string) {
    if (!this.verificador) throw new ServiceUnavailableException('El registro con Google no está activado.');
    this.exigirIntentos([[`registro|${ip}`, 10]]);
    const { correo, nombre } = await this.verificador.identidad(token);
    const sesion: Sesion = { usuarioId: randomUUID(), empresaId: randomUUID(), rol: 'jefe_taller', dispositivoId: null };
    // Nadie la conoce: solo existe porque el ingreso ignora a los usuarios sin clave.
    const hash = await this.cifrar(randomBytes(32).toString('base64url'));
    await this.db.escribir(sesion, async (c) => {
      // Dos toques seguidos no crean dos cuentas.
      await c.query('SELECT pg_advisory_xact_lock(7475, hashtext($1))', [correo]);
      if ((await c.query('SELECT 1 FROM tt.usuario_para_login($1)', [correo])).rowCount) {
        throw new ConflictException('Ese correo ya tiene una cuenta. Entre con ella.');
      }
      await c.query(`INSERT INTO tt.empresas (id, nombre, plan) VALUES ($1, $2, 'individual')`, [sesion.empresaId, nombre]);
      await c.query(
        `INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, rol, hash_clave) VALUES ($1, $2, $3, $4, 'jefe_taller', $5)`,
        [sesion.usuarioId, sesion.empresaId, nombre, correo, hash]);
      await c.query('SELECT tt.catalogo_inicial($1)', [sesion.empresaId]);
    });
    return this.abrir((await this.conCorreo(correo))[0], dispositivoId);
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

    // El usuario puede haber sido desactivado o cambiado de rol desde el último login.
    const sesionPrevia: Sesion = { usuarioId: c.sub, empresaId: c.emp, rol: c.rol, dispositivoId: c.dis };
    const r = await this.db.enSesion(sesionPrevia, async (cl) => {
      const t = (await cl.query(
        `SELECT familia, revocado_en IS NULL AND vence_en > now() AS vigente, usado_en IS NOT NULL AS usado,
                usado_en > now() - make_interval(secs => $2) AS en_gracia
         FROM tt.refresh_tokens WHERE id = $1 FOR UPDATE`,
        [c.jti, this.config.graciaRefreshSegundos],
      )).rows[0];
      if (!t?.vigente) return null;
      if (t.usado && !t.en_gracia) {
        // Alguien tiene una copia de un token ya cambiado. No se sabe quién es el dueño: se cierran ambas.
        await this.revocar(cl, 'familia = $1', [t.familia]);
        return null;
      }
      const u = (await cl.query(
        `SELECT u.id, u.empresa_id, u.nombre, u.correo::text, u.telefono, u.rol::text, e.plan
         FROM tt.usuarios u JOIN tt.empresas e ON e.id = u.empresa_id WHERE u.id = $1 AND u.activo`,
        [c.sub],
      )).rows[0];
      if (!u) return null;
      await cl.query('UPDATE tt.refresh_tokens SET usado_en = coalesce(usado_en, now()) WHERE id = $1', [c.jti]);
      return { u, refresh: await this.guardarRefresh(cl, sesionPrevia, t.familia) };
    });
    // Fuera de la transacción: lanzar adentro desharía la revocación.
    if (!r) throw new UnauthorizedException('La sesión terminó. Inicie sesión otra vez.');
    return this.emitir({ ...sesionPrevia, rol: r.u.rol }, r.refresh, r.u);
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

  cifrar(clave: string): Promise<string> {
    return argon2.hash(clave, { type: argon2.argon2id, memoryCost: 19456, timeCost: 2, parallelism: 1 });
  }

  // condicion es siempre un texto fijo de este archivo.
  private async revocar(c: PoolClient, condicion: string, valores: unknown[]) {
    await c.query(`UPDATE tt.refresh_tokens SET revocado_en = now() WHERE revocado_en IS NULL AND ${condicion}`, valores);
  }

  private async guardarRefresh(c: PoolClient, sesion: Sesion, familia: string): Promise<string> {
    const id = randomUUID();
    await c.query(
      `INSERT INTO tt.refresh_tokens (id, empresa_id, usuario_id, dispositivo_id, familia, vence_en)
       VALUES ($1, $2, $3, $4, $5, now() + make_interval(days => $6))`,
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
