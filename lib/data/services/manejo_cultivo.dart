import 'dart:math' as math;

/// Método de riego: cambia cuánta agua llega realmente a la planta.
enum MetodoRiego {
  goteo(etiqueta: 'Goteo', eficiencia: 0.90),
  aspersion(etiqueta: 'Aspersión', eficiencia: 0.75),
  gravedad(etiqueta: 'Gravedad', eficiencia: 0.45);

  const MetodoRiego({required this.etiqueta, required this.eficiencia});

  final String etiqueta;

  /// Fracción del agua aplicada que la planta aprovecha.
  final double eficiencia;
}

/// Riesgo de plaga o enfermedad detectado con humedad y temperatura.
class RiesgoPlaga {
  const RiesgoPlaga({
    required this.nombre,
    required this.probabilidad,
    required this.impacto,
  });

  final String nombre;

  /// 0..1: qué tan probable es el brote.
  final double probabilidad;

  /// 0..1: cuánto baja el rendimiento si ocurre.
  final double impacto;

  bool get esRelevante => probabilidad >= 0.30;

  /// Reglas simples y explicables (no sustituyen a un técnico).
  static RiesgoPlaga? evaluar({
    required double humedad,
    required double temperaturaC,
    required double etapa,
  }) {
    // Sin planta en pie no hay riesgo que importe.
    if (etapa <= 0.02 || etapa >= 0.98) return null;

    if (humedad >= 80 && temperaturaC >= 15 && temperaturaC <= 28) {
      return const RiesgoPlaga(
        nombre: 'Hongos (mildiu)',
        probabilidad: 0.55,
        impacto: 0.22,
      );
    }

    if (temperaturaC >= 32 && humedad <= 40) {
      return const RiesgoPlaga(
        nombre: 'Ácaros por calor seco',
        probabilidad: 0.35,
        impacto: 0.15,
      );
    }

    return null;
  }
}

/// ─── Manejo del cultivo (factores de rendimiento) ─────────────────────
///
/// Funciones puras que ajustan el rendimiento a la realidad agronómica:
///   • curva sigmoidea de crecimiento (no lineal),
///   • competencia por densidad (más plantas ≠ proporcionalmente más kg),
///   • eficiencia del método de riego,
///   • nutrientes disponibles,
///   • impacto de plagas.
class ManejoCultivo {
  const ManejoCultivo._();

  /// Densidad de referencia (la siembra por defecto: 45 × 75 cm).
  static const double densidadReferencia = 29629.6;

  /// Curva de crecimiento: al principio rinde poco y luego se acelera.
  ///
  /// `etapa^1.7` hace que al 50 % del ciclo haya ~31 % del rendimiento.
  static double curvaCrecimiento(double etapa) =>
      math.pow(etapa.clamp(0.0, 1.0), 1.7).toDouble();

  /// Competencia: pasar de la densidad de referencia a la mitad sube el
  /// rendimiento por planta, y duplicarla lo baja (ley de rendimientos
  /// decrecientes).
  static double factorDensidad(double plantasPorHectarea) {
    if (plantasPorHectarea <= 0) return 1;
    final relacion = plantasPorHectarea / densidadReferencia;
    final factor = 1 / (1 + 0.35 * (relacion - 1));
    return factor.clamp(0.30, 1.60);
  }

  /// Nutrientes: con la mitad de lo necesario ya se pierde la mitad del
  /// potencial extra.
  static double factorNutrientes(double nutrientes) =>
      0.50 + 0.50 * nutrientes.clamp(0.0, 1.0);

  /// Factor por plaga (1 = sin daño).
  static double factorPlaga(RiesgoPlaga? plaga) =>
      plaga == null ? 1.0 : 1 - plaga.probabilidad * plaga.impacto;
}
