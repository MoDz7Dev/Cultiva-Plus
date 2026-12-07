import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/presentation/garden/screens/cultivo_detalle_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Detalle del cultivo: clima simulable, parámetros, comparación y sin
/// desbordes en pantallas chicas.
void main() {
  setUp(() {
    // El recordatorio de riego guarda preferencias: en tests se simulan.
    SharedPreferences.setMockInitialValues({});
  });

  final cultivo = Cultivo.desde(
    mejor: const CandidatoPlanta(
      nombreComun: 'Papa',
      nombreCientifico: 'Solanum tuberosum',
    ),
    fechaSiembra: DateTime.now().subtract(const Duration(days: 30)),
    id: 'detalle',
  ).conRiego(DateTime.now());

  final progreso = MotorCrecimiento.calcular(cultivo: cultivo);

  Widget app() => MaterialApp(
    home: CultivoDetalleScreen(
      cultivo: cultivo,
      progreso: progreso,
      repositorio: CultivoRepositorioMemoria([cultivo]),
    ),
  );

  testWidgets('muestra clima simulado, parámetros y comparación', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump();

    // Lo primero visible.
    expect(find.text('Clima simulado'), findsOneWidget);

    // El ListView sólo construye lo visible: bajamos hasta cada sección.
    Future<void> bajarHasta(Finder objetivo) => tester.scrollUntilVisible(
      objetivo,
      250,
      scrollable: find.byType(Scrollable).first,
    );

    await bajarHasta(find.text('Parámetros de la parcela'));
    expect(find.text('Parámetros de la parcela'), findsOneWidget);

    await bajarHasta(find.text('Método de riego'));
    expect(find.text('Método de riego'), findsOneWidget);
    expect(find.textContaining('Nutrientes'), findsOneWidget);

    await bajarHasta(find.text('Con riego vs sin riego'));
    expect(find.text('Con riego vs sin riego'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('se puede cambiar el escenario y la temperatura', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();

    await tester.tap(find.text('Lluvia'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    // El agua del suelo se sigue mostrando tras recalcular.
    expect(find.textContaining('Agua'), findsWidgets);
  });

  testWidgets('no desborda en 320x568', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('el panel de tiempo adelanta días y corre el reloj', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump();

    expect(find.text('Tiempo'), findsOneWidget);

    // Salto de +30 días: el día del ciclo sube y no rompe nada.
    String primerDia() =>
        tester.widgetList<Text>(find.textContaining('Día ')).first.data!;

    final antes = primerDia();
    await tester.tap(find.text('+30 d'));
    await tester.pump();
    final despues = primerDia();

    expect(despues, isNot(antes));
    expect(tester.takeException(), isNull);

    // Reloj lento (x1): arranca y sigue corriendo tras un tick.
    await tester.tap(find.text('x1'));
    await tester.pump();
    expect(find.textContaining('Corriendo a x1'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.textContaining('Corriendo a x1'), findsOneWidget);

    // Tocar la misma velocidad lo detiene (pausa).
    await tester.tap(find.text('x1'));
    await tester.pump();
    expect(find.textContaining('Corriendo'), findsNothing);

    // Reloj rápido (x30): llega a la madurez y se apaga solo.
    await tester.tap(find.text('x30'));
    await tester.pump();

    for (var i = 0; i < 8; i++) {
      if (find.textContaining('Corriendo').evaluate().isEmpty) break;
      await tester.pump(const Duration(milliseconds: 1000));
    }

    expect(find.textContaining('Corriendo'), findsNothing);
    expect(find.textContaining('Ciclo completo'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el escenario mueve el agua: el sol seca y la lluvia moja', (
    tester,
  ) async {
    // Sembrado hoy: es el caso donde antes el agua se quedaba clavada.
    final nuevo = Cultivo.desde(
      mejor: const CandidatoPlanta(
        nombreComun: 'Papa',
        nombreCientifico: 'Solanum tuberosum',
      ),
      fechaSiembra: DateTime.now(),
      id: 'recien',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CultivoDetalleScreen(
          cultivo: nuevo,
          progreso: MotorCrecimiento.calcular(cultivo: nuevo),
          repositorio: CultivoRepositorioMemoria([nuevo]),
        ),
      ),
    );
    await tester.pump();

    // Porcentaje de la barra "Agua en el suelo" (ignora "X % del ciclo").
    int agua() {
      final patron = RegExp(r'^(\d+) %( · necesita riego)?$');
      final texto = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .firstWhere(patron.hasMatch);

      return int.parse(patron.firstMatch(texto)!.group(1)!);
    }

    final inicial = agua();

    await tester.tap(find.text('Sol'));
    await tester.pump();
    final conSol = agua();

    await tester.tap(find.text('Lluvia'));
    await tester.pump();
    final conLluvia = agua();

    expect(conSol, lessThan(inicial));
    expect(conLluvia, greaterThan(conSol));
    expect(tester.takeException(), isNull);
  });
}
