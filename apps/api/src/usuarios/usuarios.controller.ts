import {
  BadRequestException, Body, Controller, Get, HttpCode, Logger, NotFoundException, Param, Patch, Post, Query,
} from '@nestjs/common';
import { AlmacenService } from '../archivos/almacen.service';
import { AuthService } from '../auth/auth.service';
import { Rol, Sesion, SesionActual } from '../auth/sesion';
import { POR_PAGINA, asignaciones, camposPermitidos, idOpcional, leerCursor, opcional, paginar } from '../comun/crud';
import { exigirRol, traducirErrorDb } from '../comun/roles';
import { claveNueva, correo, esObjeto, texto, uuid } from '../comun/validar';
import { rutaExportacion } from '../empresa/exportacion';
import { DbService } from '../db/db.service';

// Usuarios de la empresa (RF-22). Los ve el jefe (para asignar tareas y vehículos) y los administra el administrador.
const ROLES: Rol[] = ['conductor', 'tecnico', 'jefe_taller', 'administrador'];
const CAMPOS_EDITABLES = ['nombre', 'correo', 'telefono', 'rol', 'activo', 'clave', 'tecnicos'] as const;
const COLUMNAS = 'id, empresa_id, nombre, correo::text, telefono, rol::text, activo, jefe_id, superusuario';

// Se guarda solo con dígitos, que es como lo escribe el conductor al iniciar sesión.
function telefono(v: unknown): string {
  const t = texto(v, 'telefono', 30).replace(/[\s().-]/g, '');
  if (!/^\d{7,15}$/.test(t)) throw new BadRequestException('telefono debe tener entre 7 y 15 dígitos');
  return t;
}

function rol(v: unknown): Rol {
  if (!ROLES.includes(v as Rol)) throw new BadRequestException(`rol debe ser uno de: ${ROLES.join(', ')}`);
  return v as Rol;
}

@Controller('usuarios')
export class UsuariosController {
  constructor(private readonly db: DbService, private readonly auth: AuthService, private readonly almacen: AlmacenService) {}

  @Get()
  async listar(@SesionActual() sesion: Sesion, @Query('rol') filtro?: string, @Query('pagina') pagina?: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const soloRol = opcional(filtro, rol);
    const cursor = leerCursor(pagina);
    const desde = cursor === null ? null : uuid(cursor, 'pagina');
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `SELECT ${COLUMNAS} FROM tt.usuarios
         WHERE borrado_en IS NULL AND ($1::text IS NULL OR rol::text = $1::text) AND ($2::uuid IS NULL OR id > $2::uuid)
         ORDER BY id LIMIT ${POR_PAGINA + 1}`,
        [soloRol, desde],
      );
      return paginar(r.rows, 'id');
    });
  }

  // El administrador entrega la clave inicial en persona; el usuario la cambia con POST /auth/clave.
  @Post()
  @HttpCode(201)
  async crear(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['administrador']);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los datos del usuario');
    const datos = [texto(body.nombre, 'nombre', 120), opcional(body.correo, correo), opcional(body.telefono, telefono), rol(body.rol)];
    if (!datos[1] && !datos[2]) throw new BadRequestException('Escriba un correo o un teléfono: con él inicia sesión');
    const id = idOpcional(body.id);
    const hash = await this.auth.cifrar(claveNueva(body.clave, 'clave'));
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `INSERT INTO tt.usuarios (id, empresa_id, nombre, correo, telefono, rol, hash_clave)
         VALUES (coalesce($1::uuid, tt.uuid_v7()), $2, $3, $4, $5, $6, $7) RETURNING ${COLUMNAS}`,
        [id, sesion.empresaId, ...datos, hash],
      ));
      return r.rows[0];
    });
  }

  // Quita los datos de alguien que ya no trabaja en la empresa. Sus trabajos quedan sin su nombre. No se puede deshacer (CAM-18).
  @Post(':id/suprimir')
  @HttpCode(204)
  async suprimir(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['administrador']);
    const usuarioId = uuid(id, 'id');
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.suprimir_persona($1)', [usuarioId]));
    // Sin datos personales. Sirve para repetir el borrado si se restaura una copia de seguridad.
    new Logger('Cuentas').log(`Borrado: persona ${usuarioId}`);
    await this.almacen.borrar(rutaExportacion(sesion.empresaId)); // la última descarga todavía tenía su nombre
  }

  @Patch(':id')
  async editar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['administrador']);
    const usuarioId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, CAMPOS_EDITABLES);
    // Así la empresa nunca se queda sin administrador.
    if (usuarioId === sesion.usuarioId && ('rol' in body || 'activo' in body)) {
      throw new BadRequestException('No puede cambiar su propio rol ni desactivarse');
    }

    const v: Record<string, unknown> = {};
    if ('nombre' in body) v.nombre = texto(body.nombre, 'nombre', 120);
    if ('correo' in body) v.correo = opcional(body.correo, correo);
    if ('telefono' in body) v.telefono = opcional(body.telefono, telefono);
    if ('rol' in body) v.rol = rol(body.rol);
    if ('activo' in body) {
      if (typeof body.activo !== 'boolean') throw new BadRequestException('activo debe ser true o false');
      v.activo = body.activo;
    }
    if ('clave' in body) v.hash_clave = await this.auth.cifrar(claveNueva(body.clave, 'clave'));

    // RF-61: el grupo completo de un jefe. Quien no está en la lista sale; quien estaba con otro jefe pasa a este.
    let tecnicos: string[] | null = null;
    if ('tecnicos' in body) {
      if (!Array.isArray(body.tecnicos) || body.tecnicos.length > 500) throw new BadRequestException('tecnicos debe ser una lista de identificadores');
      tecnicos = [...new Set(body.tecnicos.map((t) => uuid(t, 'tecnicos')))];
    }

    const claves = Object.keys(v);
    return this.db.escribir(sesion, async (c) => {
      const previo = (await c.query('SELECT rol::text FROM tt.usuarios WHERE id = $1 AND borrado_en IS NULL FOR UPDATE', [usuarioId])).rows[0];
      if (!previo) throw new NotFoundException('El usuario no existe en su empresa');
      // Su acceso lo da el trabajo: cambiarle el rol o activarlo le abriría la flota a un tercero (CAM-30).
      if (previo.rol === 'externo') throw new BadRequestException('Los mecánicos externos se manejan desde su trabajo');
      const r = await traducirErrorDb(() => c.query(
        claves.length === 0 ? `SELECT ${COLUMNAS} FROM tt.usuarios WHERE id = $1`
          : `UPDATE tt.usuarios SET ${asignaciones(claves)} WHERE id = $1 RETURNING ${COLUMNAS}`,
        [usuarioId, ...claves.map((k) => v[k])],
      ));
      const u = r.rows[0];
      if (tecnicos) {
        if (u.rol !== 'jefe_taller' || !u.activo) throw new BadRequestException('Solo un jefe de taller activo tiene un grupo de técnicos');
        const validos = await c.query(`SELECT id FROM tt.usuarios WHERE id = ANY ($1::uuid[]) AND rol = 'tecnico' AND borrado_en IS NULL`, [tecnicos]);
        if (validos.rowCount !== tecnicos.length) throw new BadRequestException('El grupo solo puede tener técnicos de su empresa');
        await c.query('UPDATE tt.usuarios SET jefe_id = NULL WHERE jefe_id = $1 AND id <> ALL ($2::uuid[]) AND borrado_en IS NULL', [usuarioId, tecnicos]);
        await c.query('UPDATE tt.usuarios SET jefe_id = $1 WHERE id = ANY ($2::uuid[]) AND jefe_id IS DISTINCT FROM $1', [usuarioId, tecnicos]);
      }
      if (!u.activo || u.rol !== 'conductor') {
        await c.query('UPDATE tt.vehiculos SET conductor_id = NULL WHERE conductor_id = $1', [usuarioId]);
      }
      if (!u.activo || u.rol !== previo.rol || 'hash_clave' in v) await this.auth.cerrarTodas(c, usuarioId);
      return u;
    });
  }
}
