// Configuración por variables de entorno. Falla al arrancar si falta algo, en vez de usar valores
// inventados: un JWT_SECRET por defecto o una empresa por defecto son agujeros de seguridad.

import { BORRADOR } from './legal/textos';

export interface Config {
  databaseUrl: string;
  jwtSecret: string;
  puerto: number;
  minutosToken: number;
  diasRefresh: number;
  // Un refresh token ya cambiado se acepta otra vez durante este lapso: con mala señal, el celular
  // puede perder la respuesta y reintentar con el mismo.
  graciaRefreshSegundos: number;
  carpetaArchivos: string;
  // Dirección con la que el celular llega a la API; con ella se arman las URL firmadas.
  urlPublica: string;
  // Identificador público de la app en Google. Sin él, el ingreso con Google queda apagado.
  googleClientId: string | null;
  googleLlaves: string;
  // Deja crear cuentas con contraseña desde la app. Apagado, las crea Tractotag.
  registroAbierto: boolean;
  // Por dónde salen los correos con códigos (RF-46, RF-47). Sin esto no se envía ninguno y la app no ofrece recuperar la contraseña.
  correo: { url: string; de: string } | null;
  // Cobra: muestra en la app cómo va la cuenta y no deja registrar a la que se atrasa en un pago (RF-44).
  cobros: boolean;
  // Qué versión de la app hay publicada. Son números de construcción (versionCode de Android). Con menos de minima, la app avisa
  // en rojo que esa versión ya no sirve; con menos de ultima, que hay una más nueva. Sin url no se avisa nada.
  app: { minima: number; ultima: number; url: string | null };
}

function requerida(nombre: string): string {
  const valor = process.env[nombre];
  if (!valor) throw new Error(`Falta la variable de entorno ${nombre}`);
  return valor;
}

function leerCorreo(): Config['correo'] {
  const url = process.env.SMTP_URL;
  if (url) return { url, de: requerida('CORREO_DE') };
  if (process.env.NODE_ENV === 'production' && process.env.REGISTRO_ABIERTO === '1') {
    throw new Error('REGISTRO_ABIERTO=1 necesita SMTP_URL: sin correo no se comprueba de quién es la cuenta');
  }
  return null;
}

// En producción no se crean cuentas con una política incompleta o sin revisar (artículos 9 y 12 de la Ley 1581 de 2012).
function exigirTextosLegales() {
  if (BORRADOR && process.env.NODE_ENV === 'production' && process.env.REGISTRO_ABIERTO === '1') {
    throw new Error('REGISTRO_ABIERTO=1 necesita la política y los términos completos y revisados: llene legal/datos.json');
  }
}

export function leerConfig(): Config {
  const jwtSecret = requerida('JWT_SECRET');
  if (jwtSecret.length < 32) throw new Error('JWT_SECRET debe tener al menos 32 caracteres');
  const correo = leerCorreo();
  exigirTextosLegales();
  return {
    databaseUrl: requerida('DATABASE_URL'),
    jwtSecret,
    puerto: Number(process.env.PORT ?? 3000),
    minutosToken: Number(process.env.MINUTOS_TOKEN ?? 15),
    diasRefresh: Number(process.env.DIAS_REFRESH ?? 30),
    graciaRefreshSegundos: Number(process.env.GRACIA_REFRESH_SEGUNDOS ?? 60),
    carpetaArchivos: requerida('CARPETA_ARCHIVOS'),
    urlPublica: requerida('URL_PUBLICA').replace(/\/$/, ''),
    googleClientId: process.env.GOOGLE_CLIENT_ID || null,
    registroAbierto: process.env.REGISTRO_ABIERTO === '1',
    correo,
    cobros: process.env.COBROS === '1',
    app: {
      minima: Number(process.env.APP_CONSTRUCCION_MINIMA ?? 0),
      ultima: Number(process.env.APP_CONSTRUCCION_ULTIMA ?? 0),
      url: process.env.APP_URL_DESCARGA || null,
    },
    // Solo las pruebas la cambian, para no depender de una cuenta real.
    googleLlaves: (process.env.NODE_ENV === 'test' && process.env.GOOGLE_JWKS_URL) || 'https://www.googleapis.com/oauth2/v3/certs',
  };
}

export const CONFIG = Symbol('CONFIG');
