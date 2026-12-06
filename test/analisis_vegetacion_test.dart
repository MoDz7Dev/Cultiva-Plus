import 'dart:typed_data';

import 'package:cultiva_plus/data/services/analisis_vegetacion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Visión artificial propia: se prueba con imágenes sintéticas, sin cámara ni
/// GPU. La idea es que las métricas sean **deterministas y explicables**.
Uint8List _imagenCon(img.Color color, {int lado = 40}) {
  final imagen = img.Image(width: lado, height: lado);
  img.fill(imagen, color: color);
  return img.encodePng(imagen);
}

void main() {
  test('una hoja verde da cobertura alta y salud alta', () {
    final resultado = AnalizadorVegetacion.analizarBytes(
      _imagenCon(img.ColorRgb8(40, 150, 45)),
    );

    expect(resultado, isNotNull);
    expect(resultado!.coberturaVerde, greaterThan(0.9));
    expect(resultado.salud, greaterThan(70));
    expect(resultado.diagnostico, 'Saludable');
    expect(resultado.porcentajeCobertura, greaterThan(90));
  });

  test('una hoja amarilla/clorótica NO cuenta como verde', () {
    final resultado = AnalizadorVegetacion.analizarBytes(
      _imagenCon(img.ColorRgb8(210, 200, 60)),
    );

    expect(resultado, isNotNull);
    expect(resultado!.coberturaVerde, lessThan(0.1));
    expect(resultado.salud, lessThan(45));
    expect(resultado.diagnostico, isNot('Saludable'));
  });

  test('un fondo gris no se analiza (sin vegetación)', () {
    final resultado = AnalizadorVegetacion.analizarBytes(
      _imagenCon(img.ColorRgb8(128, 128, 128)),
    );

    // Sin saturación no hay píxeles de planta: el analizador lo reporta nulo.
    expect(resultado, isNull);
  });

  test('bytes inválidos devuelven null en vez de romper', () {
    expect(
      AnalizadorVegetacion.analizarBytes(Uint8List.fromList([1, 2, 3, 4])),
      isNull,
    );
  });

  test('el resultado se serializa (para guardarlo con el cultivo)', () {
    final original = AnalizadorVegetacion.analizarBytes(
      _imagenCon(img.ColorRgb8(40, 150, 45)),
    )!;

    final copia = ResultadoVegetacion.fromJson(original.toJson());

    expect(copia.salud, original.salud);
    expect(copia.coberturaVerde, original.coberturaVerde);
    expect(copia.gli, original.gli);
  });
}
