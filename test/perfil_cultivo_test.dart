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
