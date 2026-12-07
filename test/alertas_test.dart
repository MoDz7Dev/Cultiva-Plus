import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';
import 'package:flutter_test/flutter_test.dart';

/// Alertas agronómicas: helada, calor, sequía, lluvia y viento.
void main() {
  final hoy = DateTime(2026, 6, 12);

  ClimaDiario dia({double tMax = 25, double tMin = 15, double lluvia = 0}) =>
      ClimaDiario(
        fecha: hoy,
        temperaturaMaxC: tMax,
        temperaturaMinC: tMin,
        lluviaMm: lluvia,
      );

  EstadoHidrico hidrico(double estres) => EstadoHidrico(
    aguaSuelo: 1 - estres,
    estres: estres,
    milimetros: (1 - estres) * BalanceHidrico.capacidadMm,
  );

  test('sin riesgos no hay alertas', () {
    final alertas = Alertas.evaluar(
      hidrico: hidrico(0),
      clima: const Clima(condicion: CondicionClima.despejado, vientoKmh: 5),
      dias: [dia()],
    );

    expect(alertas, isEmpty);
  });

  test('detecta helada', () {
    final alertas = Alertas.evaluar(dias: [dia(tMin: 1)]);

    expect(alertas.any((a) => a.tipo == TipoAlerta.helada), isTrue);
  });

  test('detecta calor extremo y lo marca crítico', () {
    final alertas = Alertas.evaluar(dias: [dia(tMax: 41)]);
    final calor = alertas.firstWhere((a) => a.tipo == TipoAlerta.calor);

    expect(calor.critica, isTrue);
  });

  test('detecta sequía a partir del balance hídrico', () {
    final alertas = Alertas.evaluar(hidrico: hidrico(0.9));
    final sequia = alertas.firstWhere((a) => a.tipo == TipoAlerta.sequia);

    expect(sequia.critica, isTrue);
    expect(sequia.detalle, contains('%'));
  });

  test('detecta lluvia acumulada en 3 días', () {
    final alertas = Alertas.evaluar(
      dias: [dia(lluvia: 25), dia(lluvia: 25), dia(lluvia: 25)],
    );

    expect(alertas.any((a) => a.tipo == TipoAlerta.lluvia), isTrue);
  });

  test('detecta viento fuerte desde el clima actual', () {
    final alertas = Alertas.evaluar(
      clima: const Clima(condicion: CondicionClima.parcial, vientoKmh: 55),
    );

    expect(alertas.any((a) => a.tipo == TipoAlerta.viento), isTrue);
  });

  test('las críticas van primero', () {
    final alertas = Alertas.evaluar(
      hidrico: hidrico(0.9),
      dias: [dia(tMin: 2, lluvia: 25)],
      clima: const Clima(condicion: CondicionClima.lluvia, vientoKmh: 45),
    );

    expect(alertas.first.critica, isTrue);
    expect(alertas.last.critica, isFalse);
  });
}
