import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';

/// Estado del agua en el suelo de un cultivo.
class EstadoHidrico {
  const EstadoHidrico({
    required this.aguaSuelo,
    required this.estres,
    required this.milimetros,
  });

  /// Fracción de agua disponible (0 = seco, 1 = capacidad máxima).
  final double aguaSuelo;

  /// Estrés hídrico (0 = sin estrés, 1 = sequía total).
  final double estres;

  /// Milímetros disponibles en el suelo.
  final double milimetros;

  int get porcentaje => (aguaSuelo * 100).round();

  /// ¿Hay que regar ya?
  bool get necesitaRiego => estres >= 0.35;

  String get etiqueta {
    if (estres >= 0.7) return 'Sequía';
    if (necesitaRiego) return 'Poca agua';
    if (aguaSuelo >= 0.85) return 'Suelo húmedo';
    return 'Agua suficiente';
  }
}

/// ─── Balance hídrico simple (tipo "tanque de suelo") ──────────────────
///
/// Cuenta el agua que entra (lluvia + riegos) y la que sale (ET0 del clima):
///
///     agua = agua inicial + Σ lluvia + riegos × riego − Σ ET0
///
/// Es la pieza que convierte el riego en una **decisión**: si el suelo queda
/// seco, la planta entra en estrés y el motor de crecimiento la frena.
///
/// Dart puro y determinista: mismos datos, mismo resultado.
class BalanceHidrico {
  const BalanceHidrico._();

  /// Agua máxima que retiene el suelo (mm).
  static const double capacidadMm = 60;

  /// Agua con la que arranca (sembrado/regado inicial), 60 %.
  static const double _aguaInicialMm = 36;

  /// Aporte de una regada (≈ 18 mm).
  static const double riegoMm = 18;

  /// ET0 que se usa cuando el clima no trae el dato (mm/día).
  static const double _et0RespaldoMm = 3.5;

  /// Calcula el estado hídrico del cultivo.
  static EstadoHidrico calcular({
    required Cultivo cultivo,
    List<ClimaDiario> dias = const [],
    DateTime? hoy,
    double eficienciaRiego = 1.0,
  }) {
    final ahora = hoy ?? DateTime.now();
    final desde = _soloFecha(cultivo.fechaSiembra);
    final hasta = _soloFecha(ahora);
    final totalDias = hasta.difference(desde).inDays.clamp(0, 3000);

    final porFecha = {for (final d in dias) _soloFecha(d.fecha): d};

    var mm = _aguaInicialMm;

    // Se cuenta desde el día de siembra (i = 0) hasta hoy, ambos incluidos:
    // un cultivo sembrado hoy ya evapora hoy, así el agua responde al clima
    // desde el primer día (antes se quedaba clavada en el 60 % inicial).
    for (var i = 0; i <= totalDias; i++) {
      final fecha = desde.add(Duration(days: i));
      final clima = porFecha[fecha];

      mm += clima?.lluviaMm ?? 0;

      final et0 = (clima?.et0Mm ?? 0) > 0 ? clima!.et0Mm : _et0RespaldoMm;
      mm -= et0;

      if (mm < 0) mm = 0;
    }

    // Los riegos del usuario (se aplican al final como aproximación).
    // La eficiencia del método descuenta lo que se pierde (escurrimiento,
    // evaporación): con gravedad llega menos de la mitad.
    mm = (mm + cultivo.riegos * riegoMm * eficienciaRiego).clamp(
      0,
      capacidadMm,
    );

    final fraccion = mm / capacidadMm;

    // Por debajo del 45 % de capacidad empieza el estrés; al 0 % es sequía.
    final estres = ((0.45 - fraccion) / 0.45).clamp(0.0, 1.0);

    return EstadoHidrico(aguaSuelo: fraccion, estres: estres, milimetros: mm);
  }

  static DateTime _soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);
}
