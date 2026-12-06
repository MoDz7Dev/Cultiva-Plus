import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// La especificación 3D es Dart puro: se prueba sin GPU.
///
/// Lo importante es que el modelo sea **coherente con la planta detectada**
/// (un maíz no puede salir como árbol) y **determinista** (la misma especie
/// dibuja siempre la misma planta, si no "bailaría" al abrir la ficha).
void main() {
  CandidatoPlanta candidato(String comun, String cientifico) =>
      CandidatoPlanta(nombreComun: comun, nombreCientifico: cientifico);

  group('porte', () {
    test('un cultivo bajo sale herbácea', () {
      final spec = Planta3DSpec.desde(
        mejor: candidato('Maíz', 'Zea mays'),
        detalle: const DetallePlanta(
          nombreCientifico: 'Zea mays',
          familia: 'Poaceae',
        ),
      );

      expect(spec.porte, PortePlanta.herbacea);
      expect(spec.altura, lessThan(1.1));
    });

    test('un cafeto sale arbustivo', () {
      final spec = Planta3DSpec.desde(
        mejor: candidato('Café', 'Coffea arabica'),
      );

      expect(spec.porte, PortePlanta.arbustiva);
    });

    test('un mango sale arbóreo', () {
      final spec = Planta3DSpec.desde(
        mejor: candidato('Mango', 'Mangifera indica'),
      );

      expect(spec.porte, PortePlanta.arborea);
      expect(spec.altura, greaterThan(1.1));
    });

    test('sin nombre común usa la familia botánica', () {
      final spec = Planta3DSpec.desde(
        mejor: candidato('', 'Especie rara'),
        detalle: const DetallePlanta(
          nombreCientifico: 'Especie rara',
          familia: 'Pinaceae',
        ),
      );

      expect(spec.porte, PortePlanta.arborea);
    });

    test('sin ninguna pista igual genera una planta válida', () {
      final spec = Planta3DSpec.desde();

      expect(spec.nombre, 'Planta');
      expect(spec.altura, greaterThan(0));
      expect(spec.numeroHojas, inInclusiveRange(4, 14));
    });
  });

  test('es determinista: la misma especie da el mismo modelo', () {
    final a = Planta3DSpec.desde(
      mejor: candidato('Tomate', 'Solanum lycopersicum'),
    );
    final b = Planta3DSpec.desde(
      mejor: candidato('Tomate', 'Solanum lycopersicum'),
    );

    expect(a.porte, b.porte);
    expect(a.altura, b.altura);
    expect(a.numeroHojas, b.numeroHojas);
    expect(a.numeroFlores, b.numeroFlores);
    expect(a.colorHoja, b.colorHoja);
    expect(a.colorTallo, b.colorTallo);
  });

  test('la luz y la humedad de la ficha cambian el follaje', () {
    final sombra = Planta3DSpec.desde(
      mejor: candidato('Helecho', 'Nephrolepis exaltata'),
      detalle: const DetallePlanta(
        nombreCientifico: 'Nephrolepis exaltata',
        familia: 'Nephrolepidaceae',
        luz: 'Sombra',
        humedad: 'Baja',
      ),
    );
    final sol = Planta3DSpec.desde(
      mejor: candidato('Helecho', 'Nephrolepis exaltata'),
      detalle: const DetallePlanta(
        nombreCientifico: 'Nephrolepis exaltata',
        familia: 'Nephrolepidaceae',
        luz: 'Pleno sol',
        humedad: 'Alta',
      ),
    );

    expect(sombra.numeroHojas, lessThanOrEqualTo(sol.numeroHojas));
  });

  test('conEtapa reescala la altura y respeta los límites', () {
    final adulta = Planta3DSpec.desde(mejor: candidato('Rosa', 'Rosa canina'));
    final brote = adulta.conEtapa(0.5);

    expect(brote.etapaCrecimiento, 0.5);
    expect(
      brote.altura,
      closeTo(adulta.altura * 0.5 / adulta.etapaCrecimiento, 0.0001),
    );

    final fueraDeRango = adulta.conEtapa(3);
    expect(fueraDeRango.etapaCrecimiento, 1.0);
  });
}
