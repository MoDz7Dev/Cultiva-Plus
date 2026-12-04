import 'package:cultiva_plus/presentation/scan/models/analysis_step.dart';
import 'package:cultiva_plus/presentation/scan/widgets/analysis_progress.dart';
import 'package:cultiva_plus/presentation/scan/widgets/scan_capture_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pruebas de los widgets extraídos de `ScanScreen` (Fase 3 del refactor).
///
/// - `AnalysisProgress`: los tres pasos y su estado (check / spinner).
/// - `ScanCaptureBar`: los chips de tipo de planta avisan el índice correcto.
void main() {
  testWidgets('AnalysisProgress marca dos pasos hechos y uno activo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: AnalysisProgress(paso: PasoAnalisis.analizando),
        ),
      ),
    );
    await tester.pump(); // deja correr la animacion del check

    expect(find.text('Analizando Imagen'), findsOneWidget);
    expect(find.text('Identificando Planta'), findsOneWidget);
    expect(find.text('Analizando planta'), findsOneWidget);

    // "Analizando Imagen" e "Identificando Planta" ya estan completos.
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
    // El paso en curso muestra el spinner.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('ScanCaptureBar avisa que chip se toco', (tester) async {
    int? seleccion;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: ScanCaptureBar(
            opcionSeleccionada: 0,
            onOpcionSeleccionada: (i) => seleccion = i,
            onGaleria: () {},
            onTomarFoto: () {},
            onFlash: () {},
            capturando: false,
            abriendoGaleria: false,
            flashEncendido: false,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Encuadra tu planta'), findsOneWidget);
    for (final opcion in ScanCaptureBar.opciones) {
      expect(find.text(opcion), findsOneWidget);
    }
    expect(find.text('Fotos'), findsOneWidget);
    expect(find.text('Flash'), findsOneWidget);

    // El cuarto chip ("Seta") debe reportar el indice 3.
    await tester.ensureVisible(find.text('Seta'));
    await tester.tap(find.text('Seta'));
    await tester.pump();

    expect(seleccion, 3);
  });
}
