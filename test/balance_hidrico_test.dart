import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';
import 'package:flutter_test/flutter_test.dart';

/// Balance hídrico: lluvia + riegos − ET0. Es lo que convierte el riego en una
/// decisión agronómica y no en un botón decorativo.
void main() {
  final hoy = DateTime(2026, 6, 12);

  Cultivo maiz({int diasAtras = 20, int riegos = 0}) {
    var cultivo = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Maíz',
        nombreCientifico: 'Zea mays',
      ),
      fechaSiembra: hoy.subtract(Duration(days: diasAtras)),
      id: 'b1',
    );

    // Registrar riegos reales (sube el contador que usa el balance).
    for (var i = 0; i < riegos; i++) {
      cultivo = cultivo.conRiego(hoy);
    }
    return cultivo;
  }

  /// Días secos: sin lluvia y con ET0 alta (calor).
  List<ClimaDiario> secos(int cantidad) => [
    for (var i = 1; i <= cantidad; i++)
      ClimaDiario(
        fecha: hoy.subtract(Duration(days: cantidad - i)),
        temperaturaMaxC: 34,
        temperaturaMinC: 20,
        lluviaMm: 0,
        et0Mm: 7,
      ),
  ];

  /// Días lluviosos: más lluvia que ET0.
  List<ClimaDiario> lluviosos(int cantidad) => [
    for (var i = 1; i <= cantidad; i++)
      ClimaDiario(
        fecha: hoy.subtract(Duration(days: cantidad - i)),
        temperaturaMaxC: 26,
        temperaturaMinC: 18,
        lluviaMm: 12,
        et0Mm: 3,
      ),
  ];

  test('con lluvia el suelo queda cargado y sin estrés', () {
    final estado = BalanceHidrico.calcular(
      cultivo: maiz(),
      dias: lluviosos(20),
      hoy: hoy,
    );

    expect(estado.aguaSuelo, greaterThan(0.8));
    expect(estado.estres, 0);
    expect(estado.necesitaRiego, isFalse);
    expect(estado.etiqueta, 'Suelo húmedo');
  });

  test('sin lluvia ni riegos el cultivo entra en sequía', () {
    final estado = BalanceHidrico.calcular(
      cultivo: maiz(diasAtras: 40),
      dias: secos(40),
      hoy: hoy,
    );

    expect(estado.aguaSuelo, 0);
    expect(estado.estres, 1);
    expect(estado.necesitaRiego, isTrue);
    expect(estado.etiqueta, 'Sequía');
  });

  test('regar recupera agua y baja el estrés', () {
    final seco = BalanceHidrico.calcular(
      cultivo: maiz(diasAtras: 40),
      dias: secos(40),
      hoy: hoy,
    );
    final regado = BalanceHidrico.calcular(
      cultivo: maiz(diasAtras: 40, riegos: 2),
      dias: secos(40),
      hoy: hoy,
    );

    expect(regado.aguaSuelo, greaterThan(seco.aguaSuelo));
    expect(regado.estres, lessThan(seco.estres));
    expect(regado.milimetros, 2 * BalanceHidrico.riegoMm);
  });

  test('no se pasa de la capacidad del suelo', () {
    final estado = BalanceHidrico.calcular(
      cultivo: maiz(riegos: 20),
      dias: lluviosos(20),
      hoy: hoy,
    );

    expect(estado.milimetros, BalanceHidrico.capacidadMm);
    expect(estado.aguaSuelo, 1);
  });

  test('sembrado hoy, el agua ya responde al clima del día', () {
    // Antes el balance no contaba ningún día y el agua se quedaba en el 60 %
    // inicial: el panel de clima parecía no hacer nada.
    final seco = BalanceHidrico.calcular(
      cultivo: maiz(diasAtras: 0),
      dias: [
        ClimaDiario(
          fecha: hoy,
          temperaturaMaxC: 34,
          temperaturaMinC: 20,
          lluviaMm: 0,
          et0Mm: 7,
        ),
      ],
      hoy: hoy,
    );
    final lluvioso = BalanceHidrico.calcular(
      cultivo: maiz(diasAtras: 0),
      dias: [
        ClimaDiario(
          fecha: hoy,
          temperaturaMaxC: 26,
          temperaturaMinC: 18,
          lluviaMm: 20,
          et0Mm: 1,
        ),
      ],
      hoy: hoy,
    );

    // 36 mm iniciales − 7 mm de ET0 de hoy.
    expect(seco.milimetros, 29);
    // 36 + 20 − 1: la lluvia del día carga el suelo.
    expect(lluvioso.milimetros, 55);
    expect(lluvioso.aguaSuelo, greaterThan(seco.aguaSuelo));
  });
}
