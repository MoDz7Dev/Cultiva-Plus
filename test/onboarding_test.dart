import 'package:cultiva_plus/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pruebas del onboarding (pantalla de presentación).
///
/// Ojo: las ilustraciones animadas se repiten en bucle, por lo que NO se
/// puede usar `pumpAndSettle()` (nunca terminaría); se avanza el tiempo con
/// `pump(Duration)`.
void main() {
  testWidgets('el onboarding recorre sus 3 diapositivas y llega a la portada', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 900));

    // Diapositiva 1 · presentación de identificación.
    expect(find.text('Identifica tu planta'), findsOneWidget);

    // Diapositiva 2 · presentación de cuidados.
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Cuídala con datos'), findsOneWidget);

    // Diapositiva 3 · portada de bienvenida con el botón "Escanea".
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Cuidar ¡Nunca fue tan fácil!'), findsOneWidget);
    expect(find.text('Escanea'), findsOneWidget);
  });
}
