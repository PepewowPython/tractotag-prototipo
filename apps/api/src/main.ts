import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { FastifyAdapter, NestFastifyApplication } from '@nestjs/platform-fastify';
import { AppModule } from './app.module';
import { RUTAS_CONECTOR } from './conector/permiso.controller';

async function arrancar() {
  // 5 MB alcanza para 500 cambios; las fotos tienen su propio límite.
  const app = await NestFactory.create<NestFastifyApplication>(
    AppModule,
    new FastifyAdapter({ bodyLimit: 5 * 1024 * 1024 }),
    // Sin los lectores de cuerpo de Nest, que también aceptan formularios. El JSON lo lee Fastify.
    { bodyParser: false },
  );
  // Rutas del contrato bajo /v1 (contracts/openapi.yaml). /health queda afuera para Cloud Run.
  app.setGlobalPrefix('v1', { exclude: ['health', 'borrar-cuenta', 'privacidad', 'terminos', ...RUTAS_CONECTOR] });
  // Fotos: el celular las envía como image/jpeg a una URL firmada (src/archivos).
  app.useBodyParser('image/jpeg', { bodyLimit: 1024 * 1024 });
  // El estándar OAuth pide un formulario en /conectar/token. El resto de la API sigue aceptando solo JSON.
  app.useBodyParser('application/x-www-form-urlencoded', { bodyLimit: 64 * 1024 }, (req: any, cuerpo, listo) => {
    if (req.url.split('?')[0] === '/conectar/token') return listo(null, new URLSearchParams(cuerpo.toString('utf8')));
    listo(Object.assign(new Error('Unsupported Media Type'), { statusCode: 415 }));
  });
  app.enableShutdownHooks();

  const puerto = Number(process.env.PORT ?? 3000);
  await app.listen(puerto, '0.0.0.0');
  console.log(`API de Tractotag escuchando en el puerto ${puerto}`);
}

arrancar();
