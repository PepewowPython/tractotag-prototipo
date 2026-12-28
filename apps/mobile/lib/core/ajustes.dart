import 'platform/boveda.dart';

/// Cómo se ve la app en este celular (RF-48, RF-49). No se envía al servidor y sigue igual al cerrar la sesión.
enum Tema { claro, oscuro, celular }

/// [factor] multiplica el tamaño que la persona ya puso en su celular. No hay uno pequeño: nada se lee por debajo de 12.
enum Letra {
  normal(1),
  grande(1.15),
  muyGrande(1.3);

  const Letra(this.factor);
  final double factor;

  /// Más allá de esto las pantallas no se pueden usar, salvo que el celular ya venga más grande.
  static const maximo = 2.0;
}

enum Distancia { km, millas }

class Ajustes {
  const Ajustes({this.tema = Tema.claro, this.letra = Letra.normal, this.distancia = Distancia.km});
  final Tema tema;
  final Letra letra;
  final Distancia distancia;

  Ajustes con({Tema? tema, Letra? letra, Distancia? distancia}) =>
      Ajustes(tema: tema ?? this.tema, letra: letra ?? this.letra, distancia: distancia ?? this.distancia);

  static Future<Ajustes> leer(Boveda b) async => Ajustes(
    tema: Tema.values.asNameMap()[await b.leer('tema')] ?? Tema.claro,
    letra: Letra.values.asNameMap()[await b.leer('letra')] ?? Letra.normal,
    distancia: Distancia.values.asNameMap()[await b.leer('distancia')] ?? Distancia.km,
  );

  Future<void> guardar(Boveda b) async {
    await b.escribir('tema', tema.name);
    await b.escribir('letra', letra.name);
    await b.escribir('distancia', distancia.name);
  }
}

/// Los de este momento. Son globales porque también los usan los avisos en segundo plano y las reglas, que no tienen pantalla.
Ajustes ajustes = const Ajustes();

bool get enMillas => ajustes.distancia == Distancia.millas;
