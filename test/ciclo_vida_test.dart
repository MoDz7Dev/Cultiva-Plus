import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ciclo de vida visible: la etapa (0..1) decide fase, flores, frutos, color de
/// hoja y cuántas hojas quedan. Es lo que hace que la planta cambie de verdad.
void main() {
  final base = Planta3DSpec.desde(
    mejor: const CandidatoPlanta(
      nombreComun: 'Tomate',
      nombreCientifico: 'Solanum lycopersicum',
      esCultivo: true,
    ),
  );

  test('la fase avanza con la etapa', () {
    expect(base.conEtapa(0.20).fase, FaseVisible.brote);
    expect(base.conEtapa(0.40).fase, FaseVisible.vegetativo);
    expect(base.conEtapa(0.60).fase, FaseVisible.floracion);
    expect(base.conEtapa(0.80).fase, FaseVisible.fructificacion);
    expect(base.conEtapa(0.98).fase, FaseVisible.senescencia);
  });

  test('las flores sólo aparecen en floración', () {
    expect(base.conEtapa(0.60).tieneFlores, isTrue);
    expect(base.conEtapa(0.40).tieneFlores, isFalse);
    expect(base.conEtapa(0.80).tieneFlores, isFalse);
  });

  test('los frutos sólo aparecen en fructificación', () {
    expect(base.conEtapa(0.80).tieneFrutos, isTrue);
    expect(base.conEtapa(0.60).tieneFrutos, isFalse);
    expect(base.conEtapa(0.98).tieneFrutos, isFalse);
  });

  test('en senescencia pierde hojas', () {
    final madura = base.conEtapa(0.88);
    final senescente = base.conEtapa(1.0);

    expect(senescente.hojasVisibles, lessThan(madura.hojasVisibles));
    expect(senescente.hojasVisibles, greaterThanOrEqualTo(2));
  });

  test('la hoja se vuelve amarillenta al senescer', () {
    final verde = base.conEtapa(0.5).colorHojaEnFase;
    final amarilla = base.conEtapa(1.0).colorHojaEnFase;

    expect(amarilla, isNot(verde));
    // El amarillo tiene más rojo que el verde.
    expect(amarilla.r, greaterThan(verde.r));
  });

  test('etiqueta de fase lista para la interfaz', () {
    expect(base.conEtapa(0.60).etiquetaFase, 'Floración');
    expect(base.conEtapa(1.0).etiquetaFase, 'Senescencia');
  });
}
