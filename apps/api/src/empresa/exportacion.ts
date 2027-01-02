import * as ExcelJS from 'exceljs';
import type { PoolClient } from 'pg';

// Una sola por empresa: cada descarga reemplaza la anterior, para no dejar copias viejas con datos de personas.
export const rutaExportacion = (empresaId: string) => `${empresaId}/exportacion/datos.xlsx`;

const hora = (campo: string) => `to_char(${campo} AT TIME ZONE e.zona_horaria, 'YYYY-MM-DD HH24:MI')`;

// Los nombres de las columnas son los títulos del Excel. Row Level Security deja solo lo de la empresa de la sesión.
const HOJAS: [string, string][] = [
  ['Empresa', `SELECT nombre AS "Nombre", nit AS "NIT", documento_tipo AS "Tipo de documento", documento AS "Documento", plan AS "Plan" FROM tt.empresas`],
  ['Personas', `SELECT u.nombre AS "Nombre", u.correo::text AS "Correo", u.telefono AS "Teléfono", u.rol::text AS "Rol", u.activo AS "Activa",
      ${hora('u.acepto_politica')} AS "Aceptó la política", u.politica_version AS "Versión de la política",
      ${hora('u.acepto_terminos')} AS "Aceptó los términos", u.terminos_version AS "Versión de los términos"
    FROM tt.usuarios u JOIN tt.empresas e ON e.id = u.empresa_id WHERE u.borrado_en IS NULL ORDER BY u.nombre`],
  ['Vehículos', `SELECT v.placa AS "Placa", v.tipo::text AS "Tipo", v.marca AS "Marca", v.modelo AS "Modelo", v.anio AS "Año", v.vin AS "VIN",
      v.motor AS "Motor", v.configuracion AS "Ejes", v.suspension AS "Suspensión", v.combustible AS "Combustible", v.frenos AS "Frenos",
      v.km_actual AS "Kilometraje", v.horas_actual AS "Horas de motor", u.nombre AS "Conductor", v.activo AS "Activo"
    FROM tt.vehiculos v LEFT JOIN tt.usuarios u ON u.id = v.conductor_id ORDER BY v.placa`],
  ['Remolques enganchados', `SELECT t.placa AS "Tractocamión", r.placa AS "Remolque", ${hora('a.desde')} AS "Desde", ${hora('a.hasta')} AS "Hasta"
    FROM tt.acoples a JOIN tt.vehiculos t ON t.id = a.tracto_id JOIN tt.vehiculos r ON r.id = a.remolque_id
    JOIN tt.empresas e ON e.id = a.empresa_id ORDER BY a.desde`],
  ['Trabajos', `SELECT ${hora('i.realizado_en')} AS "Fecha", v.placa AS "Placa", i.tipo::text AS "Tipo", pt.nombre AS "Tarea", p.nombre AS "Posición",
      i.km AS "Kilometraje", u.nombre AS "Realizó", i.resultado::text AS "Resultado", nullif(i.mediciones, '{}')::text AS "Mediciones",
      concat_ws(' ', ps.marca, ps.referencia, ps.codigo) AS "Pieza que salió", concat_ws(' ', pe.marca, pe.referencia, pe.codigo) AS "Pieza que entró",
      i.observaciones AS "Observaciones", i.motivo_anulacion AS "Anulado por"
    FROM tt.intervenciones i JOIN tt.vehiculos v ON v.id = i.vehiculo_id JOIN tt.usuarios u ON u.id = i.realizado_por
    JOIN tt.empresas e ON e.id = i.empresa_id LEFT JOIN tt.posiciones p ON p.id = i.posicion_id
    LEFT JOIN tt.tareas_programadas t ON t.id = i.tarea_id LEFT JOIN tt.plantillas_tarea pt ON pt.id = t.plantilla_id
    LEFT JOIN tt.piezas ps ON ps.id = i.pieza_sale_id LEFT JOIN tt.piezas pe ON pe.id = i.pieza_entra_id ORDER BY i.realizado_en`],
  ['Tareas', `SELECT v.placa AS "Placa", pt.nombre AS "Tarea", p.nombre AS "Posición", t.estado::text AS "Estado", t.vence_km AS "Vence (km)",
      t.vence_fecha::text AS "Vence (fecha)", t.vence_horas AS "Vence (horas)", u.nombre AS "Asignada a", t.motivo_cancelacion AS "Motivo de cancelación"
    FROM tt.tareas_programadas t JOIN tt.vehiculos v ON v.id = t.vehiculo_id JOIN tt.plantillas_tarea pt ON pt.id = t.plantilla_id
    LEFT JOIN tt.posiciones p ON p.id = t.posicion_id LEFT JOIN tt.usuarios u ON u.id = t.asignada_a ORDER BY v.placa, t.creado_en`],
  ['Novedades', `SELECT ${hora('n.reportado_en')} AS "Fecha", v.placa AS "Placa", p.nombre AS "Posición", n.descripcion AS "Descripción", n.km AS "Kilometraje",
      u.nombre AS "Reportó", n.estado::text AS "Estado"
    FROM tt.novedades n JOIN tt.vehiculos v ON v.id = n.vehiculo_id JOIN tt.usuarios u ON u.id = n.reportado_por
    JOIN tt.empresas e ON e.id = n.empresa_id LEFT JOIN tt.posiciones p ON p.id = n.posicion_id ORDER BY n.reportado_en`],
  ['Repuestos', `SELECT tp.nombre AS "Clase", z.codigo AS "Código", z.marca AS "Marca", z.referencia AS "Referencia", pr.nombre AS "Proveedor", pr.nit AS "NIT del proveedor", coalesce(f.numero, z.factura) AS "Factura", z.lote AS "Lote",
      z.costo_cop::float8 AS "Costo", z.fecha_compra::text AS "Comprado", z.estado::text AS "Estado"
    FROM tt.piezas z JOIN tt.tipos_pieza tp ON tp.id = z.tipo_pieza_id LEFT JOIN tt.proveedores pr ON pr.id = z.proveedor_id
    LEFT JOIN tt.facturas_compra f ON f.id = z.factura_compra_id ORDER BY tp.nombre, z.creado_en`],
  ['Facturas de compra', `SELECT f.fecha::text AS "Fecha", f.numero AS "Número", pr.nombre AS "Proveedor", pr.nit AS "NIT", f.tipo_soporte AS "Soporte",
      f.codigo_unico AS "CUFE o CUDS", f.subtotal_cop::float8 AS "Subtotal", f.iva_cop::float8 AS "IVA", f.total_cop::float8 AS "Total",
      f.forma_pago AS "Pago", f.retencion_cop::float8 AS "Retención", f.motivo_anulacion AS "Anulado por"
    FROM tt.facturas_compra f LEFT JOIN tt.proveedores pr ON pr.id = f.proveedor_id ORDER BY f.fecha, f.creado_en`],
  ['Lista de precios', `SELECT tp.nombre AS "Clase", x.marca AS "Marca", x.referencia AS "Referencia", pr.nombre AS "Proveedor", x.precio_cop::float8 AS "Precio",
      x.fecha::text AS "Fecha", x.activo AS "Activo"
    FROM tt.precios_repuesto x JOIN tt.tipos_pieza tp ON tp.id = x.tipo_pieza_id LEFT JOIN tt.proveedores pr ON pr.id = x.proveedor_id
    ORDER BY tp.nombre, x.marca, x.referencia, x.creado_en`],
  ['Dónde ha estado cada uno', `SELECT v.placa AS "Placa", p.nombre AS "Posición", tp.nombre AS "Clase", concat_ws(' ', z.marca, z.referencia, z.codigo) AS "Repuesto",
      ${hora('i.desde')} AS "Desde", i.km_desde AS "Desde (km)", ${hora('i.hasta')} AS "Hasta", i.km_hasta AS "Hasta (km)", i.motivo_retiro AS "Motivo del retiro"
    FROM tt.instalaciones i JOIN tt.piezas z ON z.id = i.pieza_id JOIN tt.tipos_pieza tp ON tp.id = z.tipo_pieza_id
    JOIN tt.posiciones p ON p.id = i.posicion_id JOIN tt.vehiculos v ON v.id = p.vehiculo_id JOIN tt.empresas e ON e.id = i.empresa_id ORDER BY v.placa, i.desde`],
  ['Kilometraje', `SELECT ${hora('l.leido_en')} AS "Fecha", v.placa AS "Placa", l.km AS "Kilometraje", l.horas AS "Horas de motor", u.nombre AS "Registró",
      l.por_revisar AS "Por revisar", l.motivo_anulacion AS "Anulado por"
    FROM tt.lecturas_km l JOIN tt.vehiculos v ON v.id = l.vehiculo_id JOIN tt.empresas e ON e.id = l.empresa_id
    LEFT JOIN tt.usuarios u ON u.id = l.creado_por ORDER BY l.leido_en`],
  ['Papeles', `SELECT v.placa AS "Placa", u.nombre AS "Persona", d.tipo AS "Tipo", d.nombre AS "Nombre", d.numero AS "Número", d.entidad AS "Entidad",
      d.vence::text AS "Vence", d.activo AS "Vigente"
    FROM tt.documentos d LEFT JOIN tt.vehiculos v ON v.id = d.vehiculo_id LEFT JOIN tt.usuarios u ON u.id = d.usuario_id ORDER BY d.vence`],
  ['Compras', `SELECT ${hora('s.creado_en')} AS "Pedida", s.descripcion AS "Qué", s.cantidad AS "Cantidad", v.placa AS "Placa", s.valor_cop AS "Valor",
      p.nombre AS "Pidió", s.estado AS "Estado", r.nombre AS "Respondió", ${hora('s.respondida_en')} AS "Cuándo", s.respuesta AS "Respuesta"
    FROM tt.solicitudes s JOIN tt.empresas e ON e.id = s.empresa_id JOIN tt.usuarios p ON p.id = s.pedido_por
    LEFT JOIN tt.usuarios r ON r.id = s.respondida_por LEFT JOIN tt.vehiculos v ON v.id = s.vehiculo_id ORDER BY s.creado_en`],
  ['Gastos', `SELECT g.fecha::text AS "Fecha", v.placa AS "Placa", g.categoria AS "Categoría", g.descripcion AS "Descripción", g.valor_cop AS "Valor",
      coalesce(pr.nombre, g.proveedor) AS "A quién", pr.nit AS "NIT", coalesce(f.numero, g.factura) AS "Factura", g.motivo_anulacion AS "Anulado por"
    FROM tt.gastos g LEFT JOIN tt.vehiculos v ON v.id = g.vehiculo_id LEFT JOIN tt.proveedores pr ON pr.id = g.proveedor_id
    LEFT JOIN tt.facturas_compra f ON f.id = g.factura_compra_id ORDER BY g.fecha`],
  ['Inventarios', `SELECT ${hora('i.contado_en')} AS "Fecha", u.nombre AS "Contó", l->>'clase' AS "Clase", l->>'marca' AS "Marca", l->>'referencia' AS "Referencia",
      l->>'codigo' AS "Código", (l->>'esperada')::int AS "Esperada", (l->>'contada')::int AS "Contada", (l->>'valor')::float8 AS "Valor contado",
      l->>'motivo' AS "Motivo", i.nota AS "Nota", i.motivo_anulacion AS "Anulado por"
    FROM tt.inventarios i JOIN tt.empresas e ON e.id = i.empresa_id LEFT JOIN tt.usuarios u ON u.id = i.creado_por, jsonb_array_elements(i.lineas) l
    ORDER BY i.contado_en, l->>'clase'`],
  ['Fotos', `SELECT ${hora('f.tomada_en')} AS "Fecha", v.placa AS "Placa", CASE WHEN f.novedad_id IS NULL THEN 'Trabajo' ELSE 'Novedad' END AS "De", f.subida AS "En el servidor"
    FROM tt.fotos f JOIN tt.empresas e ON e.id = f.empresa_id LEFT JOIN tt.intervenciones i ON i.id = f.intervencion_id
    LEFT JOIN tt.novedades n ON n.id = f.novedad_id JOIN tt.vehiculos v ON v.id = coalesce(i.vehiculo_id, n.vehiculo_id) ORDER BY f.tomada_en`],
  ['Catálogo de tareas', `SELECT codigo AS "Código", nombre AS "Tarea", sistema AS "Sistema", intervalo_km AS "Cada (km)", intervalo_dias AS "Cada (días)",
      intervalo_horas AS "Cada (horas)", activo AS "Activa" FROM tt.plantillas_tarea ORDER BY nombre`],
];

// Lo arma en memoria: alcanza para una flota mediana. Una muy grande necesitará escribirlo por partes.
export async function exportar(c: PoolClient): Promise<Buffer> {
  const libro = new ExcelJS.Workbook();
  for (const [nombre, sql] of HOJAS) {
    const r = await c.query(sql);
    const h = libro.addWorksheet(nombre, { views: [{ state: 'frozen', ySplit: 1 }] });
    h.columns = r.fields.map((f) => ({ header: f.name, key: f.name, width: Math.max(12, f.name.length + 3) }));
    h.getRow(1).font = { bold: true };
    for (const fila of r.rows) h.addRow(Object.fromEntries(Object.entries(fila).map(([k, v]) => [k, typeof v === 'boolean' ? (v ? 'Sí' : 'No') : v])));
  }
  return Buffer.from(await libro.xlsx.writeBuffer());
}
