import 'dart:math' as math;

import 'package:cultiva_plus/data/services/lector_archivo.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// ─── Visión artificial de Cultiva+ (sin modelos externos) ─────────────
///
/// Analiza la foto del cultivo y devuelve métricas reales de la imagen:
///
///   • **Cobertura verde**: qué porcentaje de la planta/hoja es verde.
///   • **GLI / VARI**: índices de vegetación visibles (equivalentes RGB del
///     NDVI, que necesitaría infrarrojo). Sirven para estimar vigor.
///   • **Salud 0-100**: combinación de las dos, para mostrar y guardar.
///
/// Es determinista y corre en Dart puro (`package:image`), así que se prueba
/// sin GPU y sin dispositivo.
class ResultadoVegetacion {
  const ResultadoVegetacion({
    required this.salud,
    required this.coberturaVerde,
    required this.gli,
    required this.vari,
    required this.pixelesVerdes,
    required this.pixelesAnalizados,
  });

  /// Índice de salud 0-100.
  final int salud;

  /// Fracción de píxeles verdes sobre el total analizado (0-1).
  final double coberturaVerde;

  /// Green Leaf Index medio de los píxeles verdes.
  final double gli;

  /// Visible Atmospherically Resistant Index medio de los píxeles verdes.
  final double vari;

  final int pixelesVerdes;
  final int pixelesAnalizados;

  int get porcentajeCobertura => (coberturaVerde * 100).round();

  /// Etiqueta corta para la UI.
  String get diagnostico {
    if (salud >= 70) return 'Saludable';
    if (salud >= 45) return 'Estrés moderado';
    if (salud >= 20) return 'Clorosis probable';
    return 'Sin vegetación detectada';
  }

  Map<String, dynamic> toJson() => {
    'salud': salud,
    'coberturaVerde': coberturaVerde,
    'gli': gli,
    'vari': vari,
    'pixelesVerdes': pixelesVerdes,
    'pixelesAnalizados': pixelesAnalizados,
  };

  factory ResultadoVegetacion.fromJson(Map<String, dynamic> json) {
    return ResultadoVegetacion(
      salud: (json['salud'] as num?)?.toInt() ?? 0,
      coberturaVerde: (json['coberturaVerde'] as num?)?.toDouble() ?? 0,
      gli: (json['gli'] as num?)?.toDouble() ?? 0,
      vari: (json['vari'] as num?)?.toDouble() ?? 0,
      pixelesVerdes: (json['pixelesVerdes'] as num?)?.toInt() ?? 0,
      pixelesAnalizados: (json['pixelesAnalizados'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Analizador de vegetación sobre una foto.
class AnalizadorVegetacion {
  const AnalizadorVegetacion._();

  /// Ancho al que se reduce la foto antes de recorrer píxeles (rendimiento).
  static const int _anchoMuestra = 128;

  /// Cache por ruta: la ficha analiza la foto y al guardar se reutiliza.
  static final Map<String, ResultadoVegetacion?> _cache = {};

  /// Analiza un archivo de imagen (Android/iOS/desktop).
  ///
  /// En web devuelve `null`: no hay sistema de archivos y la ficha usa
  /// `Image.file`, que tampoco aplica ahí.
  static Future<ResultadoVegetacion?> analizarArchivo(String ruta) async {
    if (kIsWeb) return null;
    if (_cache.containsKey(ruta)) return _cache[ruta];

    try {
      final bytes = await leerBytesDeArchivo(ruta);
      if (bytes == null) return null;

      final resultado = analizarBytes(bytes);
      _cache[ruta] = resultado;
      return resultado;
    } catch (_) {
      return null;
    }
  }

  /// Analiza bytes ya cargados (también es lo que usan los tests).
  static ResultadoVegetacion? analizarBytes(Uint8List bytes) {
    final original = img.decodeImage(bytes);
    if (original == null) return null;

    final muestra = original.width > _anchoMuestra
        ? img.copyResize(original, width: _anchoMuestra)
        : original;

    var verdes = 0;
    var analizados = 0;
    var sumaGli = 0.0;
    var sumaVari = 0.0;

    for (final pixel in muestra) {
      final r = pixel.r / 255.0;
      final g = pixel.g / 255.0;
      final b = pixel.b / 255.0;

      final maximo = math.max(r, math.max(g, b));
      final minimo = math.min(r, math.min(g, b));

      // Fondo: muy oscuro, quemado (blanco) o gris (sin color).
      if (maximo < 0.12 || minimo > 0.90) continue;
      final saturacion = maximo == 0 ? 0.0 : (maximo - minimo) / maximo;
      if (saturacion < 0.12) continue;

      analizados++;
      final gli = (2 * g - r - b) / (2 * g + r + b + 1e-6);
      final vari = (g - r) / (g + r - b + 1e-6);

      // Verde de verdad: el canal G domina sobre R y B.
      if (g > r * 1.02 && g > b * 1.05) {
        verdes++;
        sumaGli += gli;
        sumaVari += vari;
      }
    }

    if (analizados == 0) return null;

    final cobertura = verdes / analizados;
    final gliMedio = verdes == 0 ? 0.0 : sumaGli / verdes;
    final variMedio = verdes == 0 ? 0.0 : sumaVari / verdes;

    // Salud: la cobertura pesa 55 % y el vigor del verde (GLI) 45 %.
    final vigor = ((gliMedio + 0.20) / 0.60).clamp(0.0, 1.0);
    final salud = (cobertura * 55 + vigor * 45).round().clamp(0, 100);

    return ResultadoVegetacion(
      salud: salud,
      coberturaVerde: cobertura,
      gli: gliMedio,
      vari: variMedio,
      pixelesVerdes: verdes,
      pixelesAnalizados: analizados,
    );
  }
}
