import 'package:cultiva_plus/data/models/clima.dart';
import 'package:flutter_test/flutter_test.dart';

/// El clima es Dart puro: se puede probar sin GPU y sin internet.
void main() {
  group('códigos WMO', () {
    test('traduce los grupos que usa Open-Meteo', () {
      expect(Clima.condicionDesdeCodigoWmo(0), CondicionClima.despejado);
      expect(Clima.condicionDesdeCodigoWmo(2), CondicionClima.parcial);
      expect(Clima.condicionDesdeCodigoWmo(3), CondicionClima.nublado);
      expect(Clima.condicionDesdeCodigoWmo(45), CondicionClima.niebla);
      expect(Clima.condicionDesdeCodigoWmo(53), CondicionClima.llovizna);
      expect(Clima.condicionDesdeCodigoWmo(63), CondicionClima.lluvia);
      expect(Clima.condicionDesdeCodigoWmo(75), CondicionClima.nieve);
      expect(Clima.condicionDesdeCodigoWmo(81), CondicionClima.lluvia);
      expect(Clima.condicionDesdeCodigoWmo(86), CondicionClima.nieve);
      expect(Clima.condicionDesdeCodigoWmo(99), CondicionClima.tormenta);
    });

    test('un código desconocido no rompe: cae en nublado', () {
      expect(Clima.condicionDesdeCodigoWmo(4), CondicionClima.nublado);
      expect(Clima.condicionDesdeCodigoWmo(-1), CondicionClima.nublado);
    });
  });

  group('Clima.desdeOpenMeteo', () {
    test('lee el bloque current completo', () {
      final clima = Clima.desdeOpenMeteo({
        'current': {
          'temperature_2m': 18.4,
          'relative_humidity_2m': 82,
          'is_day': 0,
          'weather_code': 61,
          'wind_speed_10m': 24.0,
        },
      }, lugar: 'Bogotá');

      expect(clima.condicion, CondicionClima.lluvia);
      expect(clima.temperaturaC, closeTo(18.4, 0.001));
      expect(clima.humedad, 82);
      expect(clima.esDeNoche, isTrue);
      expect(clima.lugar, 'Bogotá');
      expect(clima.etiqueta, 'Lluvia');
      expect(clima.hayPrecipitacion, isTrue);
      expect(clima.hayViento, isTrue);
    });

    test('sin bloque current usa valores neutros', () {
      final clima = Clima.desdeOpenMeteo(const {});

      expect(clima.condicion, CondicionClima.despejado);
      expect(clima.temperaturaC, 20);
      expect(clima.esDeNoche, isFalse);
      expect(clima.hayPrecipitacion, isFalse);
    });
  });

  test('fuerzaViento se normaliza entre 0 y 1', () {
    expect(const Clima(condicion: CondicionClima.despejado).fuerzaViento, 0);
    expect(
      const Clima(condicion: CondicionClima.lluvia, vientoKmh: 20).fuerzaViento,
      closeTo(0.5, 0.001),
    );
    expect(
      const Clima(
        condicion: CondicionClima.tormenta,
        vientoKmh: 120,
      ).fuerzaViento,
      1,
    );
  });

  test('etiqueta cubre todas las condiciones', () {
    for (final condicion in CondicionClima.values) {
      final texto = Clima(condicion: condicion).etiqueta;
      expect(texto, isNotEmpty);
    }
  });
}
