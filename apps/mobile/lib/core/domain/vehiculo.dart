/// Los tipos de vehículo, sus ejes y su equipo (RF-27, RF-37). Los códigos son los de la base.
library;

import '../idioma.dart';

Map<String, (String, String)> get tiposVehiculo => {
  'tractocamion': (tr('Tractocamión'), tr('Tractocamiones')),
  'camion': (tr('Camión'), tr('Camiones')),
  'bus': (tr('Bus'), tr('Buses')),
  'remolque': (tr('Remolque'), tr('Remolques')),
};

/// Las configuraciones de plantillas/, con los tipos que las usan.
Map<String, (List<String>, String)> get configuraciones => {
  '3S2': (['tractocamion', 'remolque'], '3S2'),
  'S3': (['remolque'], tr('3 ejes')),
  'C2': (['camion'], tr('2 ejes, llantas dobles atrás')),
  'C2S': (['camion'], tr('2 ejes, llantas sencillas atrás')),
  'C3': (['camion'], tr('3 ejes, dobletroque')),
  'B2': (['bus'], tr('2 ejes, llantas dobles atrás')),
  'B2S': (['bus'], tr('2 ejes, llantas sencillas atrás')),
  'B3': (['bus'], tr('3 ejes')),
};

/// Un remolque usa la parte de atrás del 3S2: para quien lo registra es, simplemente, de 2 ejes.
String nombreEjes(String? codigo, String tipo) => tipo == 'remolque' && codigo == '3S2' ? tr('2 ejes') : configuraciones[codigo]?.$2 ?? '';

Map<String, String> get suspensiones => {'ballesta': tr('Ballestas'), 'neumatica': tr('Bolsas de aire y amortiguadores')};
Map<String, String> get combustibles => {'diesel': tr('Diésel'), 'gas': tr('Gas natural'), 'gasolina': tr('Gasolina')};
Map<String, String> get frenos => {'aire': tr('De aire'), 'hidraulico': tr('Hidráulicos')};

/// En los tractocamiones y remolques los frenos siempre son de aire y no hay de gasolina: no se pregunta.
bool preguntaFrenos(String tipo) => tipo == 'camion' || tipo == 'bus';
Map<String, String> combustiblesDe(String tipo) => {
  for (final MapEntry(:key, :value) in combustibles.entries)
    if (key != 'gasolina' || preguntaFrenos(tipo)) key: value,
};

/// Si una tarea del catálogo se le programa a un tipo de vehículo. Llega como texto JSON: '["camion","bus"]'.
bool aplicaA(String? aplica, String tipo) => aplica == null || aplica.contains('"$tipo"');
