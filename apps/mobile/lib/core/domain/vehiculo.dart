/// Los tipos de vehículo, sus ejes y su equipo (RF-27, RF-37). Los códigos son los de la base.
library;

const tiposVehiculo = {
  'tractocamion': ('Tractocamión', 'Tractocamiones'),
  'camion': ('Camión', 'Camiones'),
  'bus': ('Bus', 'Buses'),
  'remolque': ('Remolque', 'Remolques'),
};

/// Las configuraciones de plantillas/, con los tipos que las usan.
const configuraciones = {
  '3S2': (['tractocamion', 'remolque'], '3S2'),
  'C2': (['camion'], '2 ejes, llantas dobles atrás'),
  'C2S': (['camion'], '2 ejes, llantas sencillas atrás'),
  'C3': (['camion'], '3 ejes, dobletroque'),
  'B2': (['bus'], '2 ejes, llantas dobles atrás'),
  'B2S': (['bus'], '2 ejes, llantas sencillas atrás'),
  'B3': (['bus'], '3 ejes'),
};

const suspensiones = {'ballesta': 'Ballestas', 'neumatica': 'Bolsas de aire y amortiguadores'};
const combustibles = {'diesel': 'Diésel', 'gas': 'Gas natural', 'gasolina': 'Gasolina'};
const frenos = {'aire': 'De aire', 'hidraulico': 'Hidráulicos'};

/// En los tractocamiones y remolques los frenos siempre son de aire y no hay de gasolina: no se pregunta.
bool preguntaFrenos(String tipo) => tipo == 'camion' || tipo == 'bus';
Map<String, String> combustiblesDe(String tipo) => {
  for (final MapEntry(:key, :value) in combustibles.entries)
    if (key != 'gasolina' || preguntaFrenos(tipo)) key: value,
};

/// Si una tarea del catálogo se le programa a un tipo de vehículo. Llega como texto JSON: '["camion","bus"]'.
bool aplicaA(String? aplica, String tipo) => aplica == null || aplica.contains('"$tipo"');
