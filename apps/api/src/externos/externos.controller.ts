import { randomInt } from 'node:crypto';
import { BadRequestException, Body, Controller, Get, HttpCode, NotFoundException, Param, Post } from '@nestjs/common';
import { AlmacenService } from '../archivos/almacen.service';
import { AuthService } from '../auth/auth.service';
import { ParaExterno, Sesion, SesionActual } from '../auth/sesion';
import { opcional } from '../comun/crud';
import { exigirRol } from '../comun/roles';
import { entero, esObjeto, numero, texto, uuid } from '../comun/validar';
import { DbService } from '../db/db.service';

// Mecánico externo por trabajo (CAM-30). Todo va en línea: el externo no sincroniza y la empresa ve sus trabajos desde aquí.
// Las reglas están en la base (migración 20270103000200); estas rutas solo validan la forma y arman las respuestas.

const MAX_BYTES = 1024 * 1024;
// Sin letras que se confundan al dictarlas (I, L, O) ni con números (0, 1).
const LETRAS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

export function codigoExterno(): string {
  return Array.from({ length: 8 }, () => LETRAS[randomInt(LETRAS.length)]).join('');
}

function celular(v: unknown): string {
  const c = texto(v, 'celular', 30).replace(/[\s().-]/g, '');
  if (!/^\+?\d{7,15}$/.test(c)) throw new BadRequestException('celular debe tener entre 7 y 15 dígitos');
  return c;
}

function listaDeTextos(v: unknown, campo: string): string[] {
  if (v === undefined || v === null) return [];
  if (!Array.isArray(v) || v.length > 10 || !v.every((x) => typeof x === 'string' && x.length <= 500)) {
    throw new BadRequestException(`${campo} debe ser una lista de hasta 10 textos de 500 letras`);
  }
  return v.map((x: string) => x.trim()).filter((x) => x !== '');
}

function listaDeIds(v: unknown, campo: string): string[] {
  if (v === undefined || v === null) return [];
  if (!Array.isArray(v) || v.length > 10) throw new BadRequestException(`${campo} debe ser una lista de hasta 10 fotos`);
  return [...new Set(v.map((x) => uuid(x, campo)))];
}

const TRABAJO = `t.id, t.vehiculo_id, v.placa, v.tipo::text AS tipo, v.marca, v.modelo, t.descripcion, t.nombre, t.celular,
  CASE WHEN t.estado = 'activo' AND t.vence_en <= now() THEN 'vencido'
       WHEN t.estado = 'invitado' AND t.codigo_vence_en <= now() THEN 'codigo_vencido' ELSE t.estado END AS estado,
  t.dias, t.codigo_vence_en, t.activado_en, t.vence_en, t.aviso_terminado, t.creado_en, t.cerrado_en, t.motivo_cierre,
  (SELECT nombre FROM tt.usuarios WHERE id = t.creado_por) AS llamado_por,
  (SELECT count(*)::int FROM tt.cotizaciones_externas c WHERE c.trabajo_id = t.id AND c.estado = 'enviada') AS por_decidir`;

const COTIZACIONES = `SELECT c.id, c.mano_obra_cop, c.repuestos_cop, c.mano_obra_cop + c.repuestos_cop AS total_cop, c.detalle, c.dias_estimados,
    c.estado, c.enviada_en, c.decidida_en, c.motivo,
    (SELECT nombre FROM tt.usuarios WHERE id = c.decidida_por) AS decidida_por,
    coalesce((SELECT json_agg(n.descripcion ORDER BY n.reportado_en, n.id) FROM tt.novedades n WHERE n.id = ANY (c.novedades)), '[]') AS novedades,
    coalesce((SELECT json_agg(f.id ORDER BY f.creado_en, f.id) FROM tt.fotos_externas f WHERE f.cotizacion_id = c.id AND f.subida), '[]') AS fotos
  FROM tt.cotizaciones_externas c WHERE c.trabajo_id = $1 ORDER BY c.enviada_en DESC, c.id DESC`;

// Lo que hace quien llama al mecánico: el jefe de taller o el administrador.
@Controller('trabajos-externos')
export class TrabajosExternosController {
  constructor(private readonly db: DbService, private readonly auth: AuthService, private readonly almacen: AlmacenService) {}

  // Abre el trabajo y devuelve el código. Es la única vez que se ve: la base guarda solo su huella.
  @Post()
  @HttpCode(201)
  async crear(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const b = esObjeto(body) ? body : {};
    const datos = [uuid(b.vehiculo_id, 'vehiculo_id'), texto(b.descripcion, 'descripcion', 500), texto(b.nombre, 'nombre', 120), celular(b.celular),
      entero(b.dias, 'dias', 1, 30, 3)];
    const codigo = codigoExterno();
    const id = await this.db.registrar(sesion, async (c) => (await c.query(
      'SELECT tt.crear_trabajo_externo($1, $2, $3, $4, $5, $6) AS id', [...datos, this.auth.huellaExterna(codigo)])).rows[0].id);
    return { ...(await this.uno(sesion, id)), codigo };
  }

  @Get()
  async listar(@SesionActual() sesion: Sesion) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    // Los abiertos y los que se cerraron en los últimos 60 días.
    return this.db.enSesion(sesion, async (c) => ({ datos: (await c.query(
      `SELECT ${TRABAJO} FROM tt.trabajos_externos t JOIN tt.vehiculos v ON v.id = t.vehiculo_id
       WHERE t.estado IN ('invitado', 'activo') OR t.cerrado_en > now() - interval '60 days'
       ORDER BY t.estado NOT IN ('invitado', 'activo'), t.creado_en DESC LIMIT 100`)).rows }));
  }

  @Get(':id')
  async ver(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    return this.uno(sesion, uuid(id, 'id'));
  }

  private uno(sesion: Sesion, id: string) {
    return this.db.enSesion(sesion, async (c) => {
      const t = (await c.query(`SELECT ${TRABAJO} FROM tt.trabajos_externos t JOIN tt.vehiculos v ON v.id = t.vehiculo_id WHERE t.id = $1`, [id])).rows[0];
      if (!t) throw new NotFoundException('El trabajo no existe en su empresa');
      return { ...t, cotizaciones: (await c.query(COTIZACIONES, [id])).rows };
    });
  }

  // Otro código para quien no alcanzó a usar el primero. El anterior deja de servir.
  @Post(':id/codigo')
  @HttpCode(200)
  async codigoNuevo(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const trabajo = uuid(id, 'id');
    const codigo = codigoExterno();
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.nuevo_codigo_externo($1, $2)', [trabajo, this.auth.huellaExterna(codigo)]));
    return { ...(await this.uno(sesion, trabajo)), codigo };
  }

  @Post(':id/terminar')
  @HttpCode(200)
  async terminar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const b = esObjeto(body) ? body : {};
    const trabajo = uuid(id, 'id');
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.terminar_trabajo_externo($1, $2)', [trabajo, opcional(b.motivo, (x) => texto(x, 'motivo', 300))]));
    return this.uno(sesion, trabajo);
  }

  @Post(':id/alargar')
  @HttpCode(200)
  async alargar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const b = esObjeto(body) ? body : {};
    const trabajo = uuid(id, 'id');
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.alargar_trabajo_externo($1, $2)', [trabajo, entero(b.dias, 'dias', 1, 30)]));
    return this.uno(sesion, trabajo);
  }

  // Aprobar o rechazar la cotización que espera decisión. Rechazar pide el motivo: el mecánico lo ve.
  @Post('cotizaciones/:id/decision')
  @HttpCode(200)
  async decidir(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const b = esObjeto(body) ? body : {};
    if (typeof b.aprobar !== 'boolean') throw new BadRequestException('aprobar debe ser true o false');
    const cotizacion = uuid(id, 'id');
    const trabajo = await this.db.escribir(sesion, async (c) => {
      await c.query('SELECT tt.decidir_cotizacion($1, $2, $3)', [cotizacion, b.aprobar, opcional(b.motivo, (x) => texto(x, 'motivo', 300))]);
      return (await c.query('SELECT trabajo_id FROM tt.cotizaciones_externas WHERE id = $1', [cotizacion])).rows[0].trabajo_id as string;
    });
    return this.uno(sesion, trabajo);
  }

  @Get('fotos/:id/url')
  async foto(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, ['jefe_taller', 'administrador']);
    const f = await this.db.enSesion(sesion, async (c) =>
      (await c.query('SELECT ruta FROM tt.fotos_externas WHERE id = $1 AND subida', [uuid(id, 'id')])).rows[0]);
    if (!f) throw new NotFoundException('La foto no existe o todavía no se ha subido');
    return this.almacen.url('GET', f.ruta, sesion.usuarioId);
  }
}

// Lo que hace el mecánico externo con su código. Cada ruta pasa por tt.trabajo_de_externo(): si el trabajo terminó o venció, 401.
@Controller('externo')
export class ExternoController {
  constructor(private readonly db: DbService, private readonly almacen: AlmacenService) {}

  // Su trabajo: el vehículo, qué hacer, las novedades abiertas de ese vehículo y sus cotizaciones. Nada de costos, proveedores
  // ni datos de la gente de la empresa, salvo el nombre de quien lo llamó.
  @ParaExterno()
  @Get('trabajo')
  async trabajo(@SesionActual() sesion: Sesion) {
    exigirRol(sesion, ['externo']);
    return this.db.enSesion(sesion, async (c) => {
      const id = (await c.query('SELECT (tt.trabajo_de_externo()).id AS id')).rows[0].id as string;
      const t = (await c.query(`SELECT ${TRABAJO} FROM tt.trabajos_externos t JOIN tt.vehiculos v ON v.id = t.vehiculo_id WHERE t.id = $1`, [id])).rows[0];
      delete t.celular;
      const novedades = (await c.query(
        `SELECT n.id, n.descripcion, n.reportado_en, n.estado::text AS estado, n.reportado_por = $2 AS mia FROM tt.novedades n
         WHERE n.vehiculo_id = $1 AND n.estado <> 'cerrada' ORDER BY n.reportado_en DESC LIMIT 50`, [t.vehiculo_id, sesion.usuarioId])).rows;
      return { ...t, novedades, cotizaciones: (await c.query(COTIZACIONES, [id])).rows };
    });
  }

  // Anuncia una foto y recibe la URL para subirla. La foto es de la cámara de la app.
  @ParaExterno()
  @Post('fotos')
  @HttpCode(200)
  async foto(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['externo']);
    const b = esObjeto(body) ? body : {};
    const fotoId = uuid(b.foto_id, 'foto_id');
    const bytes = entero(b.bytes, 'bytes', 1, MAX_BYTES);
    const ruta = await this.db.escribir(sesion, async (c) => (await c.query('SELECT tt.foto_externa($1) AS ruta', [fotoId])).rows[0].ruta as string);
    return { ...this.almacen.url('PUT', ruta, sesion.usuarioId, bytes), metodo: 'PUT', ruta };
  }

  @ParaExterno()
  @Post('cotizaciones')
  @HttpCode(201)
  async cotizar(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, ['externo']);
    const b = esObjeto(body) ? body : {};
    const datos = [
      uuid(b.id, 'id'),
      numero(b.mano_obra_cop, 'mano_obra_cop', 0, 1e12),
      numero(b.repuestos_cop, 'repuestos_cop', 0, 1e12),
      opcional(b.detalle, (x) => texto(x, 'detalle', 2000)),
      opcional(b.dias_estimados, (x) => entero(x, 'dias_estimados', 0, 90)),
      listaDeTextos(b.novedades, 'novedades'),
      listaDeIds(b.fotos, 'fotos'),
    ];
    if ((datos[1] as number) + (datos[2] as number) <= 0) throw new BadRequestException('Escriba cuánto cobra por la mano de obra o los repuestos');
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.enviar_cotizacion($1, $2, $3, $4, $5, $6, $7)', datos));
    return this.trabajo(sesion);
  }

  // "Terminé": le avisa a quien lo llamó. La cuenta sigue hasta que él cierre el trabajo o venza.
  @ParaExterno()
  @Post('termine')
  @HttpCode(200)
  async termine(@SesionActual() sesion: Sesion) {
    exigirRol(sesion, ['externo']);
    await this.db.escribir(sesion, (c) => c.query('SELECT tt.avisar_externo_termino()'));
    return this.trabajo(sesion);
  }
}
