import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/data/services/simulacion_campo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Parcela de campo: plantas en hileras + rendimiento estimado.
void main() {
  final hoy = DateTime(2026, 6, 12);

  Cultivo maiz({int diasAtras = 40}) => Cultivo.desde(
    mejor: const CandidatoPlanta(
      nombreComun: 'Maíz',
      nombreCientifico: 'Zea mays',
    ),
    fechaSiembra: hoy.subtract(Duration(days: diasAtras)),
    id: 'campo',
  );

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

  test('arma la parcela con la grilla pedida', () {
    final cultivo = maiz();
    final progreso = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );

    final campo = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      filas: 3,
      columnas: 3,
      distanciaM: 0.5,
      surcoM: 1.0,
    );

    expect(campo.totalPlantas, 9);
    expect(campo.etapaPromedio, greaterThan(0));

    // Todas las plantas quedan dentro de la parcela.
    for (final planta in campo.plantas) {
      expect(planta.x, inInclusiveRange(-1.0, 1.0));
      expect(planta.z, inInclusiveRange(-1.0, 1.0));
      expect(planta.salud, inInclusiveRange(0.0, 1.0));
    }
  });

  test('calcula densidad y rendimiento', () {
    final cultivo = maiz();
    final progreso = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );

    final campo = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
      distanciaM: 0.45,
      surcoM: 0.75,
    );

    // 10.000 m² / (0.45 × 0.75) ≈ 29.630 plantas por hectárea.
    expect(campo.plantasPorHectarea, closeTo(29629.6, 1));
    expect(campo.rendimientoKg, greaterThan(0));
    expect(campo.rendimientoTonHa, greaterThan(0));
  });

  test('sin avance del ciclo no hay rendimiento', () {
    final cultivo = maiz(diasAtras: 0);
    final progreso = MotorCrecimiento.calcular(cultivo: cultivo, hoy: hoy);

    final campo = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: progreso,
    );

    expect(campo.rendimientoKg, closeTo(0, 0.001));
  });

  test('la sequía baja el rendimiento', () {
    final cultivo = maiz();

    final conAgua = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: diasBuenos(40),
      hoy: hoy,
    );
    final sinAgua = MotorCrecimiento.calcular(
      cultivo: cultivo,
      dias: [
        for (var i = 1; i <= 40; i++)
          ClimaDiario(
            fecha: hoy.subtract(Duration(days: 40 - i)),
            temperaturaMaxC: 34,
            temperaturaMinC: 22,
            et0Mm: 7,
          ),
      ],
      hoy: hoy,
    );

    final campoConAgua = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: conAgua,
    );
    final campoSeco = SimulacionCampo.calcular(
      cultivo: cultivo,
      progreso: sinAgua,
    );

    expect(sinAgua.estresHidrico, greaterThan(conAgua.estresHidrico));
    expect(campoSeco.rendimientoKg, lessThan(campoConAgua.rendimientoKg));
  });
}
