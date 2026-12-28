// Los correos que manda Tractotag, en los idiomas de la app. El asunto no lleva el código: se ve en la pantalla bloqueada.

export const IDIOMAS = ['es', 'en', 'pt', 'de', 'fr'] as const;
export type Idioma = (typeof IDIOMAS)[number];
export interface Codigo { codigo: string; empresa?: string }
interface Mensaje { subject: string; text: string; html: string }

interface Textos {
  clave: string; pideClave: string; registro: string; pideRegistro: string; dura: string; ignore: string;
  yaTiene: string; explicaYaTiene: string;
}

const TEXTOS: Record<Idioma, Textos> = {
  es: {
    clave: 'Código para cambiar su contraseña de Tractotag', pideClave: 'Escriba este código en la app para poner una contraseña nueva:',
    registro: 'Código para crear su cuenta de Tractotag', pideRegistro: 'Escriba este código en la app para terminar de crear su cuenta:',
    dura: 'Sirve una sola vez y vence en 15 minutos.', ignore: 'Si usted no lo pidió, ignore este mensaje. No le dé el código a nadie: Tractotag nunca se lo va a pedir.',
    yaTiene: 'Usted ya tiene una cuenta de Tractotag',
    explicaYaTiene: 'Alguien intentó crear una cuenta con este correo, pero ya tiene una. Entre con ella o toque "Olvidé mi contraseña". Si no fue usted, no tiene que hacer nada.',
  },
  en: {
    clave: 'Code to change your Tractotag password', pideClave: 'Enter this code in the app to set a new password:',
    registro: 'Code to create your Tractotag account', pideRegistro: 'Enter this code in the app to finish creating your account:',
    dura: 'It works once and expires in 15 minutes.', ignore: 'If you did not ask for it, ignore this message. Do not give the code to anyone: Tractotag will never ask you for it.',
    yaTiene: 'You already have a Tractotag account',
    explicaYaTiene: 'Someone tried to create an account with this email, but it already has one. Sign in with it or tap "I forgot my password". If it was not you, there is nothing you need to do.',
  },
  pt: {
    clave: 'Código para mudar sua senha do Tractotag', pideClave: 'Digite este código no aplicativo para criar uma senha nova:',
    registro: 'Código para criar sua conta do Tractotag', pideRegistro: 'Digite este código no aplicativo para terminar de criar sua conta:',
    dura: 'Funciona uma só vez e vence em 15 minutos.', ignore: 'Se não foi você que pediu, ignore esta mensagem. Não dê o código a ninguém: o Tractotag nunca vai pedi-lo.',
    yaTiene: 'Você já tem uma conta do Tractotag',
    explicaYaTiene: 'Alguém tentou criar uma conta com este e-mail, mas ele já tem uma. Entre com ela ou toque em "Esqueci minha senha". Se não foi você, não precisa fazer nada.',
  },
  de: {
    clave: 'Code zum Ändern Ihres Tractotag-Passworts', pideClave: 'Geben Sie diesen Code in der App ein, um ein neues Passwort festzulegen:',
    registro: 'Code zum Erstellen Ihres Tractotag-Kontos', pideRegistro: 'Geben Sie diesen Code in der App ein, um Ihr Konto fertig zu erstellen:',
    dura: 'Er gilt einmal und läuft in 15 Minuten ab.', ignore: 'Wenn Sie ihn nicht angefordert haben, ignorieren Sie diese Nachricht. Geben Sie den Code niemandem: Tractotag wird Sie nie danach fragen.',
    yaTiene: 'Sie haben bereits ein Tractotag-Konto',
    explicaYaTiene: 'Jemand wollte mit dieser E-Mail-Adresse ein Konto erstellen, aber es gibt schon eines. Melden Sie sich damit an oder tippen Sie auf „Passwort vergessen“. Wenn Sie das nicht waren, müssen Sie nichts tun.',
  },
  fr: {
    clave: 'Code pour changer votre mot de passe Tractotag', pideClave: 'Saisissez ce code dans l’application pour choisir un nouveau mot de passe :',
    registro: 'Code pour créer votre compte Tractotag', pideRegistro: 'Saisissez ce code dans l’application pour terminer la création de votre compte :',
    dura: 'Il sert une seule fois et expire dans 15 minutes.', ignore: 'Si vous ne l’avez pas demandé, ignorez ce message. Ne donnez ce code à personne : Tractotag ne vous le demandera jamais.',
    yaTiene: 'Vous avez déjà un compte Tractotag',
    explicaYaTiene: 'Quelqu’un a essayé de créer un compte avec cette adresse, mais elle en a déjà un. Connectez-vous avec ou touchez « Mot de passe oublié ». Si ce n’était pas vous, vous n’avez rien à faire.',
  },
};

const escapar = (t: string) => t.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

function armar(idioma: Idioma, asunto: string, parrafos: string[], codigos: Codigo[] = []): Mensaje {
  const [primero, ...resto] = parrafos;
  const p = (t: string) => `<p style="margin:0 0 16px">${escapar(t)}</p>`;
  const deQuien = (c: Codigo) => c.empresa?.replace(/\s+/g, ' ');
  return {
    subject: asunto,
    text: [primero, ...codigos.map((c) => (c.empresa ? `${deQuien(c)}: ${c.codigo}` : c.codigo)), ...resto, 'Tractotag'].join('\n\n'),
    html: `<!doctype html><html lang="${idioma}"><body style="margin:0;padding:24px;background:#fff;color:#1b1f1d;font:16px/1.5 Arial,sans-serif">`
      + `<div style="max-width:480px">${p(primero)}`
      + codigos.map((c) => `<p style="margin:0 0 16px">${c.empresa ? `${escapar(deQuien(c)!)}<br>` : ''}<strong style="font-size:30px;letter-spacing:4px">${c.codigo}</strong></p>`).join('')
      + `${resto.map(p).join('')}<p style="margin:24px 0 0;color:#56605b">Tractotag</p></div></body></html>`,
  };
}

export function mensajeCodigo(motivo: 'clave' | 'registro', idioma: Idioma, codigos: Codigo[]): Mensaje {
  const t = TEXTOS[idioma];
  return armar(idioma, t[motivo], [motivo === 'clave' ? t.pideClave : t.pideRegistro, t.dura, t.ignore], codigos);
}

export function mensajeYaTiene(idioma: Idioma): Mensaje {
  const t = TEXTOS[idioma];
  return armar(idioma, t.yaTiene, [t.explicaYaTiene]);
}
