import { Inject, Injectable, OnModuleDestroy } from '@nestjs/common';
import { Pool, PoolClient, types } from 'pg';
import { CONFIG, Config } from '../config';
import { Sesion } from '../auth/sesion';

// Tipos según el contrato: un date viaja como 'AAAA-MM-DD' (pg lo volvería una fecha con hora y zona)
// y un numeric como número (pg lo entrega como texto). Los costos en COP caben sin perder precisión.
types.setTypeParser(types.builtins.DATE, (v) => v);
types.setTypeParser(types.builtins.NUMERIC, Number);

// Acceso a PostgreSQL. La API se conecta como tt_api (sin superusuario), así que Row Level Security
// aplica a todo. La empresa nunca la decide el cliente: sale del JWT ya verificado (Sesion).
@Injectable()
export class DbService implements OnModuleDestroy {
  private readonly pool: Pool;

  constructor(@Inject(CONFIG) private readonly config: Config) {
    this.pool = new Pool({ connectionString: config.databaseUrl, max: 10 });
  }

  // Corre fn dentro de una transacción con la empresa, el usuario y el rol de la sesión.
  // set_config(..., true) vale solo para esta transacción: al devolver la conexión al pool no queda
  // nada fijado, y la siguiente petición (de otra empresa) empieza sin empresa.
  async enSesion<T>(sesion: Sesion, fn: (c: PoolClient) => Promise<T>): Promise<T> {
    const c = await this.pool.connect();
    try {
      await c.query('BEGIN');
      await c.query(
        `SELECT set_config('app.empresa_id', $1, true), set_config('app.usuario_id', $2, true),
                set_config('app.rol', $3, true), set_config('app.dispositivo_id', $4, true)`,
        [sesion.empresaId, sesion.usuarioId, sesion.rol, sesion.dispositivoId ?? ''],
      );
      const resultado = await fn(c);
      await c.query('COMMIT');
      return resultado;
    } catch (e) {
      await c.query('ROLLBACK').catch(() => undefined);
      throw e;
    } finally {
      c.release();
    }
  }

  // Igual que enSesion, para peticiones que escriben: toma el candado de la sincronización antes de tocar
  // filas. Sin esto, una escritura y un /sync/pull simultáneos podrían bloquearse entre sí.
  async escribir<T>(sesion: Sesion, fn: (c: PoolClient) => Promise<T>): Promise<T> {
    return this.enSesion(sesion, async (c) => {
      await c.query('SELECT tt.bloquear_escritura()');
      return fn(c);
    });
  }

  // Igual que escribir, para el trabajo nuevo: una cuenta con un pago atrasado no puede registrar (RF-44). Lo que tiene que ver con
  // la persona o con sus datos (contraseña, desactivar usuarios, permisos, borrar la cuenta) usa escribir y siempre se puede.
  async registrar<T>(sesion: Sesion, fn: (c: PoolClient) => Promise<T>): Promise<T> {
    return this.escribir(sesion, async (c) => {
      await this.exigirAlDia(c);
      return fn(c);
    });
  }

  async exigirAlDia(c: PoolClient): Promise<void> {
    if (this.config.cobros) await c.query('SELECT tt.exigir_al_dia()');
  }

  // Consultas sin empresa: solo el login (tt.usuario_para_login) y el chequeo de salud.
  async sinSesion<T = Record<string, unknown>>(sql: string, parametros: unknown[] = []): Promise<T[]> {
    const r = await this.pool.query(sql, parametros);
    return r.rows as T[];
  }

  async onModuleDestroy() {
    await this.pool.end();
  }
}
