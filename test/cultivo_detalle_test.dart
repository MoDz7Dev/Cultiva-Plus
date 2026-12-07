import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/presentation/garden/screens/cultivo_detalle_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Detalle del cultivo: clima simulable, parámetros, comparación y sin
/// desbordes en pantallas chicas.
void main() {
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
}
