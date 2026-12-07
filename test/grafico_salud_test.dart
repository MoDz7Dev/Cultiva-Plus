import 'package:cultiva_plus/presentation/garden/widgets/grafico_salud.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// El gráfico de salud debe entrar en pantallas chicas sin desbordar
/// (con una sola medición el texto es el que rompía el layout).
void main() {
  testWidgets('con una sola medición no desborda en 320x568', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: GraficoSalud(puntos: [(DateTime(2026, 6, 12), 70)]),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('70/100'), findsOneWidget);
  });

  testWidgets('sin mediciones muestra la ayuda', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GraficoSalud(puntos: [])),
      ),
    );

    expect(find.textContaining('Todavía no hay mediciones'), findsOneWidget);
  });

  testWidgets('con varias mediciones dibuja la línea', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GraficoSalud(
            puntos: [
              (DateTime(2026, 6, 10), 60),
              (DateTime(2026, 6, 11), 72),
              (DateTime(2026, 6, 12), 66),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
