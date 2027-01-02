import {
  BadRequestException, Body, ConflictException, Controller, ForbiddenException, Get, HttpCode, NotFoundException, Param, Patch, Post, Query,
} from '@nestjs/common';
import { Sesion, SesionActual } from '../auth/sesion';
import { DbService } from '../db/db.service';
import { traducirErrorDb, exigirRol } from '../comun/roles';
import { POR_PAGINA, camposPermitidos, idOpcional, leerCursor, opcional, paginar } from '../comun/crud';
import { entero, esObjeto, texto, uuid } from '../comun/validar';

// Flota (RF-01, RF-03). Ver la flota: técnico, jefe y administrador. Registrar y editar: jefe y administrador.
// El kilometraje no se edita aquí: vive en lecturas_km (RF-03).
const VER = ['tecnico', 'jefe_taller', 'administrador'] as const;
const EDITAR = ['jefe_taller', 'administrador'] as const;
const CAMPOS_EDITABLES = ['placa', 'marca', 'modelo', 'anio', 'vin', 'activo', 'conductor_id', 'suspension', 'combustible', 'frenos', 'configuracion', 'motor'] as const;

const TIPOS = ['tractocamion', 'camion', 'bus', 'remolque'] as const;

function unoDe<T extends string>(v: unknown, campo: string, opciones: readonly T[]): T {
  if (!opciones.includes(v as T)) throw new BadRequestException(`${campo} debe ser ${opciones.join(' o ')}`);
  return v as T;
}
// La suspensión trasera y el combustible deciden qué posiciones tiene el vehículo (RF-27).
const suspensionValida = (v: unknown) => unoDe(v, 'suspension', ['ballesta', 'neumatica'] as const);
const combustibleValido = (v: unknown) => unoDe(v, 'combustible', ['diesel', 'gas', 'gasolina'] as const);
const frenosValidos = (v: unknown) => unoDe(v, 'frenos', ['aire', 'hidraulico'] as const);

function opcionalTexto(v: unknown, campo: string, max: number): string | null {
  return opcional(v, (x) => texto(x, campo, max));
}

// Formato de placa del contrato.
function placaValida(v: unknown): string {
  const p = texto(v, 'placa', 10).toUpperCase();
  if (!/^[A-Z0-9]{5,7}$/.test(p)) throw new BadRequestException('placa debe tener entre 5 y 7 letras o números');
  return p;
}

// RF-01: al registrar, se crean sus posiciones desde la plantilla de su configuración. También lo usa el conector de Claude (RF-45).
export async function registrarVehiculo(db: DbService, sesion: Sesion, body: unknown) {
  exigirRol(sesion, [...EDITAR]);
  if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los datos del vehículo');
  const t = unoDe(body.tipo, 'tipo', TIPOS);
  const placa = placaValida(body.placa);
  const anio = body.anio === undefined || body.anio === null ? null : entero(body.anio, 'anio', 1950, 2100);
  const configuracion = opcionalTexto(body.configuracion, 'configuracion', 20);
  const kmInicial = body.km_inicial === undefined ? 0 : entero(body.km_inicial, 'km_inicial', 0, 2_000_000_000);

  return db.registrar(sesion, async (c) => {
    const insertado = await traducirErrorDb(() => c.query(
      `INSERT INTO tt.vehiculos (id, empresa_id, tipo, placa, marca, modelo, anio, vin, configuracion, creado_por, suspension, combustible, frenos, motor)
       VALUES (coalesce($10::uuid, tt.uuid_v7()), $1, $2, $3, $4, $5, $6, $7, $8, $9, $11, $12, $13, $14)
       RETURNING id, tipo, placa, marca, modelo, anio, vin, configuracion, km_actual, horas_actual, activo, conductor_id, suspension, combustible, frenos, motor`,
      [sesion.empresaId, t, placa, opcionalTexto(body.marca, 'marca', 60), opcionalTexto(body.modelo, 'modelo', 60),
       anio, opcionalTexto(body.vin, 'vin', 40), configuracion, sesion.usuarioId, idOpcional(body.id),
       body.suspension === undefined ? 'ballesta' : suspensionValida(body.suspension),
       body.combustible === undefined ? 'diesel' : combustibleValido(body.combustible),
       body.frenos === undefined ? 'aire' : frenosValidos(body.frenos),
       opcionalTexto(body.motor, 'motor', 60)],
    ));
    const vehiculo = insertado.rows[0];
    if (kmInicial > 0) {
      await c.query(
        `INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, fuente, leido_en, creado_por)
         VALUES ($1, $2, $3, 'manual', now(), $4)`,
        [sesion.empresaId, vehiculo.id, kmInicial, sesion.usuarioId],
      );
    }
    if (configuracion) {
      await traducirErrorDb(() => c.query('SELECT tt.instanciar_posiciones($1)', [vehiculo.id]));
    }
    await c.query('SELECT tt.programar_iniciales($1)', [vehiculo.id]); // RF-13
    return { ...vehiculo, km_actual: kmInicial };
  });
}

@Controller('vehiculos')
export class VehiculosController {
  constructor(private readonly db: DbService) {}

  @Get()
  async listar(@SesionActual() sesion: Sesion, @Query('activo') activo?: string, @Query('pagina') pagina?: string) {
    exigirRol(sesion, [...VER]);
    // Como en el contrato: activo=true (por defecto) lista los activos y activo=false, los dados de baja.
    if (activo !== undefined && activo !== 'true' && activo !== 'false') {
      throw new BadRequestException('activo debe ser true o false');
    }
    const activos = activo !== 'false';
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `SELECT id, tipo, placa, marca, modelo, anio, vin, configuracion, km_actual, horas_actual, activo, conductor_id, suspension, combustible, frenos, motor
         FROM tt.vehiculos WHERE activo = $1 AND ($2::text IS NULL OR placa > $2::text)
         ORDER BY placa LIMIT ${POR_PAGINA + 1}`,
        [activos, leerCursor(pagina)],
      );
      return paginar(r.rows, 'placa');
    });
  }

  @Get(':id')
  async ver(@SesionActual() sesion: Sesion, @Param('id') id: string) {
    exigirRol(sesion, [...VER]);
    const vehiculoId = uuid(id, 'id');
    return this.db.enSesion(sesion, async (c) => {
      const r = await c.query(
        `SELECT id, tipo, placa, marca, modelo, anio, vin, configuracion, km_actual, horas_actual, activo, conductor_id, suspension, combustible, frenos, motor
         FROM tt.vehiculos WHERE id = $1`,
        [vehiculoId],
      );
      if (r.rowCount === 0) throw new NotFoundException('El vehículo no existe en su empresa');
      const posiciones = await c.query(
        `SELECT pos.id, pos.codigo, pos.nombre, pos.sistema, pos.tipo, pos.eje, pos.lado, pos.padre_id, e.estado,
                CASE WHEN p.id IS NOT NULL THEN jsonb_build_object(
                  'id', p.id, 'tipo_pieza_id', p.tipo_pieza_id, 'codigo', p.codigo, 'marca', p.marca,
                  'referencia', p.referencia, 'proveedor_id', p.proveedor_id, 'lote', p.lote,
                  'costo_cop', p.costo_cop, 'fecha_compra', p.fecha_compra, 'estado', p.estado) END AS pieza_instalada
         FROM tt.posiciones pos
         JOIN tt.estado_posiciones e ON e.posicion_id = pos.id
         LEFT JOIN tt.instalaciones i ON i.posicion_id = pos.id AND i.hasta IS NULL AND NOT i.por_revisar
         LEFT JOIN tt.piezas p ON p.id = i.pieza_id
         WHERE pos.vehiculo_id = $1 ORDER BY pos.codigo`,
        [vehiculoId],
      );
      return { ...r.rows[0], posiciones: posiciones.rows };
    });
  }

  @Post()
  @HttpCode(201)
  crear(@SesionActual() sesion: Sesion, @Body() body: unknown) {
    return registrarVehiculo(this.db, sesion, body);
  }

  @Patch(':id')
  async editar(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    exigirRol(sesion, [...EDITAR]);
    const vehiculoId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con los campos a cambiar');
    camposPermitidos(body, CAMPOS_EDITABLES);

    const valores: Record<string, unknown> = {};
    if ('placa' in body) valores.placa = placaValida(body.placa);
    if ('marca' in body) valores.marca = opcionalTexto(body.marca, 'marca', 60);
    if ('modelo' in body) valores.modelo = opcionalTexto(body.modelo, 'modelo', 60);
    if ('anio' in body) valores.anio = body.anio === null ? null : entero(body.anio, 'anio', 1950, 2100);
    if ('vin' in body) valores.vin = opcionalTexto(body.vin, 'vin', 40);
    if ('activo' in body) {
      if (typeof body.activo !== 'boolean') throw new BadRequestException('activo debe ser true o false');
      valores.activo = body.activo;
    }

    if ('suspension' in body) valores.suspension = suspensionValida(body.suspension);
    if ('combustible' in body) valores.combustible = combustibleValido(body.combustible);
    if ('frenos' in body) valores.frenos = frenosValidos(body.frenos);
    if ('motor' in body) valores.motor = opcionalTexto(body.motor, 'motor', 60);
    if ('configuracion' in body) valores.configuracion = texto(body.configuracion, 'configuracion', 20);
    // RF-22: el conductor solo ve este vehículo y su remolque. La base comprueba que sea un conductor activo.
    if ('conductor_id' in body) valores.conductor_id = opcional(body.conductor_id, (x) => uuid(x, 'conductor_id'));

    const claves = Object.keys(valores);
    const asignaciones = claves.map((k, i) => `${k} = $${i + 2}`).join(', ');
    return this.db.registrar(sesion, async (c) => {
      const r = await traducirErrorDb(() => c.query(
        `UPDATE tt.vehiculos SET ${asignaciones}, actualizado_en = now() WHERE id = $1
         RETURNING id, tipo, placa, marca, modelo, anio, vin, configuracion, km_actual, horas_actual, activo, conductor_id, suspension, combustible, frenos, motor`,
        [vehiculoId, ...claves.map((k) => valores[k])],
      ));
      if (r.rowCount === 0) throw new NotFoundException('El vehículo no existe en su empresa');
      return r.rows[0];
    });
  }

  // RF-03 en línea: el kilometraje nunca baja. Sin conexión, el celular manda la lectura por /sync/push y
  // la base la deja para revisión (por_revisar) con una alerta; aquí, con conexión, se rechaza.
  @Post(':id/km')
  @HttpCode(200)
  async registrarKm(@SesionActual() sesion: Sesion, @Param('id') id: string, @Body() body: unknown) {
    const vehiculoId = uuid(id, 'id');
    if (!esObjeto(body)) throw new BadRequestException('Se esperaba un objeto con km');
    const km = entero(body.km, 'km', 0, 2_000_000_000);
    const horas = opcional(body.horas, (x) => entero(x, 'horas', 0, 1_000_000)); // horas de motor (RF-13)

    return this.db.registrar(sesion, async (c) => {
      const v = await c.query('SELECT tipo, km_actual, horas_actual FROM tt.vehiculos WHERE id = $1 FOR UPDATE', [vehiculoId]);
      if (v.rowCount === 0) throw new NotFoundException('El vehículo no existe en su empresa');
      exigirRol(sesion, ['conductor', 'tecnico', 'jefe_taller', 'administrador']);
      if (!['tecnico', 'jefe_taller', 'administrador'].includes(sesion.rol)) {
        const suyo = await c.query('SELECT 1 FROM tt.vehiculos_de_conductor($1) x WHERE x = $2', [sesion.usuarioId, vehiculoId]);
        if (suyo.rowCount === 0) throw new ForbiddenException('Este vehículo no está a su cargo');
      }
      const vigente: number = v.rows[0].km_actual;
      if (km < vigente) {
        throw new ConflictException(
          `El kilometraje ${km} es menor al vigente (${vigente}). Revise el dato antes de guardarlo.`,
        );
      }
      const horasVigentes: number | null = v.rows[0].horas_actual;
      if (horas !== null && v.rows[0].tipo === 'remolque') {
        throw new BadRequestException('Un remolque no tiene horas de motor');
      }
      if (horas !== null && horasVigentes !== null && horas < horasVigentes) {
        throw new ConflictException(`Las horas ${horas} son menores a las vigentes (${horasVigentes}). Revise el dato antes de guardarlo.`);
      }
      await c.query(
        `INSERT INTO tt.lecturas_km (empresa_id, vehiculo_id, km, horas, fuente, leido_en, creado_por)
         VALUES ($1, $2, $3, $4, 'manual', now(), $5)`,
        [sesion.empresaId, vehiculoId, km, horas, sesion.usuarioId],
      );
      return { km_actual: km, horas_actual: horas ?? horasVigentes };
    });
  }
}
