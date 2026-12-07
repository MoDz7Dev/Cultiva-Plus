import 'package:cultiva_plus/data/services/demo_seed.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:flutter_test/flutter_test.dart';

/// El jardín de ejemplo es la red de seguridad de la exposición: si no hay
/// backend ni internet, la demo igual muestra seguimiento y crecimiento.
void main() {
  final hoy = DateTime(2026, 6, 12);

  test('crea 3 cultivos con edades distintas', () {
    final demo = cultivosDeDemostracion(hoy: hoy);

    expect(demo, hasLength(3));
    expect(demo.map((c) => c.nombreComun), ['Maíz', 'Café', 'Mango']);
    expect(demo.map((c) => c.id).toSet().length, 3);
    expect(demo.map((c) => c.diasDesde(hoy)), [12, 45, 150]);
  });

  test('cada cultivo arranca en una etapa distinta', () {
    final etapas = cultivosDeDemostracion(hoy: hoy)
        .map((c) => MotorCrecimiento.calcular(cultivo: c, hoy: hoy).etapa)
        .toSet();

    expect(etapas.length, greaterThan(1));
  });

  test('todos tienen spec 3D válida', () {
    for (final cultivo in cultivosDeDemostracion(hoy: hoy)) {
      expect(cultivo.spec.altura, greaterThan(0));
      expect(cultivo.spec.numeroHojas, greaterThan(0));
      expect(cultivo.fotoPath, isNull);
    }
  });
}
