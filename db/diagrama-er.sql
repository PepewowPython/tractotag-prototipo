-- Escribe docs/diagrama-entidad-relacion.md a partir de una base migrada. Uso:  make diagrama-er
-- scripts/verificar-db.sh compara el archivo con la base: si una migración cambia el esquema, hay que regenerarlo.
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on
\pset footer off

CREATE TEMP TABLE grupo (orden int, titulo text, detalle text, tablas text[]);
INSERT INTO grupo VALUES
  (1, 'Organización y acceso', 'La empresa es la raíz: todo lo demás le pertenece.', '{empresas,usuarios,dispositivos,refresh_tokens,codigos_correo}'),
  (2, 'Flota', 'Cada vehículo toma sus posiciones de la configuración de ejes.', '{configuraciones,vehiculos,posiciones,acoples,lecturas_km,reportes}'),
  (3, 'Catálogo y piezas', 'Una pieza se monta en una posición mediante una instalación, que guarda desde y hasta cuándo. La factura de compra agrupa lo que llegó junto.', '{tipos_pieza,plantillas_tarea,proveedores,precios_repuesto,facturas_compra,piezas,instalaciones}'),
  (4, 'Mantenimiento', 'La tarea es lo que hay que hacer; la intervención, lo que se hizo.', '{tareas_programadas,intervenciones,novedades,fotos}'),
  (5, 'Cobro', 'Solo las escribe la base o el dueño; la aplicación las lee.', '{periodos_vehiculo,precios,suscripciones,anos_pagados,cobros,pagos,uvt}'),
  (6, 'Administración', 'Papeles que vencen, compras por aprobar, inventarios y lo que se paga además de los repuestos.', '{documentos,solicitudes,gastos,inventarios}'),
  (7, 'Mecánicos externos', 'Un trabajo da acceso a un solo vehículo por unos días. El mecánico manda cotizaciones con fotos, y quien lo llamó las aprueba o las rechaza.', '{trabajos_externos,cotizaciones_externas,fotos_externas}'),
  (8, 'Control', 'Trazabilidad y sincronización.', '{bitacora,lotes_sync,ediciones_campo}');

CREATE TEMP VIEW tabla AS
SELECT c.oid, c.relname::text AS nombre FROM pg_class c WHERE c.relnamespace = 'tt'::regnamespace AND c.relkind = 'r';

DO $$ DECLARE sobran text; BEGIN
  SELECT string_agg(x, ', ') INTO sobran FROM (
    (SELECT nombre FROM tabla EXCEPT SELECT unnest(tablas) FROM grupo) UNION ALL (SELECT unnest(tablas) FROM grupo EXCEPT SELECT nombre FROM tabla)) f(x);
  IF sobran IS NOT NULL THEN RAISE EXCEPTION 'Ponga o quite estas tablas en los grupos de db/diagrama-er.sql: %', sobran; END IF;
END $$;

-- Las llaves foráneas, sin empresa_id ni quién creó o anuló: están en casi todas y taparían el dibujo.
CREATE TEMP VIEW relacion AS
SELECT k.conrelid, k.conname, h.nombre AS hija, p.nombre AS padre, x.columnas, x.obligatoria,
       EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = k.conrelid AND i.indisunique AND i.indpred IS NULL AND i.indexprs IS NULL
               AND (SELECT array_agg(a ORDER BY a) FROM unnest(i.indkey::int2[]) a) = (SELECT array_agg(a ORDER BY a) FROM unnest(k.conkey) a)) AS unica
FROM pg_constraint k JOIN tabla h ON h.oid = k.conrelid JOIN tabla p ON p.oid = k.confrelid
CROSS JOIN LATERAL (SELECT string_agg(a.attname, ', ' ORDER BY u.n) AS columnas, bool_and(a.attnotnull) AS obligatoria
  FROM unnest(k.conkey) WITH ORDINALITY u(num, n) JOIN pg_attribute a ON a.attrelid = k.conrelid AND a.attnum = u.num
  WHERE a.attname <> 'empresa_id' OR p.nombre = 'empresas') x
WHERE k.contype = 'f' AND x.columnas NOT IN ('creado_por', 'anulado_por')
  AND (x.columnas <> 'empresa_id' OR h.nombre IN ('usuarios', 'vehiculos', 'suscripciones'));

CREATE TEMP VIEW entidad AS
SELECT t.nombre, format(E'  %s {\n%s\n  }', t.nombre, string_agg(format('    %s %s%s%s',
         regexp_replace(ty.typname, '^_(.*)', '\1_lista'), a.attname,
         CASE WHEN llave.pk AND llave.fk THEN ' PK, FK' WHEN llave.pk THEN ' PK' WHEN llave.fk THEN ' FK' ELSE '' END,
         CASE WHEN a.attnotnull THEN '' ELSE ' "opcional"' END), E'\n' ORDER BY a.attnum)) AS texto
FROM tabla t JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum > 0 AND NOT a.attisdropped JOIN pg_type ty ON ty.oid = a.atttypid
CROSS JOIN LATERAL (SELECT coalesce(bool_or(k.contype = 'p'), false) AS pk, coalesce(bool_or(k.contype = 'f'), false) AS fk
                    FROM pg_constraint k WHERE k.conrelid = t.oid AND a.attnum = ANY (k.conkey)) llave
GROUP BY t.nombre;

SELECT format(E'# Tractotag — Diagrama entidad-relación

Generado desde la base con `make diagrama-er`: no se edita a mano. Son %s tablas del esquema `tt`. Qué guarda cada una y sus reglas están en el [modelo de datos](modelo-de-datos.md); los demás diagramas, en [diagramas](diagramas.md).

- **PK** es llave primaria y **FK**, llave foránea. "Opcional" es que puede quedar vacío.
- Una tabla dibujada sin campos tiene los suyos en otro grupo.
- No se dibujan las líneas de `empresa_id` (casi todas las tablas la llevan y apunta a `empresas`), `creado_por` ni `anulado_por` (apuntan a `usuarios`).', (SELECT count(*) FROM tabla));

SELECT format(E'\n## %s. %s\n\n%s\n\n```mermaid\nerDiagram\n%s%s\n```', g.orden, g.titulo, g.detalle,
  coalesce((SELECT string_agg(format('  %s %s--%s %s : "%s"', r.padre, CASE WHEN r.obligatoria THEN '||' ELSE '|o' END, CASE WHEN r.unica THEN 'o|' ELSE 'o{' END, r.hija, r.columnas),
              E'\n' ORDER BY r.padre COLLATE "C", r.hija COLLATE "C", r.columnas COLLATE "C") || E'\n' FROM relacion r WHERE r.hija = ANY (g.tablas)), ''),
  (SELECT string_agg(e.texto, E'\n' ORDER BY array_position(g.tablas, e.nombre)) FROM entidad e WHERE e.nombre = ANY (g.tablas)))
FROM grupo g ORDER BY g.orden;
