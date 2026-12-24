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
      const datos = await this.leer(sesion, r);
      await this.almacen.guardar(rutaReporte(r), r.formato === 'pdf' ? await this.pdf(datos) : await this.excel(datos));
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
        periodo: r.desde || r.hasta ? `${r.desde ?? 'el inicio'} a ${r.hasta ?? 'hoy'}` : 'todo el historial',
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

  private async pdf(d: Datos): Promise<Buffer> {
    const doc = new PDFDocument({ size: 'LETTER', margin: 40, bufferPages: true, info: { Title: `Historial ${d.placa}` } });
    const partes: Buffer[] = [];
    doc.on('data', (p: Buffer) => partes.push(p));
    const fin = new Promise<void>((si, no) => { doc.on('end', si); doc.on('error', no); });

    const ancho = doc.page.width - 80;
    const abajo = doc.page.height - 60;
    const COLUMNAS: [string, number, (f: Fila) => string][] = [
      ['Fecha', 62, (f) => f.fecha], ['Km', 48, (f) => f.km.toLocaleString('es-CO')], ['Trabajo', 104, (f) => f.trabajo],
      ['Posición', 72, (f) => f.posicion], ['Resultado', 60, (f) => (f.anulado ? 'Anulado' : f.resultado)],
      ['Responsable', 76, (f) => f.responsable], ['Detalle', ancho - 422, (f) => f.detalle],
    ];
    type Columna = [string, number];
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

    const { count } = doc.bufferedPageRange();
    for (let i = 0; i < count; i++) {
      doc.switchToPage(i);
      doc.page.margins.bottom = 0; // el pie va en el margen; si no, pdfkit agregaría otra página
      doc.font('Helvetica').fontSize(8).fillColor('#56605B')
        .text(`Tractotag. ${d.placa}. Página ${i + 1} de ${count}`, 40, doc.page.height - 36, { width: ancho, lineBreak: false });
    }
    doc.end();
    await fin;
    return Buffer.concat(partes);
  }
}
