import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/presentation/plants/models/perfil_cultivo.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// El perfil decide la FORMA del 3D según el tipo de cultivo: un maíz no se
/// dibuja igual que un tomate o un mango.
void main() {
  test('reconoce el perfil por el nombre común', () {
    expect(PerfilCultivo.para('Maíz'), PerfilCultivo.cereal);
    expect(PerfilCultivo.para('Papa'), PerfilCultivo.tuberculo);
    expect(PerfilCultivo.para('Tomate'), PerfilCultivo.solanacea);
    expect(PerfilCultivo.para('Café'), PerfilCultivo.arbusto);
    expect(PerfilCultivo.para('Mango'), PerfilCultivo.arbol);
    expect(PerfilCultivo.para('Lechuga'), PerfilCultivo.hojaVerde);
  });

  test('usa la familia cuando no hay nombre conocido', () {
    expect(
      PerfilCultivo.para('Especie rara', familia: 'Poaceae'),
      PerfilCultivo.cereal,
    );
  });

  test('sin pistas usa el porte', () {
    expect(PerfilCultivo.para('X', porte: 'arborea'), PerfilCultivo.arbol);
    expect(PerfilCultivo.para('X', porte: 'arbustiva'), PerfilCultivo.arbusto);
    expect(PerfilCultivo.para('X'), PerfilCultivo.generico);
  });

  test('la spec guarda el perfil y lo serializa', () {
    final maiz = Planta3DSpec.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Maíz',
        nombreCientifico: 'Zea mays',
      ),
    );
    expect(maiz.perfil, PerfilCultivo.cereal);

    final copia = Planta3DSpec.fromJson(maiz.toJson());
    expect(copia.perfil, PerfilCultivo.cereal);
  });

  test('el cereal es más alto que la hoja verde', () {
    final maiz = Planta3DSpec.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Maíz',
        nombreCientifico: 'Zea mays',
      ),
    );
    final lechuga = Planta3DSpec.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Lechuga',
        nombreCientifico: 'Lactuca sativa',
      ),
    );

    expect(maiz.altura, greaterThan(lechuga.altura));
  });

  test('reconoce caña, palmera, cítricos, cactus y trepadoras', () {
    expect(PerfilCultivo.para('Caña de azúcar'), PerfilCultivo.cana);
    expect(PerfilCultivo.para('Plátano'), PerfilCultivo.palmera);
    expect(PerfilCultivo.para('Banano'), PerfilCultivo.palmera);
    expect(PerfilCultivo.para('Naranja'), PerfilCultivo.citrico);
    expect(PerfilCultivo.para('Limón'), PerfilCultivo.citrico);
    expect(PerfilCultivo.para('Cactus'), PerfilCultivo.cactacea);
    expect(PerfilCultivo.para('Monstera'), PerfilCultivo.trepadora);
    expect(PerfilCultivo.para('Vid'), PerfilCultivo.trepadora);
  });

  test('cada perfil tiene los rasgos que lo hacen distinto', () {
    // La caña no crece en maceta y sale en matas de varios tallos.
    expect(PerfilCultivo.cana.sinMaceta, isTrue);
    expect(PerfilCultivo.cana.tallos, greaterThan(1));
    expect(PerfilCultivo.palmera.sinMaceta, isTrue);

    // Los cultivos de siempre sí van en maceta.
    expect(PerfilCultivo.cereal.sinMaceta, isFalse);
    expect(PerfilCultivo.solanacea.sinMaceta, isFalse);

    // Tubérculos: el fruto está bajo tierra, no colgando.
    expect(PerfilCultivo.tuberculo.frutoSubterraneo, isTrue);
    expect(PerfilCultivo.solanacea.frutoSubterraneo, isFalse);

    // El cactus no tiene hojas y el cítrico abre la copa.
    expect(PerfilCultivo.cactacea.sinHojas, isTrue);
    expect(PerfilCultivo.hojaVerde.sinHojas, isFalse);
    expect(PerfilCultivo.citrico.copa, greaterThan(PerfilCultivo.arbol.copa));
  });

  test('las hojas visibles crecen con la etapa', () {
    final adulta = Planta3DSpec.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Tomate',
        nombreCientifico: 'Solanum lycopersicum',
      ),
    );
    // 0.88 = fructificación (todavía no senesce, ahí pierde hojas).
    final madura = adulta.conEtapa(0.88);
    final brote = adulta.conEtapa(0.2);

    expect(madura.hojasVisibles, lessThanOrEqualTo(madura.numeroHojas));
    expect(brote.hojasVisibles, lessThan(madura.hojasVisibles));
    expect(brote.hojasVisibles, greaterThanOrEqualTo(2));
  });
}
