import { BadRequestException } from '@nestjs/common';
import { uuid } from './validar';

// Campos que una petición puede cambiar. Lo que no está aquí se rechaza con 400, no se ignora en silencio.
export function camposPermitidos(body: Record<string, unknown>, permitidos: readonly string[]): string[] {
  const campos = Object.keys(body);
  const desconocidos = campos.filter((k) => !permitidos.includes(k));
  if (desconocidos.length > 0) {
    throw new BadRequestException(`Campos que no se pueden cambiar aquí: ${desconocidos.join(', ')}`);
  }
  if (campos.length === 0) throw new BadRequestException('No hay campos para cambiar');
  return campos;
}

// Arma "col1 = $2, col2 = $3" con nombres que vienen de listas fijas (nunca de la petición).
export function asignaciones(columnas: string[]): string {
  return columnas.map((c, i) => `${c} = $${i + 2}`).join(', ');
}

export function fecha(v: unknown, campo: string): string {
  const d = typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v) ? new Date(`${v}T00:00:00Z`) : null;
  // Volver a texto descarta días que no existen: JavaScript convierte 2026-02-31 en 2026-03-03.
  if (!d || Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== v) {
    throw new BadRequestException(`${campo} debe ser una fecha válida AAAA-MM-DD`);
  }
  return v as string;
}

export function opcional<T>(v: unknown, convertir: (x: unknown) => T): T | null {
  if (v === undefined || v === null || v === '') return null;
  return convertir(v);
}

// El id lo puede generar quien crea el registro (contrato); si no viene, lo pone la base.
export function idOpcional(v: unknown): string | null {
  return opcional(v, (x) => uuid(x, 'id'));
}

// Paginación por cursor. El cursor es opaco para el cliente: la última clave leída, en base64url.
export const POR_PAGINA = 200;

export function leerCursor(pagina: string | undefined): string | null {
  if (!pagina) return null;
  return Buffer.from(pagina, 'base64url').toString('utf8');
}

// Espera hasta POR_PAGINA + 1 filas: la sobrante solo indica que hay otra página.
export function paginar<T extends Record<string, any>>(filas: T[], clave: keyof T, porPagina = POR_PAGINA) {
  const datos = filas.slice(0, porPagina);
  const siguiente = filas.length > porPagina
    ? Buffer.from(String(datos[datos.length - 1][clave])).toString('base64url') : null;
  return { datos, siguiente };
}
