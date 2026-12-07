import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/services/manejo_cultivo.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';

/// Una planta ubicada dentro de la parcela.
class PlantaEnParcela {
  const PlantaEnParcela({
    required this.fila,
    required this.columna,
    required this.x,
    required this.z,
    required this.etapa,
    required this.salud,
  });

  final int fila;
  final int columna;

  /// Posición en metros, centrada en la parcela.
  final double x;
  final double z;

  /// Etapa propia de esta planta (0..1), con variación natural.
  final double etapa;

  /// Salud propia (0..1): afecta el color y el rendimiento.
  final double salud;
}

/// Resultado de la simulación de una parcela.
class ResultadoCampo {
  const ResultadoCampo({
    required this.plantas,
    required this.rendimientoKg,
    required this.plantasPorHectarea,
    required this.rendimientoKgHa,
    required this.potencialKgPlanta,
    this.factorDensidad = 1,
    this.eficienciaRiego = 0.9,
    this.nutrientes = 0.7,
    this.riesgoPlaga,
  });

  final List<PlantaEnParcela> plantas;

  /// Rendimiento estimado de la parcela mostrada (kg).
  final double rendimientoKg;

  /// Densidad de siembra (plantas por hectárea).
  final double plantasPorHectarea;

  /// Rendimiento extrapolado (kg/ha).
  final double rendimientoKgHa;

  /// Potencial de una planta adulta y sana (kg).
  final double potencialKgPlanta;

  /// Factor de competencia por densidad (1 = densidad de referencia).
  final double factorDensidad;

  /// Eficiencia del método de riego elegido.
  final double eficienciaRiego;

  /// Nutrientes disponibles (0..1).
  final double nutrientes;

  /// Riesgo de plaga/enfermedad considerado, si hay.
  final RiesgoPlaga? riesgoPlaga;

  /// Toneladas por hectárea, que es como se habla en el campo.
  double get rendimientoTonHa => rendimientoKgHa / 1000;

  int get totalPlantas => plantas.length;

  /// Etapa promedio de la parcela (0..1).
  double get etapaPromedio => plantas.isEmpty
      ? 0
      : plantas.fold<double>(0, (s, p) => s + p.etapa) / plantas.length;
}

/// ─── Simulación de campo (parcela) ────────────────────────────────────
///
/// Reparte plantas en hileras con una distancia de siembra realista, les da
/// una variación natural y estima el **rendimiento** a partir de la etapa, la
/// salud y el estrés hídrico.
///
///     rendimiento = potencial × etapa × salud × (1 − 0.5 × estrés)
///
/// Dart puro y determinista: la misma parcela da siempre el mismo resultado.
class SimulacionCampo {
  const SimulacionCampo._();

  /// Arma la parcela y estima el rendimiento.
  static ResultadoCampo calcular({
    required Cultivo cultivo,
    required ProgresoCultivo progreso,
    int filas = 3,
    int columnas = 3,
    double distanciaM = 0.45,
    double surcoM = 0.75,
    MetodoRiego riego = MetodoRiego.goteo,
    double nutrientes = 0.7,
    RiesgoPlaga? plaga,
  }) {
    final potencial = _potencialKgPlanta(cultivo);
    final azar = _semilla(cultivo.nombreCientifico);
    final plantasPorHa = 10000 / (distanciaM * surcoM);

    final plantas = <PlantaEnParcela>[];
    final ancho = (columnas - 1) * distanciaM;
    final largo = (filas - 1) * surcoM;

    for (var fila = 0; fila < filas; fila++) {
      for (var columna = 0; columna < columnas; columna++) {
        final i = fila * columnas + columna;

        // Variación determinista: ±12 % de etapa y ±10 % de salud.
        final variacionEtapa = 0.88 + _pseudo(azar + i * 7) * 0.24;
        final variacionSalud = 0.90 + _pseudo(azar + i * 13) * 0.10;

        plantas.add(
          PlantaEnParcela(
            fila: fila,
            columna: columna,
            x: -ancho / 2 + columna * distanciaM,
            z: -largo / 2 + fila * surcoM,
            etapa: (progreso.progreso * variacionEtapa).clamp(0.0, 1.0),
            salud: (variacionSalud * (1 - 0.6 * progreso.estresHidrico)).clamp(
              0.0,
              1.0,
            ),
          ),
        );
      }
    }

    final factorDensidad = ManejoCultivo.factorDensidad(plantasPorHa);
    final factorNutrientes = ManejoCultivo.factorNutrientes(nutrientes);
    final factorPlaga = ManejoCultivo.factorPlaga(plaga);
    final factorAgua = 1 - 0.6 * progreso.estresHidrico;

    // Curva sigmoidea: al 50 % del ciclo rinde ~31 %, no la mitad.
    final kgPlanta =
        potencial *
        ManejoCultivo.curvaCrecimiento(progreso.progreso) *
        factorAgua *
        factorNutrientes *
        factorPlaga *
        factorDensidad;

    final rendimientoKg = plantas.fold<double>(
      0,
      (suma, p) =>
          suma +
          potencial *
              ManejoCultivo.curvaCrecimiento(p.etapa) *
              p.salud *
              factorNutrientes *
              factorPlaga *
              factorDensidad,
    );

    return ResultadoCampo(
      plantas: plantas,
      rendimientoKg: rendimientoKg,
      plantasPorHectarea: plantasPorHa,
      rendimientoKgHa: kgPlanta * plantasPorHa,
      potencialKgPlanta: potencial,
      factorDensidad: factorDensidad,
      eficienciaRiego: riego.eficiencia,
      nutrientes: nutrientes,
      riesgoPlaga: plaga,
    );
  }

  /// Cuánto produce una planta adulta y sana, según la especie.
  static double _potencialKgPlanta(Cultivo cultivo) {
    final nombre = cultivo.nombreComun.toLowerCase();
    const porCultivo = {
      'maiz': 0.18,
      'maíz': 0.18,
      'trigo': 0.05,
      'arroz': 0.05,
      'papa': 0.90,
      'yuca': 1.20,
      'tomate': 2.20,
      'aji': 0.60,
      'ají': 0.60,
      'pimiento': 0.80,
      'lechuga': 0.45,
      'espinaca': 0.30,
      'frijol': 0.15,
      'cafe': 0.60,
      'café': 0.60,
      'cacao': 0.80,
      'mango': 45.0,
      'aguacate': 30.0,
      'naranja': 35.0,
      'limon': 25.0,
      'limón': 25.0,
    };

    for (final entrada in porCultivo.entries) {
      if (nombre.contains(entrada.key)) return entrada.value;
    }

    return switch (cultivo.spec.perfil.name) {
      'cereal' => 0.18,
      'hojaVerde' => 0.40,
      'tuberculo' => 0.90,
      'solanacea' => 1.20,
      'arbusto' => 0.70,
      'arbol' => 30.0,
      _ => 0.50,
    };
  }

  /// Semilla estable por especie.
  static int _semilla(String texto) {
    var valor = 7;
    for (final unidad in texto.toLowerCase().codeUnits) {
      valor = (valor * 31 + unidad) & 0x7fffffff;
    }
    return valor;
  }

  /// Pseudoaleatorio determinista 0..1 a partir de una semilla.
  static double _pseudo(int semilla) {
    final x = (semilla * 1103515245 + 12345) & 0x7fffffff;
    return x / 0x7fffffff;
  }
}
