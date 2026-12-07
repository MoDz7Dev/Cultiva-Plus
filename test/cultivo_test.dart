import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:flutter_test/flutter_test.dart';

/// `Cultivo` es el modelo que da sentido al seguimiento: guarda la planta, su
/// fecha de siembra y su spec 3D. Se prueba sin GPU ni almacenamiento.
void main() {
  final ahora = DateTime(2026, 6, 12);

  final detalle = DetallePlanta.fromJson({
    'nombreCientifico': 'Zea mays',
    'nombreComun': 'Maíz',
    'familia': 'Poaceae',
    'luz': 'Pleno sol',
    'humedad': 'Media',
  });

  test('desde() arma el cultivo con la identificación y la spec 3D', () {
    final cultivo = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Maíz',
        nombreCientifico: 'Zea mays',
        esCultivo: true,
      ),
      detalle: detalle,
      fotoPath: 'foto.jpg',
      fechaSiembra: ahora,
      id: 'abc',
    );

    expect(cultivo.id, 'abc');
    expect(cultivo.nombreComun, 'Maíz');
    expect(cultivo.nombreCientifico, 'Zea mays');
    expect(cultivo.familia, 'Poaceae');
    expect(cultivo.fotoPath, 'foto.jpg');
    expect(cultivo.luz, 'Pleno sol');
    expect(cultivo.spec.nombre, 'Maíz');
    expect(cultivo.spec.altura, greaterThan(0));
  });

  test('sobrevive el viaje a JSON (round-trip)', () {
    final original = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Café',
        nombreCientifico: 'Coffea arabica',
      ),
      fechaSiembra: ahora,
      id: 'c1',
    );

    final copia = Cultivo.fromJson(original.toJson());

    expect(copia.id, original.id);
    expect(copia.nombreComun, original.nombreComun);
    expect(copia.nombreCientifico, original.nombreCientifico);
    expect(copia.fechaSiembra, original.fechaSiembra);
    expect(copia.spec.porte, original.spec.porte);
    expect(copia.spec.altura, original.spec.altura);
    expect(copia.spec.numeroHojas, original.spec.numeroHojas);
    expect(copia.spec.colorHoja, original.spec.colorHoja);
  });

  test('fromJson tolera un JSON incompleto', () {
    final cultivo = Cultivo.fromJson(const {});

    expect(cultivo.id, '');
    expect(cultivo.nombreCientifico, '—');
    expect(cultivo.spec.altura, greaterThan(0));
  });

  test('diasDesde cuenta días y nunca es negativo', () {
    final cultivo = Cultivo.desde(
      mejor: const CandidatoPlanta(nombreCientifico: 'Zea mays'),
      fechaSiembra: ahora.subtract(const Duration(days: 7)),
    );

    expect(cultivo.diasDesde(ahora), 7);
    expect(cultivo.diasDesde(ahora.subtract(const Duration(days: 30))), 0);
  });

  test('conRiego sube el contador y guarda la fecha', () {
    final cultivo = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Papa',
        nombreCientifico: 'Solanum tuberosum',
      ),
      fechaSiembra: ahora,
      id: 'r1',
    );

    expect(cultivo.riegos, 0);
    expect(cultivo.diasSinRiego(ahora), isNull);

    final regado = cultivo.conRiego(ahora);

    expect(regado.riegos, 1);
    expect(regado.ultimoRiego, ahora);
    expect(regado.diasSinRiego(ahora), 0);
    expect(regado.diasSinRiego(ahora.add(const Duration(days: 2))), 2);

    // Y sobrevive al JSON.
    final copia = Cultivo.fromJson(regado.toJson());
    expect(copia.riegos, 1);
    expect(copia.ultimoRiego, ahora);
  });
}
