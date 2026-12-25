import { Readable } from 'node:stream';
import { All, Controller, HttpException, Inject, Logger, Req, Res } from '@nestjs/common';
import { createMcpHandler, McpServer } from '@modelcontextprotocol/server';
import { z } from 'zod';
import { Publico, Sesion } from '../auth/sesion';
import { exigirRol } from '../comun/roles';
import { CONFIG, Config } from '../config';
import { DbService } from '../db/db.service';
import { registrarVehiculo } from '../vehiculos/vehiculos.controller';
import { ConectorService } from './conector.service';

// Lo que el Claude del usuario puede hacer en Tractotag (RF-45). Nada edita ni borra.

const EJES = { tractocamion: ['3S2'], camion: ['C2', 'C2S', 'C3'], bus: ['B2', 'B2S', 'B3'], remolque: ['3S2', 'S3'] } as const;
const vehiculo = z.object({
  tipo: z.enum(['tractocamion', 'camion', 'bus', 'remolque']),
  placa: z.string().describe('De 5 a 7 letras o números, sin espacios ni guiones'),
  suspension: z.enum(['ballesta', 'neumatica']).optional().describe('Trasera. Obligatoria: si el archivo no la trae, pregunte'),
  km: z.number().int().min(0).max(2_000_000_000).optional().describe('Kilometraje actual. Obligatorio salvo en remolques'),
  combustible: z.enum(['diesel', 'gas', 'gasolina']).optional().describe('Obligatorio salvo en remolques'),
  configuracion: z.enum(['3S2', 'S3', 'C2', 'C2S', 'C3', 'B2', 'B2S', 'B3']).optional().describe(
    'Obligatoria en camión (C2: 2 ejes con llantas dobles atrás, C2S: 2 ejes con sencillas atrás, C3: 3 ejes) y en bus (B2, B2S, B3, con el mismo sentido) y en remolque (3S2: 2 ejes, S3: 3 ejes). En tractocamión no hace falta'),
  frenos: z.enum(['aire', 'hidraulico']).optional().describe('Obligatorios en camión y bus'),
  marca: z.string().max(60).optional(),
  modelo: z.string().max(60).optional().describe('Línea, por ejemplo T800'),
  anio: z.number().int().min(1950).max(2100).optional(),
  vin: z.string().max(40).optional(),
  motor: z.string().max(60).optional(),
});
type Vehiculo = z.infer<typeof vehiculo>;

function faltan(v: Vehiculo): string[] {
  const camionOBus = v.tipo === 'camion' || v.tipo === 'bus';
  return [
    !v.suspension && 'suspension',
    v.tipo !== 'remolque' && v.km === undefined && 'km',
    v.tipo !== 'remolque' && !v.combustible && 'combustible',
    v.tipo !== 'tractocamion' && !v.configuracion && 'configuracion',
    camionOBus && !v.frenos && 'frenos',
  ].filter((x) => x !== false);
}

const INSTRUCCIONES = `Tractotag lleva el mantenimiento de tractocamiones, camiones, buses y remolques.
Para registrar una flota desde un archivo: lea el archivo, llame a ver_cuenta y a listar_vehiculos, muestre a la persona la lista de lo que va a registrar en cuál empresa, pregunte los datos obligatorios que falten y registre solo cuando ella confirme.
No suponga suspensión, frenos, ejes ni combustible: deciden qué piezas se controlan. Si toda la flota es igual, una sola respuesta sirve para todos.
No envíe nombres, documentos ni teléfonos de personas: Tractotag no los pide aquí.`;

@Publico()
@Controller()
export class McpController {
  private readonly log = new Logger('Conector');
  private readonly atender = createMcpHandler((ctx) => this.servidor(ctx.authInfo!.extra!.sesion as Sesion), {
    responseMode: 'json',
    onerror: (e) => this.log.warn(e.message),
  });

  constructor(private readonly db: DbService, private readonly conector: ConectorService, @Inject(CONFIG) private readonly config: Config) {}

  @All('mcp')
  async mcp(@Req() req: any, @Res() res: any) {
    const origen = req.headers.origin;
    if (origen && origen !== 'https://claude.ai' && origen !== this.config.urlPublica) return res.status(403).send();
    const token = /^Bearer (\S+)$/i.exec(req.headers.authorization ?? '')?.[1];
    const sesion = await this.conector.sesion(token);
    if (!sesion) {
      const datos = `resource_metadata="${this.config.urlPublica}/.well-known/oauth-protected-resource/mcp", scope="flota"`;
      return res.status(401).header('www-authenticate', `Bearer ${token ? 'error="invalid_token", ' : ''}${datos}`).send({ error: 'invalid_token' });
    }
    const corte = new AbortController();
    res.raw.on('close', () => corte.abort());
    const headers = new Headers();
    for (const [k, v] of Object.entries(req.headers)) if (typeof v === 'string' && k !== 'content-length') headers.set(k, v);
    const r = await this.atender.fetch(
      new Request(this.conector.recurso, { method: req.method, headers, signal: corte.signal, ...(req.method === 'POST' ? { body: JSON.stringify(req.body ?? null) } : {}) }),
      { authInfo: { token: token!, clientId: 'claude', scopes: ['flota'], extra: { sesion } } },
    );
    res.status(r.status);
    r.headers.forEach((v, k) => res.header(k, v));
    return res.send(r.body ? Readable.fromWeb(r.body as any) : undefined);
  }

  private servidor(sesion: Sesion): McpServer {
    const s = new McpServer({ name: 'tractotag', title: 'Tractotag', version: '1.0.0' }, { instructions: INSTRUCCIONES });

    s.registerTool('ver_cuenta', {
      title: 'Ver la cuenta',
      description: 'Dice a qué empresa de Tractotag está conectado, el plan, cuántos vehículos activos hay y si puede registrar más.',
      annotations: { readOnlyHint: true, openWorldHint: false },
    }, () => this.responder(sesion, () => this.cuenta(sesion)));

    s.registerTool('listar_vehiculos', {
      title: 'Ver la flota',
      description: 'Lista los vehículos activos de la empresa, 200 por vez. Úsela antes de registrar, para no repetir placas.',
      inputSchema: z.object({ despues_de: z.string().max(10).optional().describe('Para seguir: el valor de "siguiente" de la respuesta anterior') }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    }, ({ despues_de }) => this.responder(sesion, () => this.db.enSesion(sesion, async (c) => {
      const f = (await c.query(
        `SELECT placa, tipo::text, marca, modelo, anio, km_actual AS km, configuracion FROM tt.vehiculos
         WHERE activo AND ($1::text IS NULL OR placa > $1::text) ORDER BY placa LIMIT 201`, [despues_de ?? null])).rows;
      return { vehiculos: f.slice(0, 200), siguiente: f.length > 200 ? f[199].placa : null };
    })));

    s.registerTool('registrar_vehiculos', {
      title: 'Registrar vehículos',
      description: 'Registra hasta 50 vehículos en la empresa conectada y dice qué pasó con cada uno. Se queda en la cuenta: cada vehículo activo '
        + 'cuenta para lo que paga la empresa, y desde aquí no se puede borrar. Muestre antes la lista a la persona y espere su confirmación. '
        + 'Una placa que ya existe no se repite ni se cambia, así que se puede reintentar.',
      inputSchema: z.object({ vehiculos: z.array(vehiculo).min(1).max(50) }),
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: true, openWorldHint: false },
    }, ({ vehiculos }) => this.responder(sesion, () => this.registrar(sesion, vehiculos)));

    return s;
  }

  private cuenta(sesion: Sesion) {
    return this.db.enSesion(sesion, async (c) => {
      const e = (await c.query(
        `SELECT nombre, plan, (SELECT count(*)::int FROM tt.vehiculos WHERE activo) AS activos FROM tt.empresas WHERE id = $1`, [sesion.empresaId])).rows[0];
      const limitada = this.config.cobros && (await c.query('SELECT estado FROM tt.estado_cuenta()')).rows[0].estado === 'limitada';
      return {
        empresa: e.nombre, plan: e.plan, vehiculos_activos: e.activos, puede_registrar: !limitada,
        ...(limitada ? { motivo: 'La cuenta tiene un pago pendiente' } : {}),
        ...(e.plan === 'individual' ? { limite: 'Un tractocamión y hasta 5 remolques' } : {}),
      };
    });
  }

  private async registrar(sesion: Sesion, vehiculos: Vehiculo[]) {
    const limpia = (p: string) => p.toUpperCase().replace(/[\s-]/g, '');
    const previas = new Map<string, boolean>(await this.db.enSesion(sesion, async (c) => (await c.query(
      'SELECT placa, activo FROM tt.vehiculos WHERE placa = ANY($1)', [vehiculos.map((v) => limpia(v.placa))])).rows.map((f): [string, boolean] => [f.placa, f.activo])));
    const resultados: { placa: string; resultado: 'registrado' | 'ya_existia' | 'rechazado'; motivo?: string }[] = [];
    // Uno por uno: el que falla no impide los demás.
    for (const v of vehiculos) {
      const placa = limpia(v.placa);
      if (previas.has(placa)) {
        resultados.push({ placa, resultado: 'ya_existia', ...(previas.get(placa) ? {} : { motivo: 'Está dado de baja. Se reactiva desde la app' }) });
        continue;
      }
      const falta = faltan(v);
      if (falta.length > 0) {
        resultados.push({ placa, resultado: 'rechazado', motivo: `Falta: ${falta.join(', ')}. Pregúntele a la persona` });
        continue;
      }
      const ejes: readonly string[] = EJES[v.tipo];
      if (v.configuracion && !ejes.includes(v.configuracion)) {
        resultados.push({ placa, resultado: 'rechazado', motivo: `Para ${v.tipo}, configuracion debe ser ${ejes.join(', ')}` });
        continue;
      }
      if (v.tipo === 'tractocamion' && v.combustible === 'gasolina') {
        resultados.push({ placa, resultado: 'rechazado', motivo: 'Un tractocamión es diésel o a gas. Revise el combustible' });
        continue;
      }
      const remolque = v.tipo === 'remolque';
      try {
        await registrarVehiculo(this.db, sesion, {
          tipo: v.tipo, placa, suspension: v.suspension, marca: v.marca || undefined, modelo: v.modelo || undefined, anio: v.anio, vin: v.vin || undefined,
          configuracion: ejes.length === 1 ? ejes[0] : v.configuracion,
          ...(remolque ? {} : { km_inicial: v.km, combustible: v.combustible, motor: v.motor || undefined }),
          ...(v.tipo === 'camion' || v.tipo === 'bus' ? { frenos: v.frenos } : {}),
        });
        previas.set(placa, true);
        resultados.push({ placa, resultado: 'registrado' });
      } catch (e) {
        resultados.push({ placa, resultado: 'rechazado', motivo: this.explicar(e) });
      }
    }
    return { registrados: resultados.filter((r) => r.resultado === 'registrado').length, resultados };
  }

  private async responder(sesion: Sesion, fn: () => Promise<object>) {
    try {
      exigirRol(sesion, ['jefe_taller', 'administrador']);
      return { content: [{ type: 'text' as const, text: JSON.stringify(await fn()) }] };
    } catch (e) {
      return { isError: true, content: [{ type: 'text' as const, text: this.explicar(e) }] };
    }
  }

  // Solo se cuentan los errores pensados para la persona; el resto queda en el registro del servidor.
  private explicar(e: any): string {
    if (e instanceof HttpException || /^TT\d{3}$/.test(e?.code ?? '')) return e.message;
    this.log.error(e?.stack ?? String(e));
    return 'No se pudo completar. Intente de nuevo en unos minutos.';
  }
}
