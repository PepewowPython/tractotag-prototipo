import { BadRequestException } from '@nestjs/common';

// Validación mínima de la forma de las peticiones. Las reglas de negocio de cada cambio las aplica
// PostgreSQL (tt.sync_push), que devuelve los rechazos por fila.

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function esObjeto(v: unknown): v is Record<string, unknown> {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

export function uuid(v: unknown, campo: string): string {
  if (typeof v !== 'string' || !UUID.test(v)) throw new BadRequestException(`${campo} debe ser un UUID`);
  return v.toLowerCase();
}

export function texto(v: unknown, campo: string, max = 200): string {
  if (typeof v !== 'string' || v.trim() === '' || v.length > max) {
    throw new BadRequestException(`${campo} es obligatorio (máximo ${max} caracteres)`);
  }
  return v.trim();
}

export function entero(v: unknown, campo: string, min: number, max: number, porDefecto?: number): number {
  if ((v === undefined || v === '') && porDefecto !== undefined) return porDefecto;
  const n = typeof v === 'number' || (typeof v === 'string' && v.trim() !== '') ? Number(v) : NaN;
  if (!Number.isSafeInteger(n) || n < min || n > max) {
    throw new BadRequestException(`${campo} debe ser un entero entre ${min} y ${max}`);
  }
  return n;
}

export function numero(v: unknown, campo: string, min: number, max: number): number {
  const n = typeof v === 'number' || (typeof v === 'string' && v.trim() !== '') ? Number(v) : NaN;
  if (!Number.isFinite(n) || n < min || n > max) {
    throw new BadRequestException(`${campo} debe ser un número entre ${min} y ${max}`);
  }
  return n;
}

export function claveNueva(v: unknown, campo: string): string {
  if (typeof v !== 'string' || v.length < 10 || v.length > 200) {
    throw new BadRequestException(`${campo} debe tener entre 10 y 200 caracteres`);
  }
  return v;
}

export function correo(v: unknown): string {
  const c = texto(v, 'correo', 200).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(c)) throw new BadRequestException('correo no es válido');
  return c;
}
