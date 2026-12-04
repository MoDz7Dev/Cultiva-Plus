import 'package:cultiva_plus/presentation/screens/home_screen.dart';
import 'package:cultiva_plus/presentation/screens/scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeScreen', () {
    testWidgets('muestra el mensaje y el boton de escaneo', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump();

      expect(find.text('Cuidar ¡Nunca fue tan fácil!'), findsOneWidget);
      expect(find.text('Escanea'), findsOneWidget);
    });

    testWidgets('navega a ScanScreen al pulsar Escanea', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump();

      await tester.tap(find.text('Escanea'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ScanScreen), findsOneWidget);
    });

    testWidgets('no desborda en una pantalla pequena (320x568)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pump();

      // Si el Column desborda, Flutter lanza un RenderFlex overflow.
      expect(tester.takeException(), isNull);
    });
  });
}
