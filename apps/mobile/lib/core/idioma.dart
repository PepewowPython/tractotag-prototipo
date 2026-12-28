import 'dart:ui';

import 'ajustes.dart';
import 'idiomas/aleman.dart';
import 'idiomas/frances.dart';
import 'idiomas/ingles.dart';
import 'idiomas/millas.dart';
import 'idiomas/portugues.dart';
import 'platform/boveda.dart';

/// Los idiomas de la app (RF-41, ADR 025). [nombre] va en su propio idioma, para que cada quien reconozca el suyo.
enum Idioma {
  es('Español', Locale('es', 'CO'), {}),
  en('English', Locale('en'), ingles),
  pt('Português', Locale('pt'), portugues),
  de('Deutsch', Locale('de'), aleman),
  fr('Français', Locale('fr'), frances);

  const Idioma(this.nombre, this.region, this.textos);
  final String nombre;
  final Locale region;

  /// La llave es el texto en español.
  final Map<String, String> textos;
}

/// El idioma de este momento. Es global porque también lo usan los avisos en segundo plano y las reglas, que no tienen pantalla.
Idioma idiomaActual = Idioma.es;

final _km = RegExp(r'\bkm\b');

/// El texto en el idioma de la persona. [valores] reemplaza {0}, {1}… Sin traducción se ve el español.
///
/// Lo que se guarda o se envía va en español: esto es solo para mostrar.
String tr(String texto, [List<Object?> valores = const []]) {
  final clave = enMillas ? textosEnMillas[texto] ?? texto : texto;
  var t = idiomaActual.textos[clave] ?? clave;
  // "km" se escribe igual en los cinco idiomas. Los números ya vienen convertidos en [valores].
  if (enMillas) t = t.replaceAll(_km, 'mi');
  return valores.isEmpty ? t : t.replaceAllMapped(RegExp(r'\{(\d+)\}'), (m) => '${valores[int.parse(m[1]!)]}');
}

final _posicion = RegExp(r'^(.+?)(?:, eje (\d+))?(?:, lado (izquierdo|derecho))?$');

/// Un nombre que viene de la base: tarea, posición o clase de pieza. Si lo puso la empresa, queda como lo escribió.
String trDato(String nombre) {
  if (idiomaActual == Idioma.es) return nombre;
  if (idiomaActual.textos[nombre] case final t?) return t;
  if (nombre.startsWith('Cambia por ')) return tr('Cambia por {0}', [nombre.substring(11)]);
  final m = _posicion.firstMatch(nombre)!;
  return [
    tr(m[1]!),
    if (m[2] case final eje?) tr('eje {0}', [eje]),
    if (m[3] case final lado?) tr('lado $lado'),
  ].join(', ');
}

/// Para seguir una frase con un nombre. En alemán los sustantivos conservan la mayúscula.
String enFrase(String texto) => idiomaActual == Idioma.de ? texto : texto.toLowerCase();

/// 152140 → 152.140, o como se escriba en el idioma.
String miles(int n) => n.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+$)'),
  (_) => switch (idiomaActual) {
    Idioma.en => ',',
    Idioma.fr => '\u00a0',
    _ => '.',
  },
);

/// 24/12/2026. En inglés el año va primero: 12/24 y 24/12 se confunden entre países.
String fechaCorta(DateTime f) => switch (idiomaActual) {
  Idioma.en => '${f.year}-${'${f.month}'.padLeft(2, '0')}-${'${f.day}'.padLeft(2, '0')}',
  Idioma.de => '${f.day}.${f.month}.${f.year}',
  _ => '${f.day}/${f.month}/${f.year}',
};

/// Lee el idioma elegido. Con la app abierta y sin elección, usa el del celular si está en la lista y lo anota: el trabajo en
/// segundo plano no siempre puede preguntarle al sistema.
Future<void> cargarIdioma(Boveda boveda, {bool abierta = false}) async {
  final elegido = Idioma.values.asNameMap()[await boveda.leer('idioma')];
  if (elegido == null && abierta) {
    idiomaActual = Idioma.values.asNameMap()[PlatformDispatcher.instance.locale.languageCode] ?? Idioma.es;
    await boveda.escribir('idioma_del_celular', idiomaActual.name);
    return;
  }
  idiomaActual = elegido ?? Idioma.values.asNameMap()[await boveda.leer('idioma_del_celular')] ?? Idioma.es;
}

/// El servidor deja este nombre en los trabajos de quien borró su cuenta (RF-42). Los demás nombres no se traducen.
String? quienFue(String? nombre) => nombre == 'Usuario eliminado' ? tr('Usuario eliminado') : nombre;
