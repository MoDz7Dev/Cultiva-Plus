import 'dart:math' as math;

import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';

/// ─── Clima simulado ───────────────────────────────────────────────────
///
/// Traduce el escenario elegido en la ficha (sol, lluvia, nieve...) a días de
/// clima con cifras coherentes, para que la simulación no mienta:
///
///  • **Sol**: ET0 alta (~5,5 mm/día) y 0 mm de aporte → el suelo se seca.
///  • **Lluvia / tormenta**: 20–35 mm y casi nada de ET0 → el suelo se carga.
///  • **Nieve**: derrite y **también aporta agua** (12 mm), fuerza frío (mínima
///    bajo cero) y casi no evapora → dispara el riesgo de helada.
///  • **Niebla**: rocío (2 mm) y ET0 baja.
///
/// Dart puro: se prueba sin GPU, sin red y sin reloj.
class ClimaSimulado {
  const ClimaSimulado._();

  /// Cuántos días del histórico se reemplazan por el escenario.
  ///
  /// Con un solo día el efecto era imperceptible sobre un tanque de 60 mm.
  static const int diasDeEscenario = 3;

  /// Construye el día simulado para [fecha].
  static ClimaDiario dia({
    required DateTime fecha,
    required CondicionClima condicion,
    required double temperaturaC,
  }) {
    final frio = fuerzaFrio(condicion);

    return ClimaDiario(
      fecha: fecha,
      // Con nieve no tiene sentido simular 25 °C: se fuerza el frío real.
      temperaturaMaxC: frio ? math.min(temperaturaC, 1.5) : temperaturaC + 6,
      temperaturaMinC: frio
          ? math.min(temperaturaC - 8, -1.0)
          : temperaturaC - 6,
      lluviaMm: aporteDeAgua(condicion),
      et0Mm: et0De(condicion, temperaturaC),
    );
  }

  /// Milímetros que entran al suelo según la condición.
  ///
  /// La nieve cuenta como agua equivalente cuando derrite; la niebla aporta
  /// algo de rocío. Un día de sol no aporta nada.
  static double aporteDeAgua(CondicionClima condicion) => switch (condicion) {
    CondicionClima.llovizna => 8,
    CondicionClima.lluvia => 20,
    CondicionClima.tormenta => 35,
    CondicionClima.nieve => 12,
    CondicionClima.niebla => 2,
    _ => 0,
  };

  /// Evapotranspiración del día (mm). Más sol y más calor = más se seca.
  static double et0De(CondicionClima condicion, double temperaturaC) {
    final base = switch (condicion) {
      CondicionClima.despejado => 5.5,
      CondicionClima.parcial => 4.0,
      CondicionClima.nublado => 3.0,
      CondicionClima.niebla => 1.2,
      CondicionClima.llovizna => 1.5,
      CondicionClima.lluvia => 0.8,
      CondicionClima.tormenta => 0.6,
      CondicionClima.nieve => 0.3,
    };

    return (base * (1 + (temperaturaC - 22) * 0.04)).clamp(0.2, 9.0);
  }

  /// ¿Este escenario obliga a simular frío (riesgo de helada)?
  static bool fuerzaFrio(CondicionClima condicion) =>
      condicion == CondicionClima.nieve;

  /// Reemplaza los últimos [diasDeEscenario] días del histórico por el
  /// escenario elegido. Devuelve la lista ordenada y sin fechas repetidas.
  static List<ClimaDiario> conEscenario({
    required List<ClimaDiario> historico,
    required CondicionClima condicion,
    required double temperaturaC,
    DateTime? hoy,
  }) {
    final ahora = hoy ?? DateTime.now();

    final fechas = <DateTime>[
      for (var atras = diasDeEscenario - 1; atras >= 0; atras--)
        _soloFecha(ahora.subtract(Duration(days: atras))),
    ];

    final resultado = historico
        .where((dia) => !fechas.contains(_soloFecha(dia.fecha)))
        .toList();

    for (final fecha in fechas) {
      resultado.add(
        dia(fecha: fecha, condicion: condicion, temperaturaC: temperaturaC),
      );
    }

    resultado.sort((a, b) => a.fecha.compareTo(b.fecha));
    return resultado;
  }

  static DateTime _soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);
}
