import {
  BadRequestException, Body, Controller, Get, HttpCode, NotFoundException, Param, Patch, Post, Query,
} from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { exigirRol, traducirErrorDb } from '../comun/roles';
import { POR_PAGINA, asignaciones, camposPermitidos, fecha, idOpcional, leerCursor, opcional, paginar } from '../comun/crud';
import { esObjeto, numero, texto, uuid } from '../comun/validar';

// Piezas físicas (RF-08). Buscar y ver: técnico, jefe y administrador. Registrar y editar: jefe y administrador.
// El estado (en bodega, instalada, retirada) lo cambian las instalaciones, no esta API (RN-02).
const VER = ['tecnico', 'jefe_taller', 'administrador'] as const;
const EDITAR = ['jefe_taller', 'administrador'] as const;
const CAMPOS_EDITABLES = ['codigo', 'marca', 'referencia', 'proveedor_id', 'lote', 'costo_cop', 'fecha_compra', 'factura', 'factura_compra_id'] as const;
const COLUMNAS = 'id, tipo_pieza_id, codigo, marca, referencia, proveedor_id, lote, costo_cop, fecha_compra, factura, factura_compra_id, estado';

function valores(body: Record<string, unknown>): Record<string, unknown> {
  const v: Record<string, unknown> = {};
  if ('codigo' in body) v.codigo = opcional(body.codigo, (x) => texto(x, 'codigo', 60));
  if ('marca' in body) v.marca = opcional(body.marca, (x) => texto(x, 'marca', 60));
  if ('referencia' in body) v.referencia = opcional(body.referencia, (x) => texto(x, 'referencia', 60));
  if ('proveedor_id' in body) v.proveedor_id = opcional(body.proveedor_id, (x) => uuid(x, 'proveedor_id'));
  if ('lote' in body) v.lote = opcional(body.lote, (x) => texto(x, 'lote', 60));
  if ('costo_cop' in body) v.costo_cop = opcional(body.costo_cop, (x) => numero(x, 'costo_cop', 0, 1e12));
  if ('fecha_compra' in body) v.fecha_compra = opcional(body.fecha_compra, (x) => fecha(x, 'fecha_compra'));
  if ('factura' in body) v.factura = opcional(body.factura, (x) => texto(x, 'factura', 60));
  if ('factura_compra_id' in body) v.factura_compra_id = opcional(body.factura_compra_id, (x) => uuid(x, 'factura_compra_id'));
  return v;
}

@Controller('piezas')
export class PiezasController {
  constructor(private readonly db: DbService) {}

  // RF-08: búsqueda por código (coincidencia exacta o por el inicio del código).
  @Get()
  async buscar(
    @SesionActual() sesion: Sesion,
    @Query('codigo') codigo?: string,
    @Query('tipo_pieza_id') tipoPiezaId?: string,
    @Query('pagina') pagina?: string,
  ) {
    exigirRol(sesion, [...VER]);
    const tipo = tipoPiezaId === undefined ? null : uuid(tipoPiezaId, 'tipo_pieza_id');
    const cursor = leerCursor(pagina);
    const desde = cursor === null ? null : uuid(cursor, 'pagina');
    const prefijo = codigo === undefined || codigo === '' ? null : `${texto(codigo, 'codigo', 60).replace(/[\\%_]/g, '\\$&')}%`;
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `SELECT ${COLUMNAS} FROM tt.piezas
         WHERE ($1::text IS NULL OR codigo ILIKE $1::text)
           AND ($2::uuid IS NULL OR tipo_pieza_id = $2::uuid)
           AND ($3::uuid IS NULL OR id > $3::uuid)
         ORDER BY id LIMIT ${POR_PAGINA + 1}`,
        [prefijo, tipo, desde],
      );
      return paginar(r.rows, 'id');
    });
  }

  @Get(':id')
  async ver(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, [...VER]);
    const piezaId = uuid(id, 'id');
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(`SELECT ${COLUMNAS} FROM tt.piezas WHERE id = $1`, [piezaId]);
      if (r.rowCount === 0) throw new NotFoundException('La pieza no existe en su empresa');
      return r.rows[0];
    });
  }

  @Post()
  @HttpCode(201)
  async crear(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    exigirRol(sesion, [...EDITAR]);
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los datos de la pieza');
    const tipoPiezaId = uuid(body.tipo_pieza_id, 'tipo_pieza_id');
    const v = valores(body);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `INSERT INTO tt.piezas (id, empresa_id, tipo_pieza_id, codigo, marca, referencia, proveedor_id, lote,
                                costo_cop, fecha_compra, factura, creado_por, factura_compra_id)
         VALUES (coalesce($12::uuid, tt.uuid_v7()), $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $13)
         RETURNING ${COLUMNAS}`,
        [sesion.empresaId, tipoPiezaId, v.codigo ?? null, v.marca ?? null, v.referencia ?? null,
         v.proveedor_id ?? null, v.lote ?? null, v.costo_cop ?? null, v.fecha_compra ?? null, v.factura ?? null, sesion.usuarioId, idOpcional(body.id),
         v.factura_compra_id ?? null],
      ));
      return r.rows[0];
    });
  }

  @Patch(':id')
  async editar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, [...EDITAR]);
    const piezaId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, CAMPOS_EDITABLES);
    const v = valores(body);
    const claves = Object.keys(v);
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `UPDATE tt.piezas SET ${asignaciones(claves)}, actualizado_en = now() WHERE id = $1 RETURNING ${COLUMNAS}`,
        [piezaId, ...claves.map((k) => v[k])],
      ));
      if (r.rowCount === 0) throw new NotFoundException('La pieza no existe en su empresa');
      return r.rows[0];
    });
  }
}
