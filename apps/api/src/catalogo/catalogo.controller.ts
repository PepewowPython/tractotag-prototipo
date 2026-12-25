import {
  BadRequestException, Body, Controller, Get, HttpCode, NotFoundException, Param, Patch, Post,
} from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { exigirRol, traducirErrorDb } from '../comun/roles';
import { asignaciones, camposPermitidos, idOpcional, opcional } from '../comun/crud';
import { entero, esObjeto, texto, uuid } from '../comun/validar';

// Catálogo (RF-07): tipos de pieza y plantillas de tarea con su intervalo. Ver: técnico, jefe y administrador.
// Configurar el catálogo e intervalos: solo administrador (matriz de permisos).
const VER = ['tecnico', 'jefe_taller', 'administrador'] as const;
const ADMIN = ['administrador'] as const;

const TIPO_COLUMNAS = 'id, codigo, nombre, sistema, tipo_posicion, vida_util_km, vida_util_dias, activo';
const TIPO_EDITABLES = ['codigo', 'nombre', 'sistema', 'tipo_posicion', 'vida_util_km', 'vida_util_dias', 'activo'] as const;
const PLANTILLA_COLUMNAS = `id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias, intervalo_horas,
  aviso_pct, disparador, km_tras_disparo, datos_requeridos, aplica_a, activo`;
const PLANTILLA_EDITABLES = ['codigo', 'nombre', 'sistema', 'tipo_posicion', 'intervalo_km', 'intervalo_dias',
  'intervalo_horas', 'aviso_pct', 'disparador', 'km_tras_disparo', 'datos_requeridos', 'aplica_a', 'activo'] as const;
const TIPOS_VEHICULO = ['tractocamion', 'camion', 'bus', 'remolque'];

// A qué vehículos se les programa la tarea. null: a todos los que tengan esa posición.
function aplicaA(v: unknown): string[] | null {
  if (v === undefined || v === null) return null;
  if (!Array.isArray(v) || v.length === 0 || v.some((x) => !TIPOS_VEHICULO.includes(x))) {
    throw new BadRequestException(`aplica_a debe ser null o una lista con: ${TIPOS_VEHICULO.join(', ')}`);
  }
  return v;
}

function activo(v: unknown): boolean {
  if (typeof v !== 'boolean') throw new BadRequestException('activo debe ser true o false');
  return v;
}

function datosRequeridos(v: unknown): unknown[] {
  if (!Array.isArray(v)) throw new BadRequestException('datos_requeridos debe ser una lista');
  return v;
}

@Controller('catalogo')
export class CatalogoController {
  constructor(private readonly db: DbService) {}

  // ---- Tipos de pieza -------------------------------------------------------------------------

  @Get('tipos-pieza')
  async listarTipos(@SesionActual() sesion: Sesion) {
    exigirRol(sesion, [...VER]);
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(`SELECT ${TIPO_COLUMNAS} FROM tt.tipos_pieza ORDER BY codigo`);
      return { datos: r.rows, siguiente: null };
    });
  }

  @Post('tipos-pieza')
  @HttpCode(201)
  async crearTipo(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, [...ADMIN]);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con el tipo de pieza');
    const codigo = texto(body.codigo, 'codigo', 20).toUpperCase();
    const nombre = texto(body.nombre, 'nombre', 80);
    const sistema = texto(body.sistema, 'sistema', 40);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `INSERT INTO tt.tipos_pieza (id, empresa_id, codigo, nombre, sistema, tipo_posicion, vida_util_km, vida_util_dias)
         VALUES (coalesce($8::uuid, tt.uuid_v7()), $1, $2, $3, $4, $5, $6, $7) RETURNING ${TIPO_COLUMNAS}`,
        [sesion.empresaId, codigo, nombre, sistema,
         opcional(body.tipo_posicion, (x) => texto(x, 'tipo_posicion', 20)),
         opcional(body.vida_util_km, (x) => entero(x, 'vida_util_km', 1, 2_000_000_000)),
         opcional(body.vida_util_dias, (x) => entero(x, 'vida_util_dias', 1, 100_000)), idOpcional(body.id)],
      ));
      return r.rows[0];
    });
  }

  @Patch('tipos-pieza/:id')
  async editarTipo(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, [...ADMIN]);
    const tipoId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, TIPO_EDITABLES);
    const v: Record<string, unknown> = {};
    if ('codigo' in body) v.codigo = texto(body.codigo, 'codigo', 20).toUpperCase();
    if ('nombre' in body) v.nombre = texto(body.nombre, 'nombre', 80);
    if ('sistema' in body) v.sistema = texto(body.sistema, 'sistema', 40);
    if ('tipo_posicion' in body) v.tipo_posicion = opcional(body.tipo_posicion, (x) => texto(x, 'tipo_posicion', 20));
    if ('vida_util_km' in body) v.vida_util_km = opcional(body.vida_util_km, (x) => entero(x, 'vida_util_km', 1, 2_000_000_000));
    if ('vida_util_dias' in body) v.vida_util_dias = opcional(body.vida_util_dias, (x) => entero(x, 'vida_util_dias', 1, 100_000));
    if ('activo' in body) v.activo = activo(body.activo);
    const claves = Object.keys(v);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `UPDATE tt.tipos_pieza SET ${asignaciones(claves)}, actualizado_en = now() WHERE id = $1 RETURNING ${TIPO_COLUMNAS}`,
        [tipoId, ...claves.map((k) => v[k])],
      ));
      if (r.rowCount === 0) throw new NotFoundException('El tipo de pieza no existe en su empresa');
      return r.rows[0];
    });
  }

  // ---- Plantillas de tarea (intervalos) -------------------------------------------------------

  @Get('plantillas')
  async listarPlantillas(@SesionActual() sesion: Sesion) {
    exigirRol(sesion, [...VER]);
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(`SELECT ${PLANTILLA_COLUMNAS} FROM tt.plantillas_tarea ORDER BY codigo`);
      return { datos: r.rows, siguiente: null };
    });
  }

  @Post('plantillas')
  @HttpCode(201)
  async crearPlantilla(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, [...ADMIN]);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con la plantilla');
    const codigo = texto(body.codigo, 'codigo', 30).toUpperCase();
    const nombre = texto(body.nombre, 'nombre', 120);
    const sistema = texto(body.sistema, 'sistema', 40);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `INSERT INTO tt.plantillas_tarea (id, empresa_id, codigo, nombre, sistema, tipo_posicion, intervalo_km, intervalo_dias,
                                          intervalo_horas, aviso_pct, disparador, km_tras_disparo, datos_requeridos, aplica_a)
         VALUES (coalesce($13::uuid, tt.uuid_v7()), $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12::jsonb, $14)
         RETURNING ${PLANTILLA_COLUMNAS}`,
        [sesion.empresaId, codigo, nombre, sistema,
         opcional(body.tipo_posicion, (x) => texto(x, 'tipo_posicion', 20)),
         opcional(body.intervalo_km, (x) => entero(x, 'intervalo_km', 1, 2_000_000_000)),
         opcional(body.intervalo_dias, (x) => entero(x, 'intervalo_dias', 1, 100_000)),
         opcional(body.intervalo_horas, (x) => entero(x, 'intervalo_horas', 1, 1_000_000)),
         body.aviso_pct === undefined ? 10 : entero(body.aviso_pct, 'aviso_pct', 0, 100),
         opcional(body.disparador, (x) => texto(x, 'disparador', 60)),
         opcional(body.km_tras_disparo, (x) => entero(x, 'km_tras_disparo', 1, 2_000_000_000)),
         JSON.stringify(body.datos_requeridos === undefined ? [] : datosRequeridos(body.datos_requeridos)), idOpcional(body.id), aplicaA(body.aplica_a)],
      ));
      return r.rows[0];
    });
  }

  @Patch('plantillas/:id')
  async editarPlantilla(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, [...ADMIN]);
    const plantillaId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, PLANTILLA_EDITABLES);
    const v: Record<string, unknown> = {};
    if ('codigo' in body) v.codigo = texto(body.codigo, 'codigo', 30).toUpperCase();
    if ('nombre' in body) v.nombre = texto(body.nombre, 'nombre', 120);
    if ('sistema' in body) v.sistema = texto(body.sistema, 'sistema', 40);
    if ('tipo_posicion' in body) v.tipo_posicion = opcional(body.tipo_posicion, (x) => texto(x, 'tipo_posicion', 20));
    if ('intervalo_km' in body) v.intervalo_km = opcional(body.intervalo_km, (x) => entero(x, 'intervalo_km', 1, 2_000_000_000));
    if ('intervalo_dias' in body) v.intervalo_dias = opcional(body.intervalo_dias, (x) => entero(x, 'intervalo_dias', 1, 100_000));
    if ('intervalo_horas' in body) v.intervalo_horas = opcional(body.intervalo_horas, (x) => entero(x, 'intervalo_horas', 1, 1_000_000));
    if ('aviso_pct' in body) v.aviso_pct = entero(body.aviso_pct, 'aviso_pct', 0, 100);
    if ('disparador' in body) v.disparador = opcional(body.disparador, (x) => texto(x, 'disparador', 60));
    if ('km_tras_disparo' in body) v.km_tras_disparo = opcional(body.km_tras_disparo, (x) => entero(x, 'km_tras_disparo', 1, 2_000_000_000));
    if ('aplica_a' in body) v.aplica_a = aplicaA(body.aplica_a);
    if ('datos_requeridos' in body) v.datos_requeridos = JSON.stringify(datosRequeridos(body.datos_requeridos));
    if ('activo' in body) v.activo = activo(body.activo);
    const claves = Object.keys(v);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `UPDATE tt.plantillas_tarea SET ${asignaciones(claves)}, actualizado_en = now() WHERE id = $1 RETURNING ${PLANTILLA_COLUMNAS}`,
        [plantillaId, ...claves.map((k) => v[k])],
      ));
      if (r.rowCount === 0) throw new NotFoundException('La plantilla no existe en su empresa');
      return r.rows[0];
    });
  }
}
