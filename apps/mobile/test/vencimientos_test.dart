import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/features/cuenta/pantalla_perfil.dart';

void main() {
  final hoy = DateTime(2026, 12, 20, 23);

  test('por kilometraje: verde, amarillo en el aviso y rojo al llegar', () {
    const v = Vencimiento(venceKm: 25000, intervaloKm: 25000);
    expect(v.estado(22499, hoy), Estado.verde);
    expect(v.estado(22500, hoy), Estado.amarillo);
    expect(v.estado(25000, hoy), Estado.rojo);
  });

  test('un requinteo avisa según los km tras el cambio', () {
    const v = Vencimiento(venceKm: 1100, kmTrasDisparo: 100, avisoPct: 20);
    expect(v.estado(1079, hoy), Estado.verde);
    expect(v.estado(1080, hoy), Estado.amarillo);
  });

  test('por fecha, y gana lo que ocurra primero', () {
    Vencimiento en(int dia, {int? km}) =>
        Vencimiento(venceKm: km, intervaloKm: 10000, venceFecha: DateTime(2026, 12, dia), intervaloDias: 30);
    expect(en(24).estado(0, hoy), Estado.verde);
    expect(en(23).estado(0, hoy), Estado.amarillo);
    expect(en(20).estado(0, hoy), Estado.rojo);
    expect(en(31, km: 500).estado(500, hoy), Estado.rojo);
  });

  test('por horas de motor, solo si el vehículo tiene lectura', () {
    const v = Vencimiento(venceHoras: 5250, intervaloHoras: 250);
    expect(v.estado(0, hoy, horas: 5224), Estado.verde);
    expect(v.estado(0, hoy, horas: 5225), Estado.amarillo);
    expect(v.estado(0, hoy, horas: 5250), Estado.rojo);
    expect(v.estado(0, hoy), Estado.verde);
    expect(v.descripcion(0, hoy, horas: 5249), 'En 1 hora de motor');
    expect(v.descripcion(0, hoy, horas: 5250), 'Vence con estas horas de motor');
    expect(v.descripcion(0, hoy, horas: 5260), 'Vencida hace 10 horas de motor');
    const mixta = Vencimiento(venceKm: 10000, intervaloKm: 10000, venceHoras: 250, intervaloHoras: 250);
    expect(mixta.descripcion(5000, hoy, horas: 200), 'En 50 horas de motor');
    expect(mixta.descripcion(9000, hoy, horas: 100), 'En 1.000 km');
  });

  test('textos', () {
    expect(const Vencimiento(venceKm: 1000).descripcion(2200, hoy), 'Vencida hace 1.200 km');
    expect(const Vencimiento(venceKm: 1600).descripcion(1000, hoy), 'En 600 km');
    expect(Vencimiento(venceFecha: DateTime(2026, 12, 21)).descripcion(0, hoy), 'En 1 día');
    expect(Vencimiento(venceFecha: DateTime(2026, 12, 20)).descripcion(0, hoy), 'Vence hoy');
    expect(const Vencimiento().descripcion(0, hoy), 'Sin fecha');
    expect(miles(1152140), '1.152.140');
    expect(miles(140), '140');
    expect(placa('TTA001'), 'TTA 001');
  });

  test('la versión que muestra la app es la de pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $versionApp+'));
  });
}
