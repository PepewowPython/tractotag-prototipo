import { Injectable, Logger } from '@nestjs/common';
import * as ExcelJS from 'exceljs';
import PDFDocument from 'pdfkit';
import { AlmacenService } from '../archivos/almacen.service';
import { Sesion } from '../auth/sesion';
import { DbService } from '../db/db.service';

const MAX_FILAS = 5000;
const MAX_FOTOS = 60;
const TIPOS: Record<string, string> = { cambio_pieza: 'Cambio de pieza', tarea: 'Mantenimiento', inspeccion: 'Inspección' };
const RESULTADOS: Record<string, string> = { aprobado: 'Aprobado', observacion: 'Con observación', rechazado: 'Rechazado' };

interface Fila {
  id: string; fecha: string; km: number; trabajo: string; posicion: string; resultado: string;
  responsable: string; detalle: string; anulado: boolean; fotos: string[];
}
interface Novedad { fecha: string; km: number | null; descripcion: string; reporta: string; estado: string }
interface Repuesto { clase: string; repuesto: string; posicion: string; km: number; referencia: number | null }
interface Datos { repuestos: Repuesto[]; novedades: Novedad[]; empresa: string; nit: string | null; placa: string; vehiculo: string; km: number; periodo: string; generado: string; filas: Fila[] }

interface Gasto { fecha: string; placa: string; clase: string; marca: string; referencia: string; codigo: string; proveedor: string; costo: number | null }
interface Suma { nombre: string; costo: number; repuestos: number; sinPrecio: number }
interface Costos {
  empresa: string; nit: string | null; periodo: string; generado: string; detalle: Gasto[];
  vehiculos: (Suma & { km: number; cadaMil: number | null })[]; grupos: [string, Suma[]][];
}
interface Compra {
  fecha: string; factura: string; proveedor: string; nit: string; clase: string; marca: string; referencia: string; codigo: string;
  placa: string; costo: number | null; soporte: string; pago: string;
}
// CAM-29: una factura de compra con lo que se pagó en ella, repuestos y gastos.
interface Factura {
  fecha: string; numero: string; proveedor: string; nit: string; soporte: string; codigo: string; subtotal: number | null; iva: number | null;
  total: number | null; pago: string; retencion: number | null; repuestos: number; gastos: number; efectivoAlto: boolean;
}
interface DeProveedor { nombre: string; nit: string; costo: number; repuestos: number }
interface Compras {
  empresa: string; nit: string | null; periodo: string; generado: string; detalle: Compra[]; proveedores: DeProveedor[];
  total: number; faltan: [string, number][]; facturas: Factura[];
}
interface Linea {
  clase: string; marca: string | null; referencia: string | null; codigo: string | null; esperada: number; contada: number;
  valor: number; sin_precio: number; motivo: string | null; costoFaltante: number;
}
interface Inventario {
  empresa: string; nit: string | null; generado: string; fecha: string; contado: string; nota: string | null; anulado: string | null;
  lineas: Linea[]; valor: number; sinPrecio: number; faltan: number; sobran: number; valorFaltante: number;
}
type Columna = [string, number];

const NO_ES_OFICIAL = 'Es una lista para el contador, no un documento de la DIAN. Tractotag no envía nada a la DIAN.';
// Los nombres que ve el contador. Las llaves son las de tt.facturas_compra.
export const SOPORTES: Record<string, string> = {
  factura_electronica: 'Factura electrónica', pos_electronico: 'POS electrónico', documento_soporte: 'Documento soporte',
  cuenta_de_cobro: 'Cuenta de cobro', ninguno: 'Sin soporte',
};
export const PAGOS: Record<string, string> = {
  efectivo: 'Efectivo', transferencia: 'Transferencia', tarjeta: 'Tarjeta', cheque: 'Cheque', credito: 'A crédito',
};
const NO_ES_ACTA = 'Es el conteo de la bodega, no un documento de la DIAN ni un acta de destrucción. El contador decide qué se puede deducir y qué pasa con el IVA de lo que falta.';
// Un renglón puede juntar cientos de repuestos, cada uno con su código: la celda de Excel tiene un tope y la hoja del PDF también.
const cortar = (t: string | null, n: number) => (t && t.length > n ? `${t.slice(0, n)}…` : t);
const conSigno = (n: number) => (n > 0 ? `+${n}` : `${n}`);
const faltantes = (d: Compras) => {
  const x = d.faltan.filter(([, n]) => n > 0).map(([que, n]) => `${n} ${que}`);
  return x.length ? `Por completar: ${x.join('; ')}.` : '';
};

const periodoDe = (r: { desde: string | null; hasta: string | null }) =>
  (r.desde || r.hasta ? `${r.desde ?? 'el inicio'} a ${r.hasta ?? 'hoy'}` : 'todo el historial');

export const rutaReporte = (r: { id: string; empresa_id: string; formato: string }) => `${r.empresa_id}/reportes/${r.id}.${r.formato}`;

@Injectable()
export class ReportesService {
  private readonly log = new Logger('Reportes');
  private cola: Promise<void> = Promise.resolve();

  constructor(private readonly db: DbService, private readonly almacen: AlmacenService) {}

  // Uno a la vez, para que un reporte grande no deje sin memoria a las demás peticiones.
  encolar(sesion: Sesion, id: string): void {
    this.cola = this.cola.then(() => this.procesar(sesion, id)).catch((e) => this.log.error(e?.stack ?? String(e)));
  }

  private async procesar(sesion: Sesion, id: string): Promise<void> {
    const marcar = (estado: string) => this.db.enSesion(sesion, (c) => c.query(
      `UPDATE tt.reportes SET estado = $2, terminado_en = CASE WHEN $2 IN ('listo', 'fallido') THEN now() END
       WHERE id = $1 RETURNING *`, [id, estado]));
    const r = (await marcar('procesando')).rows[0];
    try {
      let archivo: Buffer;
      if (r.tipo === 'costos') {
        const datos = await this.leerCostos(sesion, r);
        archivo = r.formato === 'pdf' ? await this.pdfCostos(datos) : await this.excelCostos(datos);
      } else if (r.tipo === 'compras') {
        const datos = await this.leerCompras(sesion, r);
        archivo = r.formato === 'pdf' ? await this.pdfCompras(datos) : await this.excelCompras(datos);
      } else if (r.tipo === 'inventario') {
        const datos = await this.leerInventario(sesion, r);
        archivo = r.formato === 'pdf' ? await this.pdfInventario(datos) : await this.excelInventario(datos);
      } else {
        const datos = await this.leer(sesion, r);
        archivo = r.formato === 'pdf' ? await this.pdf(datos) : await this.excel(datos);
      }
      await this.almacen.guardar(rutaReporte(r), archivo);
      await marcar('listo');
    } catch (e: any) {
      this.log.error(e?.stack ?? String(e));
      await marcar('fallido');
    }
  }

  private async leer(sesion: Sesion, r: any): Promise<Datos> {
    return this.db.enSesion(sesion, async (c) => {
      const v = (await c.query(
        `SELECT e.nombre AS empresa, e.nit, e.zona_horaria, v.placa, v.km_actual,
                concat_ws(' ', v.marca, v.modelo, v.anio) AS vehiculo,
                to_char(now() AT TIME ZONE e.zona_horaria, 'YYYY-MM-DD HH24:MI') AS generado
         FROM tt.vehiculos v JOIN tt.empresas e ON e.id = v.empresa_id WHERE v.id = $1`, [r.vehiculo_id])).rows[0];
      const filas = (await c.query(
        `SELECT i.id, to_char(i.realizado_en AT TIME ZONE $4, 'YYYY-MM-DD HH24:MI') AS fecha, i.km, i.tipo, p.nombre AS plantilla,
                pos.codigo AS posicion, i.resultado, u.nombre AS responsable, i.mediciones, i.observaciones,
                i.motivo_anulacion, i.anulado_por IS NOT NULL AS anulado,
                concat_ws(' ', ps.marca, ps.referencia, ps.codigo) AS sale, concat_ws(' ', pe.marca, pe.referencia, pe.codigo) AS entra,
                ARRAY(SELECT f.ruta FROM tt.fotos f WHERE f.intervencion_id = i.id AND f.subida ORDER BY f.tomada_en) AS fotos
         FROM tt.intervenciones i
         JOIN tt.usuarios u ON u.id = i.realizado_por
         LEFT JOIN tt.posiciones pos ON pos.id = i.posicion_id
         LEFT JOIN tt.tareas_programadas t ON t.id = i.tarea_id LEFT JOIN tt.plantillas_tarea p ON p.id = t.plantilla_id
         LEFT JOIN tt.piezas ps ON ps.id = i.pieza_sale_id LEFT JOIN tt.piezas pe ON pe.id = i.pieza_entra_id
         WHERE i.vehiculo_id = $1 AND ($2::date IS NULL OR i.realizado_en >= $2::date::timestamp AT TIME ZONE $4)
           AND ($3::date IS NULL OR i.realizado_en < ($3::date + 1)::timestamp AT TIME ZONE $4)
         ORDER BY i.realizado_en DESC, i.id DESC LIMIT ${MAX_FILAS + 1}`,
        [r.vehiculo_id, r.desde, r.hasta, v.zona_horaria])).rows;
      // Un reporte de auditoría incompleto sin avisar sería peor que ninguno.
      if (filas.length > MAX_FILAS) throw new Error(`Más de ${MAX_FILAS} registros: hay que pedir un período más corto`);
      // HU-20: lo que reportó el conductor también es evidencia para la auditoría PESV.
      const novedades = (await c.query(
        `SELECT to_char(n.reportado_en AT TIME ZONE $4, 'YYYY-MM-DD HH24:MI') AS fecha, n.km, n.descripcion, u.nombre AS reporta,
                CASE n.estado WHEN 'cerrada' THEN 'Atendida' WHEN 'en_proceso' THEN 'En proceso' ELSE 'Abierta' END AS estado
         FROM tt.novedades n JOIN tt.usuarios u ON u.id = n.reportado_por
         WHERE n.vehiculo_id = $1 AND ($2::date IS NULL OR n.reportado_en >= $2::date::timestamp AT TIME ZONE $4)
           AND ($3::date IS NULL OR n.reportado_en < ($3::date + 1)::timestamp AT TIME ZONE $4)
         ORDER BY n.reportado_en DESC, n.id DESC LIMIT ${MAX_FILAS + 1}`,
        [r.vehiculo_id, r.desde, r.hasta, v.zona_horaria])).rows;
      if (novedades.length > MAX_FILAS) throw new Error(`Más de ${MAX_FILAS} novedades: hay que pedir un período más corto`);
      // RF-33: lo que lleva puesto y cuánto ha rodado frente a lo que suele durar su clase.
      const repuestos = (await c.query(
        `SELECT tp.nombre AS clase, concat_ws(' ', p.marca, p.referencia, p.codigo) AS repuesto, pos.nombre AS posicion,
                greatest(v.km_actual - i.km_desde, 0) AS km, tp.vida_util_km AS referencia
         FROM tt.instalaciones i JOIN tt.piezas p ON p.id = i.pieza_id JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
         JOIN tt.posiciones pos ON pos.id = i.posicion_id JOIN tt.vehiculos v ON v.id = pos.vehiculo_id
         WHERE pos.vehiculo_id = $1 AND i.hasta IS NULL AND NOT i.por_revisar ORDER BY tp.nombre, pos.eje, pos.nombre`,
        [r.vehiculo_id])).rows;
      return {
        repuestos, novedades, empresa: v.empresa, nit: v.nit, placa: v.placa, vehiculo: v.vehiculo, km: v.km_actual, generado: v.generado,
        periodo: periodoDe(r),
        filas: filas.map((f): Fila => ({
          id: f.id, fecha: f.fecha, km: f.km, trabajo: f.plantilla ?? TIPOS[f.tipo], posicion: f.posicion ?? 'Vehículo',
          resultado: RESULTADOS[f.resultado] ?? '', responsable: f.responsable, anulado: f.anulado,
          detalle: [
            f.anulado && `Anulado: ${f.motivo_anulacion}`, f.sale && `Sale: ${f.sale}`, f.entra && `Entra: ${f.entra}`,
            ...Object.entries(f.mediciones ?? {}).map(([k, x]) => `${k.replace(/_/g, ' ')}: ${x}`), f.observaciones,
          ].filter(Boolean).join('. '),
          fotos: r.incluir_fotos ? f.fotos : [],
        })),
      };
    });
  }

  private async excel(d: Datos): Promise<Buffer> {
    const libro = new ExcelJS.Workbook();
    const h = libro.addWorksheet('Historial', { views: [{ state: 'frozen', ySplit: 4 }] });
    h.addRow([`Historial de mantenimiento ${d.placa}`]).font = { bold: true, size: 14 };
    h.addRow([`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}. ${d.vehiculo}. Período: ${d.periodo}. Generado: ${d.generado}`]);
    h.addRow([]);
    h.addRow(['Fecha', 'Km', 'Trabajo', 'Posición', 'Resultado', 'Responsable', 'Detalle', 'Anulado', 'Id']).font = { bold: true };
    for (const f of d.filas) {
      h.addRow([f.fecha, f.km, f.trabajo, f.posicion, f.resultado, f.responsable, f.detalle, f.anulado ? 'Sí' : 'No', f.id]);
    }
    [17, 11, 30, 18, 16, 24, 60, 9, 38].forEach((w, i) => { h.getColumn(i + 1).width = w; });
    h.getColumn(2).numFmt = '#,##0';
    h.autoFilter = { from: 'A4', to: 'I4' };
    const n = libro.addWorksheet('Novedades', { views: [{ state: 'frozen', ySplit: 1 }] });
    n.addRow(['Fecha', 'Km', 'Qué se reportó', 'Quién', 'Estado']).font = { bold: true };
    for (const x of d.novedades) n.addRow([x.fecha, x.km, x.descripcion, x.reporta, x.estado]);
    [17, 11, 70, 26, 14].forEach((w, i) => { n.getColumn(i + 1).width = w; });
    n.getColumn(2).numFmt = '#,##0';
    const p = libro.addWorksheet('Repuestos instalados', { views: [{ state: 'frozen', ySplit: 1 }] });
    p.addRow(['Clase', 'Repuesto', 'Posición', 'Km rodados', 'Suele durar (km)', 'Usado']).font = { bold: true };
    for (const x of d.repuestos) p.addRow([x.clase, x.repuesto, x.posicion, x.km, x.referencia, x.referencia ? x.km / x.referencia : null]);
    [28, 34, 38, 13, 17, 9].forEach((w, i) => { p.getColumn(i + 1).width = w; });
    [4, 5].forEach((i) => { p.getColumn(i).numFmt = '#,##0'; });
    p.getColumn(6).numFmt = '0%';
    return Buffer.from(await libro.xlsx.writeBuffer());
  }

  /** Hoja carta con una tabla que repite su encabezado en cada página. */
  private hoja(titulo: string, pie: string) {
    const doc = new PDFDocument({ size: 'LETTER', margin: 40, bufferPages: true, info: { Title: titulo } });
    const partes: Buffer[] = [];
    doc.on('data', (p: Buffer) => partes.push(p));
    const fin = new Promise<void>((si, no) => { doc.on('end', si); doc.on('error', no); });

    const ancho = doc.page.width - 80;
    const abajo = doc.page.height - 60;
    const fila = (cols: Columna[], textos: string[], negrita: boolean) => {
      doc.font(negrita ? 'Helvetica-Bold' : 'Helvetica').fontSize(8).fillColor('#1B1F1D');
      const alto = Math.max(...textos.map((t, i) => doc.heightOfString(t || ' ', { width: cols[i][1] - 6 }))) + 8;
      if (doc.y + alto > abajo) { doc.addPage(); if (!negrita) fila(cols, cols.map((c) => c[0]), true); }
      const y = doc.y;
      doc.font(negrita ? 'Helvetica-Bold' : 'Helvetica').fontSize(8);
      let x = 40;
      textos.forEach((t, i) => { doc.text(t, x, y + 4, { width: cols[i][1] - 6 }); x += cols[i][1]; });
      doc.moveTo(40, y + alto).lineTo(40 + ancho, y + alto).lineWidth(0.5).strokeColor('#D7DBD8').stroke();
      doc.x = 40;
      doc.y = y + alto;
    };
    const terminar = async (): Promise<Buffer> => {
      const { count } = doc.bufferedPageRange();
      for (let i = 0; i < count; i++) {
        doc.switchToPage(i);
        doc.page.margins.bottom = 0; // el pie va en el margen; si no, pdfkit agregaría otra página
        doc.font('Helvetica').fontSize(8).fillColor('#56605B')
          .text(`Tractotag. ${pie}. Página ${i + 1} de ${count}`, 40, doc.page.height - 36, { width: ancho, lineBreak: false });
      }
      doc.end();
      await fin;
      return Buffer.concat(partes);
    };
    return { doc, ancho, abajo, fila, terminar };
  }

  private async pdf(d: Datos): Promise<Buffer> {
    const { doc, ancho, abajo, fila, terminar } = this.hoja(`Historial ${d.placa}`, d.placa);
    const COLUMNAS: [string, number, (f: Fila) => string][] = [
      ['Fecha', 62, (f) => f.fecha], ['Km', 48, (f) => f.km.toLocaleString('es-CO')], ['Trabajo', 104, (f) => f.trabajo],
      ['Posición', 72, (f) => f.posicion], ['Resultado', 60, (f) => (f.anulado ? 'Anulado' : f.resultado)],
      ['Responsable', 76, (f) => f.responsable], ['Detalle', ancho - 422, (f) => f.detalle],
    ];
    const cols = COLUMNAS.map((c): Columna => [c[0], c[1]]);

    doc.font('Helvetica-Bold').fontSize(18).fillColor('#1B1F1D').text(`Historial de mantenimiento ${d.placa}`);
    doc.font('Helvetica').fontSize(10).fillColor('#56605B')
      .text(`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}`)
      .text(`${d.vehiculo ? `${d.vehiculo}, ` : ''}${d.km.toLocaleString('es-CO')} km actuales`)
      .text(`Período: ${d.periodo}. Registros: ${d.filas.length}. Generado: ${d.generado}`).moveDown();
    if (d.filas.length === 0) doc.fillColor('#1B1F1D').text('No hay trabajos registrados en este período.');
    else fila(cols, cols.map((c) => c[0]), true);
    for (const f of d.filas) fila(cols, COLUMNAS.map((c) => c[2](f)), false);

    doc.moveDown(2);
    if (doc.y + 60 > abajo) doc.addPage();
    doc.x = 40;
    doc.font('Helvetica-Bold').fontSize(13).fillColor('#1B1F1D').text('Novedades reportadas').moveDown(0.5);
    const deNovedad: Columna[] = [['Fecha', 62], ['Km', 48], ['Qué se reportó', ancho - 246], ['Quién', 86], ['Estado', 50]];
    if (d.novedades.length === 0) doc.font('Helvetica').fontSize(10).text('No se reportaron novedades en este período.');
    else fila(deNovedad, deNovedad.map((c) => c[0]), true);
    for (const n of d.novedades) fila(deNovedad, [n.fecha, n.km === null ? '' : n.km.toLocaleString('es-CO'), n.descripcion, n.reporta, n.estado], false);

    if (d.repuestos.length > 0) {
      doc.moveDown(2);
      if (doc.y + 60 > abajo) doc.addPage();
      doc.x = 40;
      doc.font('Helvetica-Bold').fontSize(13).fillColor('#1B1F1D').text('Repuestos instalados').moveDown(0.5);
      const deRepuesto: Columna[] = [['Clase', 110], ['Repuesto', ancho - 380], ['Posición', 130], ['Km rodados', 60], ['Suele durar', 80]];
      fila(deRepuesto, deRepuesto.map((c) => c[0]), true);
      for (const x of d.repuestos) {
        fila(deRepuesto, [x.clase, x.repuesto, x.posicion, x.km.toLocaleString('es-CO'),
          x.referencia ? `${x.referencia.toLocaleString('es-CO')} (${Math.round((x.km / x.referencia) * 100)} %)` : ''], false);
      }
    }

    const fotos = d.filas.flatMap((f) => f.fotos.map((ruta) => ({ ruta, pie: `${f.fecha}. ${f.trabajo}, ${f.posicion}` })));
    for (const [n, foto] of fotos.slice(0, MAX_FOTOS).entries()) {
      const lugar = n % 4;
      if (lugar === 0) doc.addPage();
      const x = 40 + (lugar % 2) * (ancho / 2 + 5);
      const y = 40 + Math.floor(lugar / 2) * 330;
      const datos = await this.almacen.leer(foto.ruta);
      try {
        if (datos) doc.image(datos, x, y, { fit: [ancho / 2 - 5, 290] });
      } catch {
        doc.fontSize(9).fillColor('#9A3412').text('No se pudo leer esta foto.', x, y); // JPEG dañado
      }
      doc.font('Helvetica').fontSize(8).fillColor('#1B1F1D').text(foto.pie, x, y + 296, { width: ancho / 2 - 5, height: 22, ellipsis: true });
    }
    if (fotos.length > MAX_FOTOS) doc.addPage().fontSize(10).text(`Se incluyen ${MAX_FOTOS} de ${fotos.length} fotos. Pida un período más corto para ver las demás.`);

    return terminar();
  }

  // RF-51: lo gastado en repuestos. Cuenta la pieza en el cambio que la puso, una sola vez, y no las que ya estaban puestas.
  private async leerCostos(sesion: Sesion, r: any): Promise<Costos> {
    return this.db.enSesion(sesion, async (c) => {
      const e = (await c.query(
        `SELECT nombre, nit, zona_horaria, to_char(now() AT TIME ZONE zona_horaria, 'YYYY-MM-DD HH24:MI') AS generado
         FROM tt.empresas WHERE id = tt.empresa_actual()`)).rows[0];
      const detalle: Gasto[] = (await c.query(
        `SELECT * FROM (
           SELECT DISTINCT ON (p.id) to_char(i.realizado_en AT TIME ZONE $3, 'YYYY-MM-DD') AS fecha, v.placa, tp.nombre AS clase,
                  coalesce(p.marca, '') AS marca, coalesce(p.referencia, '') AS referencia, coalesce(p.codigo, '') AS codigo,
                  coalesce(pr.nombre, '') AS proveedor, p.costo_cop::float8 AS costo
           FROM tt.intervenciones i JOIN tt.piezas p ON p.id = i.pieza_entra_id JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
           JOIN tt.vehiculos v ON v.id = i.vehiculo_id LEFT JOIN tt.proveedores pr ON pr.id = p.proveedor_id
           WHERE i.tipo = 'cambio_pieza' AND i.anulado_por IS NULL
             AND ($1::date IS NULL OR i.realizado_en >= $1::date::timestamp AT TIME ZONE $3)
             AND ($2::date IS NULL OR i.realizado_en < ($2::date + 1)::timestamp AT TIME ZONE $3)
             AND NOT EXISTS (SELECT 1 FROM tt.instalaciones x WHERE x.pieza_id = p.id AND x.desde < i.realizado_en)
           ORDER BY p.id, i.realizado_en) g
         ORDER BY fecha DESC, placa, clase LIMIT ${MAX_FILAS + 1}`, [r.desde, r.hasta, e.zona_horaria])).rows;
      if (detalle.length > MAX_FILAS) throw new Error(`Más de ${MAX_FILAS} repuestos: hay que pedir un período más corto`);
      // Lo recorrido: de la última lectura antes del período (o la primera que haya) a la mayor del período.
      const recorrido = new Map<string, number>((await c.query(
        `SELECT v.placa, max(l.km) - coalesce(max(l.km) FILTER (WHERE l.leido_en < $1::date::timestamp AT TIME ZONE $3), min(l.km)) AS km
         FROM tt.vehiculos v JOIN tt.lecturas_km l ON l.vehiculo_id = v.id AND l.anulado_por IS NULL AND NOT l.por_revisar
         WHERE $2::date IS NULL OR l.leido_en < ($2::date + 1)::timestamp AT TIME ZONE $3
         GROUP BY v.placa`, [r.desde, r.hasta, e.zona_horaria])).rows.map((x) => [x.placa, Number(x.km)]));
      const sumar = (clave: (g: Gasto) => string): Suma[] => {
        const grupos = new Map<string, Suma>();
        for (const g of detalle) {
          const nombre = clave(g).trim() || 'Sin anotar';
          const s = grupos.get(nombre) ?? { nombre, costo: 0, repuestos: 0, sinPrecio: 0 };
          s.costo += g.costo ?? 0; s.repuestos += 1; s.sinPrecio += g.costo === null ? 1 : 0;
          grupos.set(nombre, s);
        }
        return [...grupos.values()].sort((a, b) => b.costo - a.costo || a.nombre.localeCompare(b.nombre, 'es'));
      };
      return {
        empresa: e.nombre, nit: e.nit, generado: e.generado, detalle, periodo: periodoDe(r),
        vehiculos: sumar((g) => g.placa).map((s) => {
          const km = recorrido.get(s.nombre) ?? 0;
          return { ...s, km, cadaMil: km >= 1000 ? (s.costo / km) * 1000 : null };
        }),
        grupos: [['Por clase', sumar((g) => g.clase)], ['Por marca', sumar((g) => g.marca)], ['Por proveedor', sumar((g) => g.proveedor)]],
      };
    });
  }

  private async excelCostos(d: Costos): Promise<Buffer> {
    const libro = new ExcelJS.Workbook();
    const v = libro.addWorksheet('Por vehículo', { views: [{ state: 'frozen', ySplit: 4 }] });
    v.addRow(['Costo en repuestos']).font = { bold: true, size: 14 };
    v.addRow([`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}. Período: ${d.periodo}. Generado: ${d.generado}. No incluye mano de obra.`]);
    v.addRow([]);
    v.addRow(['Placa', 'Costo (COP)', 'Repuestos', 'Sin precio', 'Km recorridos', 'Costo cada 1.000 km']).font = { bold: true };
    for (const x of d.vehiculos) v.addRow([x.nombre, x.costo, x.repuestos, x.sinPrecio, x.km, x.cadaMil]);
    const n = 4 + d.vehiculos.length;
    if (d.vehiculos.length > 0) {
      v.addRow(['Total', ...['B', 'C', 'D', 'E'].map((l) => ({
        formula: `SUM(${l}5:${l}${n})`,
        result: d.vehiculos.reduce((s, x) => s + { B: x.costo, C: x.repuestos, D: x.sinPrecio, E: x.km }[l as 'B' | 'C' | 'D' | 'E'], 0),
      }))]).font = { bold: true };
    }
    [16, 18, 12, 12, 16, 22].forEach((w, i) => { v.getColumn(i + 1).width = w; });
    [2, 3, 4, 5, 6].forEach((i) => { v.getColumn(i).numFmt = '#,##0'; });
    for (const [titulo, filas] of d.grupos) {
      const h = libro.addWorksheet(titulo, { views: [{ state: 'frozen', ySplit: 1 }] });
      h.addRow([titulo.replace('Por ', '').replace(/^./, (x) => x.toUpperCase()), 'Costo (COP)', 'Repuestos', 'Sin precio']).font = { bold: true };
      for (const x of filas) h.addRow([x.nombre, x.costo, x.repuestos, x.sinPrecio]);
      [34, 18, 12, 12].forEach((w, i) => { h.getColumn(i + 1).width = w; });
      [2, 3, 4].forEach((i) => { h.getColumn(i).numFmt = '#,##0'; });
    }
    const t = libro.addWorksheet('Detalle', { views: [{ state: 'frozen', ySplit: 1 }] });
    t.addRow(['Fecha', 'Placa', 'Clase', 'Marca', 'Referencia', 'Código', 'Proveedor', 'Costo (COP)']).font = { bold: true };
    for (const g of d.detalle) t.addRow([g.fecha, g.placa, g.clase, g.marca, g.referencia, g.codigo, g.proveedor, g.costo]);
    [12, 12, 26, 18, 24, 18, 26, 16].forEach((w, i) => { t.getColumn(i + 1).width = w; });
    t.getColumn(8).numFmt = '#,##0';
    t.autoFilter = { from: 'A1', to: 'H1' };
    return Buffer.from(await libro.xlsx.writeBuffer());
  }

  private async pdfCostos(d: Costos): Promise<Buffer> {
    const { doc, ancho, abajo, fila, terminar } = this.hoja('Costo en repuestos', d.empresa);
    const pesos = (x: number | null) => (x === null ? '' : `$ ${Math.round(x).toLocaleString('es-CO')}`);
    const total = d.vehiculos.reduce((s, x) => s + x.costo, 0);
    const sinPrecio = d.vehiculos.reduce((s, x) => s + x.sinPrecio, 0);
    doc.font('Helvetica-Bold').fontSize(18).fillColor('#1B1F1D').text('Costo en repuestos');
    doc.font('Helvetica').fontSize(10).fillColor('#56605B')
      .text(`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}`).text(`Período: ${d.periodo}. Generado: ${d.generado}`).moveDown();
    doc.font('Helvetica-Bold').fontSize(16).fillColor('#1B1F1D').text(pesos(total));
    doc.font('Helvetica').fontSize(10).fillColor('#56605B')
      .text(`${d.detalle.length} repuestos instalados${sinPrecio ? `; ${sinPrecio} sin precio, que no suman` : ''}. No incluye mano de obra.`);
    const tabla = (titulo: string, cols: Columna[], filas: string[][]) => {
      doc.moveDown(1.5);
      if (doc.y + 60 > abajo) doc.addPage();
      doc.x = 40;
      doc.font('Helvetica-Bold').fontSize(13).fillColor('#1B1F1D').text(titulo).moveDown(0.5);
      fila(cols, cols.map((c) => c[0]), true);
      for (const f of filas) fila(cols, f, false);
    };
    if (d.detalle.length === 0) doc.moveDown().text('No se instalaron repuestos en este período.');
    else {
      tabla('Por vehículo', [['Placa', ancho - 380], ['Costo', 100], ['Repuestos', 70], ['Km recorridos', 90], ['Cada 1.000 km', 120]],
        d.vehiculos.map((x) => [x.nombre, pesos(x.costo), `${x.repuestos}`, x.km.toLocaleString('es-CO'), pesos(x.cadaMil)]));
      for (const [titulo, filas] of d.grupos) {
        tabla(titulo, [['Nombre', ancho - 270], ['Costo', 100], ['Repuestos', 80], ['Sin precio', 90]],
          filas.map((x) => [x.nombre, pesos(x.costo), `${x.repuestos}`, x.sinPrecio ? `${x.sinPrecio}` : '']));
      }
      tabla('Detalle', [['Fecha', 58], ['Placa', 50], ['Clase', 100], ['Repuesto', ancho - 398], ['Proveedor', 110], ['Costo', 80]],
        d.detalle.map((g) => [g.fecha, g.placa, g.clase, [g.marca, g.referencia, g.codigo].filter(Boolean).join(' '), g.proveedor,
          g.costo === null ? 'Sin precio' : pesos(g.costo)]));
    }
    return terminar();
  }

  private async leerCompras(sesion: Sesion, r: any): Promise<Compras> {
    return this.db.enSesion(sesion, async (c) => {
      const e = (await c.query(
        `SELECT nombre, nit, to_char(now() AT TIME ZONE zona_horaria, 'YYYY-MM-DD HH24:MI') AS generado,
                (SELECT count(*)::int FROM tt.piezas WHERE fecha_compra IS NULL AND costo_cop IS NOT NULL) AS "sinFecha"
         FROM tt.empresas WHERE id = tt.empresa_actual()`)).rows[0];
      const detalle: Compra[] = (await c.query(
        `SELECT to_char(p.fecha_compra, 'YYYY-MM-DD') AS fecha, coalesce(btrim(f.numero), btrim(p.factura), '') AS factura,
                coalesce(btrim(pr.nombre), '') AS proveedor,
                coalesce(btrim(pr.nit), '') AS nit, tp.nombre AS clase, coalesce(p.marca, '') AS marca, coalesce(p.referencia, '') AS referencia,
                coalesce(p.codigo, '') AS codigo, p.costo_cop::float8 AS costo, coalesce(f.tipo_soporte, '') AS soporte, coalesce(f.forma_pago, '') AS pago,
                coalesce((SELECT v.placa FROM tt.instalaciones i JOIN tt.posiciones q ON q.id = i.posicion_id JOIN tt.vehiculos v ON v.id = q.vehiculo_id
                          WHERE i.pieza_id = p.id ORDER BY i.desde LIMIT 1), '') AS placa
         FROM tt.piezas p JOIN tt.tipos_pieza tp ON tp.id = p.tipo_pieza_id
         LEFT JOIN tt.facturas_compra f ON f.id = p.factura_compra_id AND f.anulado_por IS NULL
         LEFT JOIN tt.proveedores pr ON pr.id = coalesce(p.proveedor_id, f.proveedor_id)
         WHERE p.fecha_compra IS NOT NULL AND ($1::date IS NULL OR p.fecha_compra >= $1::date) AND ($2::date IS NULL OR p.fecha_compra <= $2::date)
         ORDER BY p.fecha_compra, proveedor, factura, p.id LIMIT ${MAX_FILAS + 1}`, [r.desde, r.hasta])).rows;
      if (detalle.length > MAX_FILAS) throw new Error(`Más de ${MAX_FILAS} compras: hay que pedir un período más corto`);
      // Las facturas del período, por su fecha, con lo que se les cargó. Un pago en efectivo desde 100 UVT no se acepta como
      // costo (artículo 771-5): se marca con la UVT del año de la factura.
      const facturas: Factura[] = (await c.query(
        `SELECT to_char(f.fecha, 'YYYY-MM-DD') AS fecha, btrim(f.numero) AS numero, coalesce(btrim(pr.nombre), '') AS proveedor,
                coalesce(btrim(pr.nit), '') AS nit, coalesce(f.tipo_soporte, '') AS soporte, coalesce(f.codigo_unico, '') AS codigo,
                f.subtotal_cop::float8 AS subtotal, f.iva_cop::float8 AS iva, f.total_cop::float8 AS total, coalesce(f.forma_pago, '') AS pago,
                f.retencion_cop::float8 AS retencion,
                coalesce((SELECT sum(p.costo_cop) FROM tt.piezas p WHERE p.factura_compra_id = f.id), 0)::float8 AS repuestos,
                coalesce((SELECT sum(g.valor_cop) FROM tt.gastos g WHERE g.factura_compra_id = f.id AND g.anulado_por IS NULL), 0)::float8 AS gastos,
                (f.forma_pago = 'efectivo' AND f.total_cop >= 100 * (SELECT u.valor FROM tt.uvt u WHERE u.ano = extract(year FROM f.fecha)))
                  IS TRUE AS "efectivoAlto"
         FROM tt.facturas_compra f LEFT JOIN tt.proveedores pr ON pr.id = f.proveedor_id
         WHERE f.anulado_por IS NULL AND ($1::date IS NULL OR f.fecha >= $1::date) AND ($2::date IS NULL OR f.fecha <= $2::date)
         ORDER BY f.fecha, proveedor, numero, f.id LIMIT ${MAX_FILAS + 1}`, [r.desde, r.hasta])).rows;
      if (facturas.length > MAX_FILAS) throw new Error(`Más de ${MAX_FILAS} facturas: hay que pedir un período más corto`);
      const grupos = new Map<string, DeProveedor>();
      for (const g of detalle) {
        const s = grupos.get(`${g.proveedor}/${g.nit}`) ?? { nombre: g.proveedor || 'Sin anotar', nit: g.nit, costo: 0, repuestos: 0 };
        s.costo += g.costo ?? 0; s.repuestos += 1;
        grupos.set(`${g.proveedor}/${g.nit}`, s);
      }
      return {
        empresa: e.nombre, nit: e.nit, generado: e.generado, periodo: periodoDe(r), detalle, facturas,
        proveedores: [...grupos.values()].sort((a, b) => b.costo - a.costo || a.nombre.localeCompare(b.nombre, 'es')),
        total: detalle.reduce((s, g) => s + (g.costo ?? 0), 0),
        faltan: [
          ['sin factura', detalle.filter((g) => !g.factura).length], ['sin NIT del proveedor', detalle.filter((g) => !g.nit).length],
          ['sin precio, que no suman', detalle.filter((g) => g.costo === null).length], ['sin fecha de compra, que no salen aquí', e.sinFecha],
          ['facturas sin tipo de soporte', facturas.filter((f) => !f.soporte).length],
          ['facturas sin el IVA aparte', facturas.filter((f) => f.iva === null).length],
          ['facturas pagadas en efectivo desde 100 UVT, que no se aceptan como costo', facturas.filter((f) => f.efectivoAlto).length],
        ],
      };
    });
  }

  private async excelCompras(d: Compras): Promise<Buffer> {
    const libro = new ExcelJS.Workbook();
    const h = libro.addWorksheet('Compras', { views: [{ state: 'frozen', ySplit: 5 }] });
    h.addRow(['Compras de repuestos']).font = { bold: true, size: 14 };
    h.addRow([`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}. Período: ${d.periodo}. Generado: ${d.generado}`]);
    h.addRow([`${NO_ES_OFICIAL} ${faltantes(d)}`.trim()]);
    h.addRow([]);
    h.addRow(['Fecha', 'Factura', 'Proveedor', 'NIT', 'Clase', 'Marca', 'Referencia', 'Código', 'Placa', 'Valor (COP)', 'Soporte', 'Pago']).font = { bold: true };
    for (const g of d.detalle) {
      h.addRow([g.fecha, g.factura, g.proveedor, g.nit, g.clase, g.marca, g.referencia, g.codigo, g.placa, g.costo, SOPORTES[g.soporte] ?? '', PAGOS[g.pago] ?? '']);
    }
    if (d.detalle.length > 0) {
      const total = h.addRow(['Total']);
      total.getCell(10).value = { formula: `SUM(J6:J${5 + d.detalle.length})`, result: d.total };
      total.font = { bold: true };
      h.autoFilter = { from: 'A5', to: `L${5 + d.detalle.length}` };
    }
    [12, 18, 28, 18, 26, 18, 22, 18, 12, 16, 20, 14].forEach((w, i) => { h.getColumn(i + 1).width = w; });
    h.getColumn(10).numFmt = '#,##0';
    const p = libro.addWorksheet('Por proveedor', { views: [{ state: 'frozen', ySplit: 1 }] });
    p.addRow(['Proveedor', 'NIT', 'Repuestos', 'Valor (COP)']).font = { bold: true };
    for (const x of d.proveedores) p.addRow([x.nombre, x.nit, x.repuestos, x.costo]);
    [34, 18, 12, 18].forEach((w, i) => { p.getColumn(i + 1).width = w; });
    p.getColumn(4).numFmt = '#,##0';
    const f = libro.addWorksheet('Facturas', { views: [{ state: 'frozen', ySplit: 1 }] });
    f.addRow(['Fecha', 'Número', 'Proveedor', 'NIT', 'Soporte', 'CUFE o CUDS', 'Subtotal (COP)', 'IVA (COP)', 'Total (COP)', 'Pago', 'Retención (COP)',
      'Repuestos (COP)', 'Otros gastos (COP)', 'Aviso']).font = { bold: true };
    for (const x of d.facturas) {
      f.addRow([x.fecha, x.numero, x.proveedor, x.nit, SOPORTES[x.soporte] ?? '', x.codigo, x.subtotal, x.iva, x.total, PAGOS[x.pago] ?? '', x.retencion,
        x.repuestos, x.gastos, x.efectivoAlto ? 'En efectivo desde 100 UVT: no se acepta como costo' : '']);
    }
    [12, 18, 28, 18, 20, 24, 16, 14, 16, 14, 16, 16, 18, 44].forEach((w, i) => { f.getColumn(i + 1).width = w; });
    for (const n of [7, 8, 9, 11, 12, 13]) f.getColumn(n).numFmt = '#,##0';
    return Buffer.from(await libro.xlsx.writeBuffer());
  }

  private async pdfCompras(d: Compras): Promise<Buffer> {
    const { doc, ancho, abajo, fila, terminar } = this.hoja('Compras de repuestos', d.empresa);
    const pesos = (x: number) => `$ ${Math.round(x).toLocaleString('es-CO')}`;
    doc.font('Helvetica-Bold').fontSize(18).fillColor('#1B1F1D').text('Compras de repuestos');
    doc.font('Helvetica').fontSize(10).fillColor('#56605B')
      .text(`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}`).text(`Período: ${d.periodo}. Generado: ${d.generado}`).moveDown();
    doc.font('Helvetica-Bold').fontSize(16).fillColor('#1B1F1D').text(pesos(d.total));
    doc.font('Helvetica').fontSize(10).fillColor('#56605B').text(`${d.detalle.length} repuestos comprados. ${faltantes(d)}`.trim()).text(NO_ES_OFICIAL);
    const tabla = (titulo: string, cols: Columna[], filas: string[][]) => {
      doc.moveDown(1.5);
      if (doc.y + 60 > abajo) doc.addPage();
      doc.x = 40;
      doc.font('Helvetica-Bold').fontSize(13).fillColor('#1B1F1D').text(titulo).moveDown(0.5);
      fila(cols, cols.map((c) => c[0]), true);
      for (const f of filas) fila(cols, f, false);
    };
    if (d.detalle.length === 0) doc.moveDown().text('No hay compras con fecha en este período.');
    else {
      if (d.facturas.length > 0) {
        tabla('Facturas', [['Fecha', 58], ['Número', 75], ['Proveedor', ancho - 423], ['Soporte', 80], ['IVA', 65], ['Total', 80], ['Pago', 65]],
          d.facturas.map((x) => [x.fecha, x.numero, x.proveedor, SOPORTES[x.soporte] ?? 'Sin anotar', x.iva === null ? '—' : pesos(x.iva),
            x.total === null ? '—' : pesos(x.total), `${PAGOS[x.pago] ?? '—'}${x.efectivoAlto ? ' *' : ''}`]));
        if (d.facturas.some((x) => x.efectivoAlto)) {
          doc.moveDown(0.5).font('Helvetica').fontSize(9).fillColor('#56605B')
            .text('* Pago en efectivo desde 100 UVT: no se acepta como costo (artículo 771-5 del Estatuto Tributario).');
        }
      }
      tabla('Por proveedor', [['Proveedor', ancho - 290], ['NIT', 110], ['Repuestos', 80], ['Valor', 100]],
        d.proveedores.map((x) => [x.nombre, x.nit, `${x.repuestos}`, pesos(x.costo)]));
      tabla('Detalle', [['Fecha', 58], ['Factura', 75], ['Proveedor', 105], ['NIT', 75], ['Repuesto', ancho - 393], ['Valor', 80]],
        d.detalle.map((g) => [g.fecha, g.factura, g.proveedor, g.nit, [g.clase, g.marca, g.referencia, g.codigo].filter(Boolean).join(' '),
          g.costo === null ? 'Sin precio' : pesos(g.costo)]));
    }
    return terminar();
  }

  private async leerInventario(sesion: Sesion, r: any): Promise<Inventario> {
    return this.db.enSesion(sesion, async (c) => {
      const e = (await c.query(
        `SELECT e.nombre, e.nit, to_char(now() AT TIME ZONE e.zona_horaria, 'YYYY-MM-DD HH24:MI') AS generado,
                to_char(i.contado_en AT TIME ZONE e.zona_horaria, 'YYYY-MM-DD HH24:MI') AS fecha, i.nota, i.lineas,
                coalesce(u.nombre, 'Sin nombre') AS contado, CASE WHEN i.anulado_por IS NOT NULL THEN i.motivo_anulacion END AS anulado
         FROM tt.inventarios i JOIN tt.empresas e ON e.id = i.empresa_id LEFT JOIN tt.usuarios u ON u.id = i.creado_por WHERE i.id = $1`,
        [r.inventario_id])).rows[0];
      const crudas: any[] = e.lineas;
      // El código y el costo de cada pieza que falta. El valor contado viene en la línea, como estaba ese día.
      const piezas = new Map<string, { codigo: string | null; costo: number }>((await c.query(
        'SELECT id::text, codigo, coalesce(costo_cop, 0)::float8 AS costo FROM tt.piezas WHERE id = ANY ($1::uuid[])',
        [crudas.flatMap((l) => l.faltan ?? [])])).rows.map((p) => [p.id, p]));
      const deLinea = (l: any) => (l.faltan ?? []).map((x: string) => piezas.get(x.toLowerCase())).filter(Boolean);
      const lineas: Linea[] = crudas.map((l) => ({
        clase: String(l.clase), marca: l.marca ?? null, referencia: l.referencia ?? null, codigo: l.codigo ?? null, esperada: l.esperada, contada: l.contada,
        valor: Number(l.valor) || 0, sin_precio: Number(l.sin_precio) || 0,
        motivo: l.motivo ? [l.motivo, deLinea(l).map((p: any) => p.codigo).filter(Boolean).join(', ')].filter(Boolean).join(': ') : null,
        costoFaltante: deLinea(l).reduce((n: number, p: any) => n + p.costo, 0),
      }));
      const suma = (de: (l: Linea) => number) => lineas.reduce((n, l) => n + de(l), 0);
      return {
        empresa: e.nombre, nit: e.nit, generado: e.generado, fecha: e.fecha, contado: e.contado, nota: e.nota, anulado: e.anulado, lineas,
        valor: suma((l) => l.valor), sinPrecio: suma((l) => l.sin_precio), valorFaltante: suma((l) => l.costoFaltante),
        faltan: suma((l) => Math.max(l.esperada - l.contada, 0)), sobran: suma((l) => Math.max(l.contada - l.esperada, 0)),
      };
    });
  }

  private resumenInventario(d: Inventario): string {
    return [
      `Faltan ${d.faltan} y sobran ${d.sobran}.`, d.sinPrecio > 0 ? `${d.sinPrecio} sin precio, que no suman.` : '',
      d.sobran > 0 ? 'Lo que sobra no suma: se registra aparte.' : '', d.nota ? `Nota: ${d.nota}` : '', d.anulado ? `ANULADO: ${d.anulado}` : '',
    ].filter(Boolean).join(' ');
  }

  private async excelInventario(d: Inventario): Promise<Buffer> {
    const libro = new ExcelJS.Workbook();
    const h = libro.addWorksheet('Inventario', { views: [{ state: 'frozen', ySplit: 6 }] });
    h.addRow(['Inventario de repuestos']).font = { bold: true, size: 14 };
    h.addRow([`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}. Contado: ${d.fecha}, por ${d.contado}. Generado: ${d.generado}`]);
    h.addRow([this.resumenInventario(d)]);
    h.addRow([NO_ES_ACTA]);
    h.addRow([]);
    h.addRow(['Clase', 'Marca', 'Referencia', 'Código', 'Esperada', 'Contada', 'Diferencia', 'Valor contado (COP)', 'Costo de lo que falta (COP)', 'Motivo y cuáles']).font = { bold: true };
    for (const l of d.lineas) {
      h.addRow([l.clase, l.marca, l.referencia, cortar(l.codigo, 32000), l.esperada, l.contada, l.contada - l.esperada, l.valor, l.costoFaltante, cortar(l.motivo, 32000)]);
    }
    const ultima = 6 + d.lineas.length;
    const total = h.addRow(['Total']);
    const sumas: [string, number][] = [['E', d.lineas.reduce((n, l) => n + l.esperada, 0)], ['F', d.lineas.reduce((n, l) => n + l.contada, 0)],
      ['G', d.sobran - d.faltan], ['H', d.valor], ['I', d.valorFaltante]];
    for (const [col, result] of sumas) total.getCell(col).value = { formula: `SUM(${col}7:${col}${ultima})`, result };
    total.font = { bold: true };
    h.autoFilter = { from: 'A6', to: `J${ultima}` };
    [28, 18, 22, 18, 11, 11, 12, 21, 26, 36].forEach((w, i) => { h.getColumn(i + 1).width = w; });
    [8, 9].forEach((i) => { h.getColumn(i).numFmt = '#,##0'; });
    return Buffer.from(await libro.xlsx.writeBuffer());
  }

  private async pdfInventario(d: Inventario): Promise<Buffer> {
    const { doc, ancho, abajo, fila, terminar } = this.hoja('Inventario de repuestos', d.empresa);
    const pesos = (x: number) => `$ ${Math.round(x).toLocaleString('es-CO')}`;
    doc.font('Helvetica-Bold').fontSize(18).fillColor('#1B1F1D').text('Inventario de repuestos');
    doc.font('Helvetica').fontSize(10).fillColor('#56605B').text(`${d.empresa}${d.nit ? `, NIT ${d.nit}` : ''}`)
      .text(`Contado: ${d.fecha}, por ${d.contado}. Generado: ${d.generado}`).moveDown();
    doc.font('Helvetica-Bold').fontSize(16).fillColor('#1B1F1D').text(pesos(d.valor));
    doc.font('Helvetica').fontSize(10).fillColor('#56605B').text(this.resumenInventario(d)).text(NO_ES_ACTA);
    const tabla = (titulo: string, cols: Columna[], filas: string[][]) => {
      doc.moveDown(1.5);
      if (doc.y + 60 > abajo) doc.addPage();
      doc.x = 40;
      doc.font('Helvetica-Bold').fontSize(13).fillColor('#1B1F1D').text(titulo).moveDown(0.5);
      fila(cols, cols.map((c) => c[0]), true);
      for (const f of filas) fila(cols, f, false);
    };
    const nombre = (l: Linea) => [l.clase, l.marca, l.referencia, cortar(l.codigo, 200)].filter(Boolean).join(' ');
    const distintas = d.lineas.filter((l) => l.contada !== l.esperada);
    if (distintas.length > 0) {
      tabla('Diferencias', [['Repuesto', ancho - 290], ['Diferencia', 60], ['Costo', 80], ['Motivo', 150]],
        distintas.map((l) => [nombre(l), conSigno(l.contada - l.esperada), l.contada < l.esperada ? pesos(l.costoFaltante) : '', cortar(l.motivo, 200) ?? '']));
    }
    tabla('Lo que se contó', [['Repuesto', ancho - 210], ['Esperada', 55], ['Contada', 55], ['Valor', 100]],
      d.lineas.map((l) => [nombre(l), `${l.esperada}`, `${l.contada}`, pesos(l.valor)]));
    if (doc.y + 90 > abajo) doc.addPage();
    const y = doc.y + 60;
    for (const [i, quien] of ['Quien contó', 'Representante legal o responsable'].entries()) {
      const x = 40 + i * (ancho / 2);
      doc.moveTo(x, y).lineTo(x + ancho / 2 - 30, y).lineWidth(0.5).strokeColor('#1B1F1D').stroke();
      doc.font('Helvetica').fontSize(8).fillColor('#56605B').text(quien, x, y + 4, { width: ancho / 2 - 30 });
    }
    return terminar();
  }
}
