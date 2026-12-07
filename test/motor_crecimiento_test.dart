import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:flutter_test/flutter_test.dart';

/// El motor de crecimiento es la pieza "agronómica": grados día (GDD) para
/// estimar en qué etapa va el cultivo. Puro y determinista.
void main() {
  final hoy = DateTime(2026, 6, 12);

  Cultivo maiz({int diasAtras = 10}) => Cultivo.desde(
    mejor: const CandidatoPlanta(
      nombreComun: 'Maíz',
      nombreCientifico: 'Zea mays',
      esCultivo: true,
    ),
    fechaSiembra: hoy.subtract(Duration(days: diasAtras)),
    id: 'm1',
  );

  /// Días de clima "perfectos": 30 de máxima y 10 de mínima => 20 °C de media.
  ///
  /// Cubre exactamente desde `hoy - cantidad + 1` hasta `hoy`, que es el rango
  /// que recorre el motor (día 1 de siembra .. hoy). Lleva lluvia suficiente
  /// para que el balance hídrico no meta estrés y el GDD quede exacto.
  List<ClimaDiario> diasConMedia(double media, int cantidad) => [
    for (var i = 1; i <= cantidad; i++)
      ClimaDiario(
        fecha: hoy.subtract(Duration(days: cantidad - i)),
        temperaturaMaxC: media + 10,
        temperaturaMinC: media - 10,
        lluviaMm: 8,
        et0Mm: 3,
      ),
  ];

  test('calcula grados día con el clima real', () {
    // Maíz: Tbase 10 °C y ciclo 1700 GDD.
    // Media 20 -> 10 GDD/día -> 10 días = 100 GDD -> 100/1700 = 5.88 %.
    final progreso = MotorCrecimiento.calcular(
      cultivo: maiz(),
      dias: diasConMedia(20, 10),
      hoy: hoy,
    );

    expect(progreso.dias, 10);
    expect(progreso.gddAcumulados, closeTo(100, 0.001));
    expect(progreso.progreso, closeTo(100 / 1700, 0.0001));
    expect(progreso.porcentaje, 6);
    expect(progreso.etapa, EtapaFenologica.emergencia);
    expect(progreso.estimado, isFalse);
  });

  test('sin clima, estima y lo marca como estimado', () {
    final progreso = MotorCrecimiento.calcular(cultivo: maiz(), hoy: hoy);

    // Respaldo: media 22 °C -> 12 GDD/día -> 120 GDD en 10 días.
    expect(progreso.gddAcumulados, closeTo(120, 0.001));
    expect(progreso.estimado, isTrue);
  });

  test('un día frío no resta (GDD nunca baja)', () {
    final frios = diasConMedia(5, 10); // media 5 °C < Tbase 10 °C
    final progreso = MotorCrecimiento.calcular(
      cultivo: maiz(),
      dias: frios,
      hoy: hoy,
    );

    expect(progreso.gddAcumulados, 0);
    expect(progreso.progreso, 0);
    expect(progreso.etapa, EtapaFenologica.siembra);
  });

  test('el progreso se corta en 100 % (madurez)', () {
    final progreso = MotorCrecimiento.calcular(
      cultivo: maiz(diasAtras: 400),
      dias: diasConMedia(35, 400),
      hoy: hoy,
    );

    expect(progreso.progreso, 1.0);
    expect(progreso.porcentaje, 100);
    expect(progreso.etapa, EtapaFenologica.madurez);
    expect(progreso.diasRestantes, isNull);
  });

  test('las etapas avanzan con el progreso', () {
    final etapas = <EtapaFenologica>{};
    for (var dias = 0; dias <= 300; dias += 10) {
      etapas.add(
        MotorCrecimiento.calcular(
          cultivo: maiz(diasAtras: dias),
          dias: diasConMedia(30, dias),
          hoy: hoy,
        ).etapa,
      );
    }

    expect(etapas.length, greaterThan(3));
    expect(etapas, contains(EtapaFenologica.siembra));
    expect(etapas, contains(EtapaFenologica.madurez));
  });

  test('escalaPlanta queda entre 0.15 y 1 para el 3D', () {
    final progreso = MotorCrecimiento.calcular(
      cultivo: maiz(diasAtras: 20),
      dias: diasConMedia(20, 20),
      hoy: hoy,
    );

    expect(progreso.escalaPlanta, inInclusiveRange(0.15, 1.0));
    expect(progreso.etiquetaEtapa, isNotEmpty);
  });

  test('cada especie nueva usa su propia tabla, no el respaldo', () {
    ProgresoCultivo con(String nombre, String cientifico) =>
        MotorCrecimiento.calcular(
          cultivo: Cultivo.desde(
            mejor: CandidatoPlanta(
              nombreComun: nombre,
              nombreCientifico: cientifico,
              esCultivo: true,
            ),
            fechaSiembra: hoy.subtract(const Duration(days: 30)),
            id: nombre,
          ),
          dias: diasConMedia(20, 30),
          hoy: hoy,
        );

    // GDD del ciclo por especie (tabla de referencia agronómica).
    expect(con('Caña de azúcar', 'Saccharum officinarum').gddCiclo, 4800);
    expect(con('Plátano', 'Musa paradisiaca').gddCiclo, 2000);
    expect(con('Naranja', 'Citrus sinensis').gddCiclo, 2200);
    expect(con('Aguacate', 'Persea americana').gddCiclo, 3600);
    expect(con('Arroz', 'Oryza sativa').gddCiclo, 1800);
    expect(con('Cacao', 'Theobroma cacao').gddCiclo, 3000);

    // La caña tiene base 18 °C: con media 20 sólo suma 2 GDD por día.
    final cana = con('Caña de azúcar', 'Saccharum officinarum');
    expect(cana.gddAcumulados, closeTo(30 * 2.0, 0.001));

    // Y por eso avanza mucho más lento que el arroz (base 12, ciclo 1800).
    expect(cana.progreso, lessThan(con('Arroz', 'Oryza sativa').progreso));
  });

  test('la papaya no cae en la tabla de la papa', () {
    // 'papa' es subcadena de 'papaya': el orden de la tabla lo evita.
    final papaya = MotorCrecimiento.calcular(
      cultivo: Cultivo.desde(
        mejor: const CandidatoPlanta(
          nombreComun: 'Papaya',
          nombreCientifico: 'Carica papaya',
          esCultivo: true,
        ),
        fechaSiembra: hoy.subtract(const Duration(days: 10)),
        id: 'papaya-1',
      ),
      dias: diasConMedia(20, 10),
      hoy: hoy,
    );

    expect(papaya.gddCiclo, 3000);
  });
}
