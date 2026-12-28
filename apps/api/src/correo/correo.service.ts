import { Inject, Injectable, Logger } from '@nestjs/common';
import { createTransport, Transporter } from 'nodemailer';
import { CONFIG, Config } from '../config';

// Manda correos por SMTP (ADR 029). No sabe qué servicio hay detrás: se cambia con SMTP_URL.
@Injectable()
export class CorreoService {
  private readonly log = new Logger('Correo');
  private readonly transporte: Transporter | null;

  constructor(@Inject(CONFIG) private readonly config: Config) {
    this.transporte = config.correo
      ? createTransport({
          url: config.correo.url,
          // En producción el código nunca viaja sin cifrar.
          requireTLS: process.env.NODE_ENV === 'production',
          connectionTimeout: 10_000, greetingTimeout: 10_000, socketTimeout: 20_000,
          disableFileAccess: true, disableUrlAccess: true,
        } as object)
      : null;
  }

  get activo(): boolean {
    return this.transporte !== null;
  }

  // No lanza: quien lo pidió ya recibió su respuesta. El registro no lleva la dirección ni el contenido.
  async enviar(para: string, mensaje: { subject: string; text: string; html: string }): Promise<boolean> {
    if (!this.transporte) return false;
    for (let intento = 1; ; intento++) {
      try {
        // Como objeto: una coma en la dirección no agrega otro destinatario.
        await this.transporte.sendMail({ from: this.config.correo!.de, to: { name: '', address: para }, ...mensaje,
          headers: { 'Auto-Submitted': 'auto-generated' } });
        return true;
      } catch (e: any) {
        const rechazado = e?.responseCode >= 500;
        if (intento === 2 || rechazado) {
          this.log.error(`No se pudo enviar: ${e?.code ?? 'error'} ${e?.responseCode ?? ''}`);
          return false;
        }
        await new Promise((r) => setTimeout(r, 2000));
      }
    }
  }
}
