import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/services/clima_simulado.dart';
import 'package:flutter_test/flutter_test.dart';

/// El clima simulado tiene que ser coherente: el sol seca, la lluvia moja y la
/// **nieve aporta agua y frío** (si no, las alertas mienten).
void main() {
  test('el sol evapora mucho más que la lluvia y no aporta agua', () {
    expect(
      ClimaSimulado.et0De(CondicionClima.despejado, 22),
      greaterThan(ClimaSimulado.et0De(CondicionClima.lluvia, 22)),
    );
    expect(ClimaSimulado.aporteDeAgua(CondicionClima.despejado), 0);
    expect(ClimaSimulado.aporteDeAgua(CondicionClima.lluvia), 20);
    expect(ClimaSimulado.aporteDeAgua(CondicionClima.tormenta), 35);
  });

  test('más calor evapora más', () {
    expect(
      ClimaSimulado.et0De(CondicionClima.despejado, 35),
      greaterThan(ClimaSimulado.et0De(CondicionClima.despejado, 15)),
    );
  });

  test('la nieve aporta agua y fuerza frío (riesgo de helada)', () {
    final nevado = ClimaSimulado.dia(
      fecha: DateTime(2026, 6, 12),
      condicion: CondicionClima.nieve,
      temperaturaC: 15,
    );

    expect(nevado.lluviaMm, greaterThan(0));
    expect(nevado.temperaturaMaxC, lessThanOrEqualTo(1.5));
    expect(nevado.temperaturaMinC, lessThanOrEqualTo(0));
    expect(
      nevado.et0Mm,
      lessThan(ClimaSimulado.et0De(CondicionClima.despejado, 15)),
    );
    expect(ClimaSimulado.fuerzaFrio(CondicionClima.nieve), isTrue);
    expect(ClimaSimulado.fuerzaFrio(CondicionClima.despejado), isFalse);
  });

  test('el escenario reemplaza los últimos días sin duplicar fechas', () {
    final hoy = DateTime(2026, 6, 12);
    final historico = [
      for (var atras = 5; atras >= 0; atras--)
        ClimaDiario(
          fecha: hoy.subtract(Duration(days: atras)),
          temperaturaMaxC: 30,
          temperaturaMinC: 15,
          lluviaMm: 0,
          et0Mm: 4,
        ),
    ];

    final dias = ClimaSimulado.conEscenario(
      historico: historico,
      condicion: CondicionClima.lluvia,
      temperaturaC: 22,
      hoy: hoy,
    );

    // Misma cantidad de días (3 reales reemplazados por 3 simulados)…
    expect(dias.length, historico.length);
    // …sin fechas repetidas…
    expect(dias.map((d) => d.fecha).toSet().length, dias.length);
    // …y los últimos tres son los lluviosos.
    final ultimos = dias.sublist(dias.length - ClimaSimulado.diasDeEscenario);
    expect(ultimos.every((d) => d.lluviaMm == 20), isTrue);
    // Ordenados por fecha, que es lo que espera el balance hídrico.
    for (var i = 1; i < dias.length; i++) {
      expect(dias[i].fecha.isAfter(dias[i - 1].fecha), isTrue);
    }
  });
}
