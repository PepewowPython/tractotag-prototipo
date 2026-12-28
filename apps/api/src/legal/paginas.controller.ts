import { createHash } from 'node:crypto';
import { Controller, Get, Res } from '@nestjs/common';
import { Publico } from '../auth/sesion';
import { BORRADOR, POLITICA, TERMINOS } from './textos';

// Google Play pide la política en una página pública, además de dentro de la app. Es el mismo texto (tools/gen_legal.py).
const ESTILO = `
body{font:16px/1.6 system-ui,sans-serif;color:#1b1f1d;margin:0 auto;max-width:42rem;padding:2rem 1.25rem}
h1{line-height:1.2}h2{font-size:1.15rem;margin:2rem 0 .5rem}p{margin:0 0 .75rem}a{color:#1f4fd1}
.aviso{background:#fdf0c8;color:#6b4e00;padding:.75rem 1rem;border-radius:.5rem}
footer{border-top:1px solid #d5d9d7;margin-top:2.5rem;padding-top:1rem;font-size:.9rem}
`;
const CSP = `default-src 'none'; style-src 'sha256-${createHash('sha256').update(ESTILO).digest('base64')}'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`;

const escapar = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

function pagina(titulo: string, d: { version: string; texto: string }): string {
  const cuerpo = d.texto.split('\n').filter(Boolean)
    .map((l) => (l.startsWith('# ') ? `<h2>${escapar(l.slice(2))}</h2>` : `<p>${escapar(l)}</p>`)).join('\n');
  return `<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${titulo} de Tractotag</title><style>${ESTILO}</style></head><body><h1>${titulo} de Tractotag</h1>
${BORRADOR ? '<p class="aviso">Borrador sin revisar por un abogado. Solo para pruebas con datos ficticios.</p>' : ''}
${cuerpo}
<footer><p>Versión ${d.version}</p><p><a href="/privacidad">Política de datos</a> · <a href="/terminos">Términos de uso</a> · <a href="/borrar-cuenta">Borrar mi cuenta</a> · <a href="https://www.sic.gov.co">Superintendencia de Industria y Comercio</a></p></footer>
</body></html>`;
}
const PRIVACIDAD = pagina('Política de tratamiento de datos', POLITICA);
const USO = pagina('Términos de uso', TERMINOS);

@Controller()
export class PaginasLegalesController {
  private enviar(res: any, html: string) {
    res.header('content-type', 'text/html; charset=utf-8').header('content-security-policy', CSP)
      .header('x-content-type-options', 'nosniff').header('referrer-policy', 'no-referrer').send(html);
  }

  @Publico()
  @Get('privacidad')
  privacidad(@Res() res: any) {
    this.enviar(res, PRIVACIDAD);
  }

  @Publico()
  @Get('terminos')
  terminos(@Res() res: any) {
    this.enviar(res, USO);
  }
}
