import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/identificacion.dart';

void main() {
  test('NIT: acepta puntos y espacios, y comprueba el dígito de verificación', () {
    // 800197268-4 es el de la DIAN.
    for (final bien in ['800197268-4', '800.197.268-4', ' 900 123 456 - 8 ']) {
      expect(errorDeNit(bien), isNull, reason: bien);
    }
    for (final mal in ['800197268-5', '900123456-7']) {
      expect(errorDeNit(mal), contains('no corresponde'), reason: mal);
    }
    for (final mal in ['', '800197268', '123-1', 'ABC-1', '12345678901-1']) {
      expect(errorDeNit(mal), contains('dígito de verificación, por ejemplo'), reason: mal);
    }
  });

  test('documento: de 4 a 10 cifras, con o sin puntos', () {
    for (final bien in ['1.000.000.001', '52000111', '1234']) {
      expect(errorDeDocumento(bien), isNull, reason: bien);
    }
    for (final mal in ['', '123', '0123456', 'AB12345', '12345678901']) {
      expect(errorDeDocumento(mal), isNotNull, reason: mal);
    }
  });
}
