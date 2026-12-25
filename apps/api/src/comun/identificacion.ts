import { BadRequestException } from '@nestjs/common';

// Peso de cada cifra, de derecha a izquierda, para el dígito de verificación que define la DIAN.
const PESOS = [3, 7, 13, 17, 19, 23, 29, 37, 41, 43];

export function digitoVerificacion(numero: string): number {
  const resto = [...numero].reverse().reduce((suma, c, i) => suma + Number(c) * PESOS[i], 0) % 11;
  return resto > 1 ? 11 - resto : resto;
}

// Acepta puntos, espacios y guion, y devuelve siempre 900123456-8: así el mismo NIT no entra dos veces.
// Comprueba que esté bien escrito, no que la empresa exista ni que quien lo escribe la represente.
export function nit(v: unknown): string {
  const m = typeof v === 'string' && v.length <= 30 ? /^(\d{6,10})-(\d)$/.exec(v.replace(/[.\s]/g, '')) : null;
  if (!m) throw new BadRequestException('Escriba el NIT con su dígito de verificación, por ejemplo 900123456-8');
  if (digitoVerificacion(m[1]) !== Number(m[2])) {
    throw new BadRequestException('El dígito de verificación no corresponde a ese NIT. Revíselo en el RUT.');
  }
  return `${m[1]}-${m[2]}`;
}

export interface Documento { tipo: string; numero: string }

// Cédula de ciudadanía, cédula de extranjería o permiso por protección temporal. No tienen dígito de verificación:
// solo se comprueba la forma.
export function documento(v: unknown): Documento {
  const d = typeof v === 'object' && v !== null ? (v as Record<string, unknown>) : {};
  if (typeof d.tipo !== 'string' || !['CC', 'CE', 'PPT'].includes(d.tipo)) throw new BadRequestException('documento.tipo debe ser CC, CE o PPT');
  const numero = typeof d.numero === 'string' && d.numero.length <= 30 ? d.numero.replace(/[.\s]/g, '') : '';
  if (!/^[1-9]\d{3,9}$/.test(numero)) throw new BadRequestException('Escriba el número de documento, de 4 a 10 cifras');
  return { tipo: d.tipo, numero };
}
