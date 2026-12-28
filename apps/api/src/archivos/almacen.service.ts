import { createHmac, timingSafeEqual } from 'node:crypto';
import { mkdir, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { ForbiddenException, Inject, Injectable } from '@nestjs/common';
import { CONFIG, Config } from '../config';

export const MINUTOS_URL = 10;

// Lo que autoriza una URL firmada. Va en la propia URL: quien la tiene puede usarla hasta que venza.
export interface Permiso {
  metodo: 'GET' | 'PUT';
  ruta: string;
  vence: number; // segundos desde 1970
  usuario: string; // quién la pidió
  max: number; // bytes permitidos al subir
}

// Guarda fotos y reportes en una carpeta y entrega URL firmadas, como lo haría un bucket. Para pasar a
// Cloud Storage se cambia esta clase: la app solo conoce la URL que recibe.
@Injectable()
export class AlmacenService {
  private readonly llave: Buffer;

  constructor(@Inject(CONFIG) private readonly config: Config) {
    this.llave = createHmac('sha256', config.jwtSecret).update('tractotag:archivos').digest();
  }

  private firma(p: Permiso): string {
    return createHmac('sha256', this.llave).update([p.metodo, p.ruta, p.vence, p.usuario, p.max].join('\n')).digest('base64url');
  }

  url(metodo: 'GET' | 'PUT', ruta: string, usuario: string, max = 0) {
    const vence = Math.floor(Date.now() / 1000) + MINUTOS_URL * 60;
    const p: Permiso = { metodo, ruta, vence, usuario, max };
    const q = new URLSearchParams({ vence: String(vence), usuario, max: String(max), firma: this.firma(p) });
    return { url: `${this.config.urlPublica}/v1/archivos/${ruta}?${q}`, vence_en: new Date(vence * 1000).toISOString() };
  }

  comprobar(p: Permiso, firma: string): void {
    const esperada = Buffer.from(this.firma(p));
    const recibida = Buffer.from(firma);
    if (esperada.length !== recibida.length || !timingSafeEqual(esperada, recibida)) {
      throw new ForbiddenException('La URL no es válida');
    }
    if (!(p.vence > Date.now() / 1000)) throw new ForbiddenException('La URL venció; pida otra');
  }

  // Las rutas las arma siempre el servidor con UUID y fechas; esto evita salir de la carpeta si algún día no.
  private archivo(ruta: string): string {
    if (!/^[\w-]+(\/[\w-]+)*\.(jpg|pdf|xlsx)$/.test(ruta)) throw new ForbiddenException('Ruta no válida');
    return join(this.config.carpetaArchivos, ruta);
  }

  async guardar(ruta: string, datos: Buffer): Promise<void> {
    const destino = this.archivo(ruta);
    await mkdir(dirname(destino), { recursive: true });
    const temporal = `${destino}.${process.pid}.${Date.now()}.tmp`;
    await writeFile(temporal, datos);
    await rename(temporal, destino); // nunca queda un archivo a medias
  }

  // Las fotos y los reportes de una cuenta que se borró completa.
  async borrarCarpeta(empresaId: string): Promise<void> {
    if (!/^[0-9a-f-]{36}$/.test(empresaId)) throw new Error('no es el id de una empresa');
    await rm(join(this.config.carpetaArchivos, empresaId), { recursive: true, force: true });
  }

  async borrar(ruta: string): Promise<void> {
    await rm(this.archivo(ruta), { force: true });
  }

  async leer(ruta: string): Promise<Buffer | null> {
    try {
      return await readFile(this.archivo(ruta));
    } catch (e: any) {
      if (e?.code === 'ENOENT') return null;
      throw e;
    }
  }
}
