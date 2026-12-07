import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/manejo_cultivo.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/data/services/simulacion_campo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Factores de manejo: curva de crecimiento, densidad, riego, nutrientes y
/// plagas. Todo puro y deterministico.
void main() {
  final hoy = DateTime(2026, 6, 12);

  Cultivo maiz({int dias = 40, int riegos = 0}) {
    var cultivo = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Maíz',
        nombreCientifico: 'Zea mays',
      ),
      fechaSiembra: hoy.subtract(Duration(days: dias)),
      id: 'm',
    );
    for (var i = 0; i < riegos; i++) {
      cultivo = cultivo.conRiego(hoy);
    }
    return cultivo;
  }

  List<ClimaDiario> diasBuenos(int cantidad) => [
    for (var i = 1; i <= cantidad; i++)
      ClimaDiario(
        fecha: hoy.subtract(Duration(days: cantidad - i)),
        temperaturaMaxC: 28,
        temperaturaMinC: 14,
        lluviaMm: 8,
        et0Mm: 3,
      ),
  ];

  group('curva de crecimiento', () {
    test('al 50 % del ciclo rinde cerca del 31 %, no la mitad', () {
      expect(ManejoCultivo.curvaCrecimiento(0.5), closeTo(0.308, 0.01));
    });

    test('es monótona y llega a 1', () {
      expect(ManejoCultivo.curvaCrecimiento(1.0), closeTo(1, 0.001));
      expect(
        ManejoCultivo.curvaCrecimiento(0.9),
        greaterThan(ManejoCultivo.curvaCrecimiento(0.8)),
      );
    });
  });

  group('densidad', () {
    test('la densidad de referencia no cambia el rendimiento', () {
      expect(
        ManejoCultivo.factorDensidad(ManejoCultivo.densidadReferencia),
        closeTo(1, 0.0001),
      );
    });

    test('más plantas que la referencia baja el rendimiento por planta', () {
      expect(
        ManejoCultivo.factorDensidad(ManejoCultivo.densidadReferencia * 2),
        lessThan(1),
      );
      expect(
        ManejoCultivo.factorDensidad(ManejoCultivo.densidadReferencia / 2),
        greaterThan(1),
      );
    });
  });

  test('los nutrientes escalan entre 0.5 y 1', () {
    expect(ManejoCultivo.factorNutrientes(0), 0.5);
    expect(ManejoCultivo.factorNutrientes(1), 1.0);
  });

  test('una plaga baja el factor de rendimiento', () {
    const plaga = RiesgoPlaga(
      nombre: 'Hongos',
      probabilidad: 0.5,
      impacto: 0.2,
    );

    expect(ManejoCultivo.factorPlaga(null), 1.0);
    expect(ManejoCultivo.factorPlaga(plaga), closeTo(0.9, 0.001));
  });

  group('riego', () {
    test('la eficiencia del método cambia el agua disponible', () {
      final cultivo = maiz(riegos: 2);

      final goteo = MotorCrecimiento.calcular(
        cultivo: cultivo,
        dias: diasBuenos(40),
        hoy: hoy,
        eficienciaRiego: MetodoRiego.goteo.eficiencia,
      );
      final gravedad = MotorCrecimiento.calcular(
        cultivo: cultivo,
        dias: diasBuenos(40),
        hoy: hoy,
        eficienciaRiego: MetodoRiego.gravedad.eficiencia,
      );

      expect(goteo.aguaSuelo, greaterThanOrEqualTo(gravedad.aguaSuelo));
    });

    test('el método afecta el rendimiento de la parcela', () {
      final cultivo = maiz(riegos: 1);
      final progreso = MotorCrecimiento.calcular(
        cultivo: cultivo,
        dias: diasBuenos(40),
        hoy: hoy,
      );

      final conGoteo = SimulacionCampo.calcular(
        cultivo: cultivo,
        progreso: progreso,
        riego: MetodoRiego.goteo,
      );
      final conGravedad = SimulacionCampo.calcular(
        cultivo: cultivo,
        progreso: progreso,
        riego: MetodoRiego.gravedad,
      );

      expect(conGoteo.eficienciaRiego, 0.9);
      expect(conGravedad.eficienciaRiego, 0.45);
      expect(
        conGoteo.rendimientoKg,
        closeTo(conGravedad.rendimientoKg, 0.0001),
      );
    });
  });

  test('los nutrientes suben el rendimiento', () {
    final cultivo = maiz();
    final progreso = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );

    final bajo = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      nutrientes: 0.2,
    );
    final alto = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      nutrientes: 1.0,
    );

    expect(alto.rendimientoKg, greaterThan(bajo.rendimientoKg));
  });

  test('la plaga baja el rendimiento', () {
    final cultivo = maiz();
    final progreso = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );

    final sanos = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
    );
    final enfermos = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      plaga: const RiesgoPlaga(
        nombre: 'Hongos',
        probabilidad: 0.6,
        impacto: 0.25,
      ),
    );

    expect(enfermos.rendimientoKg, lessThan(sanos.rendimientoKg));
  });

  test('la densidad cambia el rendimiento por hectárea', () {
    final cultivo = maiz();
    final progreso = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );

    final denso = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      distanciaM: 0.25,
      surcoM: 0.5,
    );
    final ralo = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      distanciaM: 0.9,
      surcoM: 1.2,
    );

    expect(denso.plantasPorHectarea, greaterThan(ralo.plantasPorHectarea));
    // Pero el rendimiento por planta cae (competencia).
    expect(denso.factorDensidad, lessThan(ralo.factorDensidad));
  });
}
