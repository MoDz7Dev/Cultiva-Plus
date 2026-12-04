import 'package:cultiva_plus/presentation/onboarding/screens/home_screen.dart';
import 'package:cultiva_plus/presentation/scan/screens/scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// El onboarding anima sus ilustraciones en bucle, así que NO se puede usar
/// `pumpAndSettle()`: hay que avanzar el tiempo con `pump(Duration)`.

Future<void> _abrirOnboarding(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
  await tester.pump(const Duration(milliseconds: 900));
}

/// Avanza a la siguiente diapositiva.
///
/// Ojo: el primer `pump()` deja arrancar el "snap" del PageView; el segundo lo
/// termina. Con un solo `pump(Duration)` la página queda a medio camino.
Future<void> _siguienteDiapositiva(WidgetTester tester) async {
  await tester.drag(find.byType(PageView), const Offset(-700, 0));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

/// Desliza hasta la portada final (la que tiene el botón "Escanea").
Future<void> _irAPortada(WidgetTester tester) async {
  await _abrirOnboarding(tester);
  for (var i = 0; i < 2; i++) {
    await _siguienteDiapositiva(tester);
  }
}

void main() {
  testWidgets('arranca en la primera diapositiva del onboarding', (
    tester,
  ) async {
    await _abrirOnboarding(tester);

    expect(find.text('Identifica tu planta'), findsOneWidget);
  });

  testWidgets('el boton Escanea abre el escaner', (tester) async {
    await _irAPortada(tester);
    expect(find.text('Escanea'), findsOneWidget);

    await tester.tap(find.text('Escanea'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ScanScreen), findsOneWidget);
  });

  testWidgets('la portada no desborda en una pantalla pequena (320x568)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _irAPortada(tester);

    expect(find.text('Cuidar ¡Nunca fue tan fácil!'), findsOneWidget);
    // Si algun Column desborda, Flutter lanza un RenderFlex overflow.
    expect(tester.takeException(), isNull);
  });
}

