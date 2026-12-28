// Manda un correo de verdad con la configuración actual.  Uso:  make probar-correo PARA=alguien@correo.com
import { leerConfig } from '../config';
import { CorreoService } from './correo.service';
import { mensajeCodigo } from './textos';

const para = process.argv[2];
const correo = new CorreoService(leerConfig());
if (!para?.includes('@') || !correo.activo) {
  console.error(correo.activo ? 'Falta la dirección: make probar-correo PARA=alguien@correo.com' : 'Faltan SMTP_URL y CORREO_DE en .env');
  process.exit(1);
}
void correo.enviar(para, mensajeCodigo('registro', 'es', [{ codigo: '000000' }])).then((ok) => {
  console.log(ok ? 'El servicio lo recibió. Mire si llegó a la bandeja de entrada y no a correo no deseado.' : 'No salió. El motivo está arriba.');
  process.exit(ok ? 0 : 1);
});
