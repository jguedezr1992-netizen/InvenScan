import 'package:flutter_test/flutter_test.dart';
import 'package:invenscan/models/conteo.dart';

void main() {
  test('Conteo.fromMap lee los campos', () {
    final c = Conteo.fromMap({
      'id': '1',
      'modelo': 'Playera',
      'talla': 'M',
      'cantidad': 3,
      'usuarioId': 'u1',
    });
    expect(c.cantidad, 3);
    expect(c.talla, 'M');
  });
}