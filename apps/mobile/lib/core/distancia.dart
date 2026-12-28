import 'ajustes.dart';
import 'idioma.dart';

/// Millas o kilómetros (RF-49, ADR 029). La base y la API siempre guardan kilómetros enteros: aquí se convierte lo que se muestra y lo
/// que se escribe. Una milla entera vuelve a la misma milla.
const _kmPorMilla = 1.609344;

String get siglaDistancia => enMillas ? 'mi' : 'km';

int aUnidad(int km) => enMillas ? (km / _kmPorMilla).round() : km;

int aKm(int escrito) => enMillas ? (escrito * _kmPorMilla).round() : escrito;

/// 152.140, sin la unidad.
String distancia(int km) => miles(aUnidad(km));

/// 152.140 km, o 94.535 mi.
String conUnidad(int km) => '${distancia(km)} $siglaDistancia';

/// Los kilómetros de lo que se escribió. Si es lo mismo que se propuso, [antes], devuelve ese dato exacto y no uno redondeado.
int? leerKm(String texto, {int? antes}) {
  final n = int.tryParse(texto);
  if (n == null) return null;
  return antes != null && n == aUnidad(antes) ? antes : aKm(n);
}

/// Un costo cada 1.000 km, cada 1.000 de la unidad elegida.
num cadaMil(num costo) => enMillas ? costo * _kmPorMilla : costo;

/// Una recomendación del fabricante, en miles redondos como él la publica: 40.000 km son 25.000 mi.
String delFabricante(int km) => enMillas ? miles((km / _kmPorMilla / 1000).round() * 1000) : miles(km);
