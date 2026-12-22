import { BadRequestException, ConflictException, ForbiddenException } from '@nestjs/common';
import { Rol, Sesion } from '../auth/sesion';

// Permisos por rol según la sección "Roles y permisos" de la matriz de requerimientos.
export function exigirRol(sesion: Sesion, roles: Rol[]): void {
  if (!roles.includes(sesion.rol)) throw new ForbiddenException('Su rol no puede hacer esta acción');
}

// Errores de PostgreSQL causados por la petición: único (23505) → 409; llave foránea (23503) y CHECK (23514) → 400.
export async function traducirErrorDb<T>(operacion: () => Promise<T>): Promise<T> {
  try {
    return await operacion();
  } catch (e: any) {
    if (e?.code === '23505') throw new ConflictException('Ya existe un registro con esos datos (código o placa repetidos)');
    if (e?.code === '23503' || e?.code === '23514') {
      throw new BadRequestException('Algún dato no es válido o apunta a un registro que no existe');
    }
    // Una regla de negocio de la base, con su explicación.
    if (e?.code === 'TT422') throw new BadRequestException(e.message);
    throw e;
  }
}
