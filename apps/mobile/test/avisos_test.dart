import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/avisos/avisos.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/features/auth/sesion.dart';

import 'apoyo.dart';

void main() {
  late BaseLocal base;
  setUp(() => base = BaseLocal(NativeDatabase.memory()));
  tearDown(() => base.close());

  Future<void> llega(Map<String, List<Map<String, Object?>>> cambios) => base.aplicarPagina(cambios, 1, ultima: true, dispositivoId: 'd');
  Map<String, Object?> vehiculo(int km) => {'id': 'v1', 'tipo': 'tractocamion', 'placa': 'TTA001', 'km_actual': km, 'activo': true};
  Map<String, Object?> tarea(String id, {String? de, int vence = 1100, String estado = 'asignada'}) => {
    'id': id,
    'vehiculo_id': 'v1',
    'plantilla_id': 'p1',
    'vence_km': vence,
    'estado': estado,
    'asignada_a': de,
  };
  Future<List<String>> revisar([String rol = 'tecnico', String usuario = 'yo']) async => [
    for (final n in await revisarNoticias(base, usuarioId: usuario, rol: rol)) '${n.titulo} | ${n.texto}',
  ];

  setUp(
    () => llega({
      'vehiculos': [vehiculo(1000)],
      'plantillas_tarea': [
        {'id': 'p1', 'codigo': 'R', 'nombre': 'Requinteo', 'sistema': 'ruedas', 'km_tras_disparo': 100, 'aviso_pct': 20, 'activo': true},
      ],
    }),
  );

  test('al técnico: lo que le asignan y cuando se acerca o vence, una sola vez cada cosa', () async {
    await llega({
      'tareas_programadas': [tarea('vieja', de: 'yo')],
    });
    expect(await revisar(), isEmpty, reason: 'la primera revisión no avisa');
    await llega({
      'tareas_programadas': [tarea('t1', de: 'yo'), tarea('t2', de: 'otra')],
    });
    expect(await revisar(), ['Nueva tarea: Requinteo | TTA 001. En 100 km']);
    expect(await revisar(), isEmpty);
    await llega({
      'vehiculos': [vehiculo(1085)],
      'tareas_programadas': [tarea('vieja', de: 'yo', estado: 'cerrada')],
    });
    expect(await revisar(), ['Requinteo | TTA 001. En 15 km']);
    await llega({
      'vehiculos': [vehiculo(1100)],
    });
    expect(await revisar(), ['Requinteo | TTA 001. Vence en este kilometraje']);
    expect(await revisar(), isEmpty);
  });

  test('al jefe: vencimientos de toda la flota y novedades de otros; no lo que está al día', () async {
    expect(await revisar('jefe_taller'), isEmpty);
    await llega({
      'tareas_programadas': [tarea('t1', estado: 'pendiente'), tarea('t2', vence: 900, estado: 'pendiente')],
      'novedades': [
        for (final (id, quien) in [('n1', 'conductor'), ('n2', 'yo')])
          {
            'id': id,
            'vehiculo_id': 'v1',
            'descripcion': 'Luces: $id',
            'reportado_en': '2026-12-20T10:00:00Z',
            'reportado_por': quien,
            'estado': 'abierta',
          },
      ],
    });
    expect(await revisar('jefe_taller'), ['Requinteo | TTA 001. Vencida hace 100 km', 'Novedad en TTA 001 | Luces: n1']);
    expect(await revisar('jefe_taller'), isEmpty);
  });

  test('una carga inicial no repite avisos, y a los demás roles no se les avisa', () async {
    await revisar();
    await llega({
      'tareas_programadas': [tarea('t1', de: 'yo')],
    });
    expect(await revisar(), hasLength(1));
    await base.vaciarDescargado();
    await llega({
      'vehiculos': [vehiculo(1000)],
      'plantillas_tarea': [
        {'id': 'p1', 'codigo': 'R', 'nombre': 'Requinteo', 'sistema': 'ruedas', 'km_tras_disparo': 100, 'aviso_pct': 20, 'activo': true},
      ],
      'tareas_programadas': [tarea('t1', de: 'yo')],
    });
    expect(await revisar(), isEmpty);
    expect(await revisar('conductor'), isEmpty);
    expect(await revisar('administrador'), isEmpty);
  });

  test('más de tres avisos se juntan en uno', () {
    expect(agrupar([for (var i = 0; i < 3; i++) Noticia('t$i', '')]), hasLength(3));
    expect(agrupar([for (var i = 0; i < 6; i++) Noticia('t$i', '')]).single.titulo, '6 avisos del taller');
  });

  test('toma la sesión que renovó el segundo plano en vez de gastar el token viejo', () async {
    const vieja = Sesion(
      usuarioId: 'yo',
      nombre: 'Yo',
      rol: 'tecnico',
      contacto: '1',
      dispositivoId: 'd',
      tokenAcceso: 'a1',
      refreshToken: 'r1',
    );
    final boveda = BovedaEnMemoria();
    final abierta = await AlmacenSesion.abrir(boveda);
    await abierta.guardar(vieja);
    expect(await abierta.recargar(), isFalse);
    final fondo = await AlmacenSesion.abrir(boveda);
    await fondo.guardar(
      const Sesion(usuarioId: 'yo', nombre: 'Yo', rol: 'tecnico', contacto: '1', dispositivoId: 'd', tokenAcceso: 'a2', refreshToken: 'r2'),
    );
    expect(await abierta.recargar(), isTrue);
    expect(abierta.actual!.tokenAcceso, 'a2');
  });
}
