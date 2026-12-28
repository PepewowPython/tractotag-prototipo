// Qué se ve y qué se dice en cada escena. Los clips los graba apps/mobile/tool/grabar_video.dart.
//
// Cada paso del clip: e = espera antes del toque, p = pausa después, v = velocidad, salta = cuadros de carga que se omiten, cam = [x, y, acercamiento] en puntos de la
// pantalla (360 × 760), pie = la frase que acompaña ese paso.

export const LARGO = [
  { tipo: 'gancho', pulsos: 15 },
  { tipo: 'marca', pulsos: 8, frase: 'El mantenimiento de cada camión, pieza por pieza' },
  {
    clip: '01-flota', lado: 'd', titulo: ['Toda la flota,', 'en una lista'],
    pasos: [{ p: 0.9, pie: 'Lo vencido va primero' }, { p: 0.35, v: 1.1, pie: 'Tractocamiones, camiones y buses' }, { v: 1.4 }, { p: 0.1, cam: [180, 420, 1.25] }],
  },
  {
    clip: '02-diagrama', lado: 'i', titulo: ['El camión', 'es el mapa'],
    pasos: [
      { p: 0.1, pie: 'Abra el vehículo' },
      { e: 0.5, p: 0.5 },
      { e: 0.5, p: 0.55, cam: [180, 330, 1.2], pie: 'Toque el eje' },
      { e: 0.5, p: 0.5, cam: [150, 330, 1.4], pie: 'Toque la llanta' },
      { p: 1.5, cam: [180, 600, 1.4], pie: 'Su estado, su repuesto y lo que cuesta' },
    ],
  },
  {
    clip: '03-requinteo', lado: 'd', titulo: ['¿Cuánto', 'se aprieta?'],
    pasos: [
      { p: 0.7, cam: [180, 300, 1.35], pie: 'El torque recomendado, a la mano' },
      { v: 0.6, p: 1.2, pie: '520 es poco: la app avisa' },
      { v: 0.6, p: 0.7, pie: '640 está en el rango' },
      { cam: [180, 380, 1] },
      { e: 0.5, p: 0.6, pie: 'Queda guardado, con quién y cuándo' },
    ],
  },
  {
    clip: '04-cambio', lado: 'i', titulo: ['Sale una llanta,', 'entra otra'],
    pasos: [
      { e: 0.25, p: 0.1, v: 1.5, pie: 'Desde el mismo dibujo' },
      { e: 0.3, p: 0.1, v: 1.5 },
      { p: 0.1 },
      { e: 0.4, p: 0.2, v: 1.3 },
      { e: 0.35, p: 0.35, cam: [180, 380, 1.3], pie: 'Diga por qué se retira' },
      { e: 0.45, p: 0.5, cam: [180, 480, 1.3], pie: 'Elija la que está en bodega' },
      { e: 0.45, p: 1.2, cam: [180, 480, 1.2], pie: 'La historia de cada una sigue con ella' },
    ],
  },
  {
    clip: '05-sin-senal', lado: 'd', noche: true, senal: true, titulo: ['Sin señal,', 'igual trabaja'],
    pasos: [
      { p: 0.4, cam: [180, 260, 1.25] },
      { e: 0.4, p: 0.6, corta: true, pie: 'En el patio o en la carretera' },
      { p: 0.3, cam: [180, 380, 1] },
      { e: 0.35, p: 0.1, v: 1.2 },
      { v: 1.2, p: 0.2, pie: 'Anote el kilometraje' },
      { e: 0.35, p: 0.6, pie: 'Se guarda en el celular' },
      { p: 0.6, cam: [180, 330, 1.25], pie: 'Espera ahí hasta que haya señal' },
      { e: 0.4, p: 0.9, vuelve: true, pie: 'Vuelve la señal y sale solo' },
    ],
  },
  {
    clip: '06-conductor', lado: 'i', titulo: ['El conductor', 'avisa a tiempo'],
    pasos: [
      { p: 0.1, pie: 'Se encendió una luz en el tablero' },
      { e: 0.45, p: 0.15, v: 1.3 },
      { e: 0.35, p: 0.2 },
      { p: 0.1, cam: [180, 340, 1.25], pie: 'Escoge cuál' },
      { e: 0.45, p: 0.2 },
      { p: 1.7, cam: [180, 360, 1.45], pie: 'Y la app le dice si debe parar' },
    ],
  },
  {
    clip: '07-asignar', lado: 'd', titulo: ['El jefe', 'reparte el trabajo'],
    pasos: [
      { e: 0.3, p: 0.4, v: 1.2, pie: 'Lo vencido de toda la flota' },
      { p: 0.05 },
      { p: 0.1, cam: [180, 420, 1.25] },
      { e: 0.45, p: 0.8, cam: [180, 500, 1.25], pie: 'Ve cuánto tiene cada técnico' },
      { e: 0.4, p: 0.9, cam: [180, 420, 1.25], pie: 'Un toque y queda asignada' },
    ],
  },
  {
    clip: '08-repuestos', lado: 'i', titulo: ['¿Qué marca', 'dura más?'],
    pasos: [
      { e: 0.3, p: 0.3, salta: 9, pie: 'Cada repuesto, con su precio' },
      { e: 0.35, p: 0.5, cam: [180, 300, 1.2] },
      { v: 1.3 },
      { v: 1.6, p: 0.05 },
      { e: 0.4, p: 1.9, cam: [180, 330, 1.3], pie: 'Compare kilómetros y costo por marca' },
    ],
  },
  {
    clip: '09-resumen', lado: 'd', titulo: ['El gasto del mes,', 'sin planillas'],
    pasos: [
      { e: 0.3, p: 1.1, salta: 9, cam: [180, 260, 1.2], pie: 'Cuánto se fue y en qué vehículo' },
      { p: 1, cam: [180, 380, 1.1], pie: 'Y todo lo que falta por revisar' },
      {},
    ],
  },
  {
    tipo: 'trio', pulsos: 15, titulo: 'Quien administra tiene el control',
    partes: [
      { clip: '10-papeles', pie: 'SOAT y licencias por vencer' },
      { clip: '11-compras', pie: 'Compras por aprobar' },
      { clip: '12-bitacora', pie: 'Quién cambió qué' },
    ],
  },
  {
    clip: '13-reporte', lado: 'i', titulo: ['¿Auditoría?', 'Aquí está'],
    pasos: [{ p: 0.5, pie: 'Escoja el período' }, { e: 0.45, p: 0.7, pie: 'Cada trabajo, con fecha y responsable' }, { p: 0.6, cam: [180, 380, 1.2], pie: 'También en PDF y en Excel' }],
  },
  {
    tipo: 'vehiculos', pulsos: 9, titulo: 'Cada vehículo con su propio dibujo',
    partes: [
      ['20-diagrama-2', 'Tractocamión'], ['20-diagrama-1', 'Camión'], ['20-diagrama-4', 'Camión liviano'], ['20-diagrama-0', 'Bus'],
    ],
  },
  {
    tipo: 'idiomas', titulo: 'Cinco idiomas y tema oscuro',
    partes: [
      ['01-flota', 'Flota', 'Español'], ['24-idioma-en', 'Fleet', 'English'], ['24-idioma-pt', 'Frota', 'Português'],
      ['24-idioma-de', 'Flotte', 'Deutsch'], ['24-idioma-fr', 'Flotte', 'Français'], ['22-oscuro', 'Flota', 'Tema oscuro'],
    ],
  },
  { tipo: 'cierre', pulsos: 17 },
];

const de = (clip) => LARGO.find((e) => e.clip === clip);

/** Para WhatsApp y redes: lo mismo, solo lo que más sorprende. */
export const CORTO = [
  { tipo: 'gancho', pulsos: 11 },
  { tipo: 'marca', pulsos: 5, frase: 'Cada camión, pieza por pieza' },
  de('02-diagrama'),
  de('03-requinteo'),
  {
    ...de('05-sin-senal'),
    pasos: [
      { cam: [180, 300, 1.1] }, { e: 0.35, p: 0.4, corta: true, pie: 'En el patio o en la carretera' }, { cam: [180, 380, 1] },
      { e: 0.25, v: 1.6 }, { v: 1.6 }, { e: 0.25, p: 0.35, pie: 'Se guarda en el celular' }, { p: 0.3 },
      { e: 0.3, p: 0.7, vuelve: true, pie: 'Vuelve la señal y sale solo' },
    ],
  },
  { tipo: 'cierre', pulsos: 12 },
];
