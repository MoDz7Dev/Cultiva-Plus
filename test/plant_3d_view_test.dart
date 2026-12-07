import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_3d_view.dart';
import 'package:cultiva_plus/presentation/plants/widgets/planta_3d_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// En `flutter test` no hay GPU: `kEnable3D` es `false` y el visor cae en el
/// camino 2D. Estas pruebas cubren justamente ese camino (el que corre en CI)
/// y la tarjeta con clima.
void main() {
  final spec = Planta3DSpec.desde(
    mejor: const CandidatoPlanta(
      nombreComun: 'Maíz',
      nombreCientifico: 'Zea mays',
    ),
  );

  Widget app(Widget hijo) => MaterialApp(
    home: Scaffold(body: Center(child: hijo)),
  );

  testWidgets('sin 3D muestra el aviso por defecto', (tester) async {
    await tester.pumpWidget(app(Plant3DView(spec: spec, habilitado: false)));

    expect(find.text('Vista 3D no disponible'), findsOneWidget);
  });

  testWidgets('sin 3D respeta el fallback recibido', (tester) async {
    await tester.pumpWidget(
      app(
        Plant3DView(
          spec: spec,
          habilitado: false,
          fallback: const Text('foto de la planta'),
        ),
      ),
    );

    expect(find.text('foto de la planta'), findsOneWidget);
    expect(find.text('Vista 3D no disponible'), findsNothing);
  });

  testWidgets('la tarjeta resume el clima y explica el efecto', (tester) async {
    await tester.pumpWidget(
      app(
        SingleChildScrollView(
          child: Planta3DCard(
            spec: spec,
            clima: const Clima(
              condicion: CondicionClima.lluvia,
              temperaturaC: 18,
              vientoKmh: 24,
              lugar: 'Bogotá',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cómo se ve hoy'), findsOneWidget);
    expect(find.text('Lluvia · 18 °C · Bogotá'), findsOneWidget);
    expect(find.textContaining('Está lloviendo'), findsOneWidget);
  });

  testWidgets('sin clima la tarjeta no rompe y avisa que es luz neutra', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(SingleChildScrollView(child: Planta3DCard(spec: spec))),
    );
    await tester.pump();

    expect(find.text('Luz neutra (sin datos del clima)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el reloj x30 completa el ciclo hasta senescencia', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(SingleChildScrollView(child: Planta3DCard(spec: spec))),
    );
    await tester.pump();

    // Arranca el reloj acelerado y deja correr la simulación.
    await tester.tap(find.text('x30'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));

    expect(find.text('Fase: Senescencia'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });
}
