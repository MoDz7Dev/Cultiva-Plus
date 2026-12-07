import 'dart:math' as math;

import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';

/// Etapas fenológicas que muestra el jardín.
///
/// No es botánica fina (BBCH): es una escala simple y defendible para el MVP,
/// que se puede afinar por cultivo cuando haya datos reales.
enum EtapaFenologica {
  siembra,
  emergencia,
  vegetativo,
  floracion,
  fructificacion,
  madurez,
}

/// Resultado del motor para un cultivo.
class ProgresoCultivo {
  const ProgresoCultivo({
    required this.dias,
    required this.gddAcumulados,
    required this.gddCiclo,
    required this.progreso,
    required this.etapa,
    required this.estimado,
    this.aguaSuelo = 1,
    this.estresHidrico = 0,
  });

  /// Días desde la siembra.
  final int dias;

  /// Grados día acumulados (GDD, base 10 °C por defecto).
  final double gddAcumulados;

  /// Grados día que necesita el ciclo completo de esa especie.
  final double gddCiclo;

  /// Avance del ciclo, 0..1.
  final double progreso;

  final EtapaFenologica etapa;

  /// `true` si faltaban días de clima y hubo que estimarlos.
  final bool estimado;

  /// Fracción de agua disponible en el suelo (0..1).
  final double aguaSuelo;

  /// Estrés hídrico (0..1): frena el crecimiento y se nota en las hojas.
  final double estresHidrico;

  int get porcentajeAgua => (aguaSuelo * 100).round();

  /// ¿El cultivo necesita que lo rieguen?
  bool get necesitaRiego => estresHidrico >= 0.35;

  int get porcentaje => (progreso * 100).round();

  /// Etapa para mostrar en la tarjeta.
  String get etiquetaEtapa => switch (etapa) {
    EtapaFenologica.siembra => 'Siembra',
    EtapaFenologica.emergencia => 'Emergencia',
    EtapaFenologica.vegetativo => 'Crecimiento',
    EtapaFenologica.floracion => 'Floración',
    EtapaFenologica.fructificacion => 'Fructificación',
    EtapaFenologica.madurez => 'Madurez',
  };

  /// Escala 0.15..1 que entiende `Planta3DSpec.conEtapa`.
  double get escalaPlanta => 0.15 + 0.85 * progreso;

  /// Días que faltan, estimados con el ritmo actual (null si ya maduró).
  int? get diasRestantes {
    if (progreso >= 1 || dias == 0) return null;
    final ritmo = progreso / dias;
    if (ritmo <= 0) return null;
    return ((1 - progreso) / ritmo).ceil();
  }
}

/// ─── Motor de crecimiento (simulación agronómica mínima) ──────────────
///
/// Calcula **grados día (GDD)**: el método estándar para estimar en qué etapa
/// va un cultivo, mucho más real que contar días de calendario.
///
///     GDD del día = max(0, (Tmax + Tmin) / 2 - Tbase)
///
/// Es Dart puro y determinista: mismos datos -> mismo resultado, así que se
/// testea sin GPU, sin red y sin reloj.
class MotorCrecimiento {
  const MotorCrecimiento._();

  /// Temperatura media que se usa cuando falta el clima de un día.
  static const double _mediaDeRespaldo = 22.0;

  /// Calcula el progreso de un cultivo.
  ///
  /// [dias] puede venir incompleto (sin internet): los días que falten se
  /// estiman con una media de respaldo y el resultado se marca `estimado`.
  static ProgresoCultivo calcular({
    required Cultivo cultivo,
    List<ClimaDiario> dias = const [],
    DateTime? hoy,
    double eficienciaRiego = 1.0,
  }) {
    final ahora = hoy ?? DateTime.now();
    final diaSiembra = DateTime(
      cultivo.fechaSiembra.year,
      cultivo.fechaSiembra.month,
      cultivo.fechaSiembra.day,
    );
    final diaHoy = DateTime(ahora.year, ahora.month, ahora.day);

    final transcurridos = diaHoy.difference(diaSiembra).inDays.clamp(0, 3000);
    final base = _tBase(cultivo);
    final ciclo = _gddCiclo(cultivo);

    final porFecha = {
      for (final d in dias)
        DateTime(d.fecha.year, d.fecha.month, d.fecha.day): d,
    };

    var acumulado = 0.0;
    var faltantes = 0;

    for (var i = 0; i < transcurridos; i++) {
      final fecha = diaSiembra.add(Duration(days: i + 1));
      final clima = porFecha[fecha];
      if (clima == null) {
        faltantes++;
        acumulado += math.max(0, _mediaDeRespaldo - base);
      } else {
        acumulado += math.max(0, clima.mediaC - base);
      }
    }

    final hidrico = BalanceHidrico.calcular(
      cultivo: cultivo,
      dias: dias,
      hoy: ahora,
      eficienciaRiego: eficienciaRiego,
    );

    // El estrés hídrico frena el avance: con sequía total crece hasta 45 % más
    // lento, y por eso el riego cambia el resultado de la simulación.
    final factorHidrico = 1 - 0.45 * hidrico.estres;
    final progreso = ((acumulado / ciclo) * factorHidrico).clamp(0.0, 1.0);

    return ProgresoCultivo(
      dias: transcurridos,
      gddAcumulados: acumulado,
      gddCiclo: ciclo,
      progreso: progreso,
      etapa: _etapaDe(progreso),
      estimado: faltantes > 0,
      aguaSuelo: hidrico.aguaSuelo,
      estresHidrico: hidrico.estres,
    );
  }

  /// Temperatura base (por debajo de ella la planta no crece).
  ///
  /// Valores de referencia de extensión agraria (FAO / manuales de cultivo).
  /// El orden importa: se busca por subcadena, así que las claves más
  /// específicas ('papaya') van antes de las que las contienen ('papa').
  static double _tBase(Cultivo cultivo) {
    final nombre = cultivo.nombreComun.toLowerCase();
    const porCultivo = {
      // Específicas primero (evitan que 'papa' se coma 'papaya').
      'papaya': 15.0,
      'cana de azucar': 18.0,
      'caña de azucar': 18.0,
      'caña': 18.0,
      'platano': 14.0,
      'plátano': 14.0,
      'banano': 14.0,
      'banana': 14.0,
      'coco': 14.0,
      // Cereales y raíces
      'maiz': 10.0,
      'maíz': 10.0,
      'trigo': 4.0,
      'cebada': 5.0,
      'avena': 5.0,
      'sorgo': 10.0,
      'arroz': 12.0,
      'papa': 7.0,
      'yuca': 15.0,
      'lechuga': 4.0,
      // Hortalizas y frutales
      'tomate': 10.0,
      'cafe': 12.0,
      'café': 12.0,
      'cacao': 15.0,
      'uva': 10.0,
      'mango': 15.0,
      'aguacate': 10.0,
      'naranja': 13.0,
      'mandarina': 13.0,
      'pomelo': 13.0,
      'limón': 13.0,
      'limon': 13.0,
      'citrus': 13.0,
    };
    for (final entrada in porCultivo.entries) {
      if (nombre.contains(entrada.key)) return entrada.value;
    }
    return cultivo.spec.porte == PortePlanta.arborea ? 12.0 : 10.0;
  }

  /// Grados día que necesita el ciclo completo (valores de referencia).
  ///
  /// Para perennes (cítricos, café, aguacate) el "ciclo" es **hasta la primera
  /// cosecha**, no la vida de la planta: así el porcentaje sigue siendo útil.
  static double _gddCiclo(Cultivo cultivo) {
    final nombre = cultivo.nombreComun.toLowerCase();
    const porCultivo = {
      // Específicas primero (evitan que 'papa' se coma 'papaya').
      'papaya': 3000.0,
      'cana de azucar': 4800.0,
      'caña de azucar': 4800.0,
      'caña': 4800.0,
      'platano': 2000.0,
      'plátano': 2000.0,
      'banano': 2000.0,
      'banana': 2000.0,
      'coco': 2400.0,
      // Ciclos cortos
      'lechuga': 800.0,
      'papa': 1100.0,
      'tomate': 1300.0,
      'frijol': 1300.0,
      'trigo': 1600.0,
      'cebada': 1500.0,
      'avena': 1600.0,
      'maiz': 1700.0,
      'maíz': 1700.0,
      'sorgo': 1800.0,
      'arroz': 1800.0,
      // Ciclos largos
      'yuca': 2600.0,
      'cafe': 2800.0,
      'café': 2800.0,
      'cacao': 3000.0,
      'mango': 3200.0,
      'aguacate': 3600.0,
      'naranja': 2200.0,
      'mandarina': 2000.0,
      'pomelo': 2300.0,
      'limón': 2200.0,
      'limon': 2200.0,
      'citrus': 2200.0,
    };
    for (final entrada in porCultivo.entries) {
      if (nombre.contains(entrada.key)) return entrada.value;
    }
    // Sin datos: ciclo típico según el porte (más grande = más lento).
    return switch (cultivo.spec.porte) {
      PortePlanta.herbacea => 1400,
      PortePlanta.arbustiva => 2400,
      PortePlanta.arborea => 3200,
    };
  }

  /// Reparto del ciclo en etapas.
  static EtapaFenologica _etapaDe(double progreso) {
    if (progreso < 0.02) return EtapaFenologica.siembra;
    if (progreso < 0.12) return EtapaFenologica.emergencia;
    if (progreso < 0.50) return EtapaFenologica.vegetativo;
    if (progreso < 0.70) return EtapaFenologica.floracion;
    if (progreso < 0.90) return EtapaFenologica.fructificacion;
    return EtapaFenologica.madurez;
  }
}
