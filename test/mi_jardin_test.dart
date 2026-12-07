import 'dart:convert';

import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/clima_service.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/presentation/garden/screens/mi_jardin_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object cuerpo) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Clima falso: ubicación por IP + 2 días de histórico. Sin red real.
ClimaService _climaFalso() => ClimaService(
  cliente: MockClient((peticion) async {
    if (peticion.url.host == 'ipapi.co') {
      return _json({'latitude': 4.6, 'longitude': -74.1, 'city': 'Bogotá'});
    }
    return _json({
      'daily': {
        'time': ['2026-06-10', '2026-06-11'],
        'temperature_2m_max': [30.0, 30.0],
        'temperature_2m_min': [10.0, 10.0],
        'precipitation_sum': [0.0, 0.0],
      },
    });
  }),
);

Cultivo _maiz({required DateTime sembrado}) => Cultivo.desde(
  mejor: const CandidatoPlanta(
    nombreComun: 'Maíz',
    nombreCientifico: 'Zea mays',
    esCultivo: true,
  ),
  fechaSiembra: sembrado,
  id: 'maiz-1',
);

void main() {
  setUp(() {
    // El servicio de avisos guarda preferencias: en tests se simulan.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('sin cultivos muestra el estado vacío y el botón', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(
          repositorio: CultivoRepositorioMemoria(),
          climaServicio: _climaFalso(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tu jardín está vacío'), findsOneWidget);
    expect(find.text('Escanear una planta'), findsOneWidget);
  });

  testWidgets('con un cultivo muestra días, etapa y avance', (tester) async {
    final repo = CultivoRepositorioMemoria([
      _maiz(sembrado: DateTime.now().subtract(const Duration(days: 5))),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maíz'), findsOneWidget);
    expect(find.text('Zea mays'), findsOneWidget);
    expect(find.textContaining('Día 5'), findsOneWidget);
    expect(find.textContaining('%'), findsWidgets);
    expect(find.text('Tu jardín está vacío'), findsNothing);
  });

  testWidgets('se puede quitar un cultivo del jardín', (tester) async {
    final repo = CultivoRepositorioMemoria([
      _maiz(sembrado: DateTime.now().subtract(const Duration(days: 2))),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Quitar del jardín'));
    await tester.pumpAndSettle();

    expect(find.text('Tu jardín está vacío'), findsOneWidget);
    expect(await repo.listar(), isEmpty);
  });

  testWidgets('el jardín de ejemplo carga 3 cultivos', (tester) async {
    final repo = CultivoRepositorioMemoria();

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cargar jardín de ejemplo'));
    await tester.pumpAndSettle();

    expect(await repo.listar(), hasLength(3));
    expect(find.text('Maíz'), findsOneWidget);
    expect(find.text('Café'), findsOneWidget);
    expect(find.text('Mango'), findsOneWidget);
  });

  testWidgets('el botón +30 días adelanta el crecimiento', (tester) async {
    final repo = CultivoRepositorioMemoria([
      _maiz(sembrado: DateTime.now().subtract(const Duration(days: 2))),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Día 2'), findsOneWidget);

    await tester.tap(find.text('+30 días'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Día 32'), findsOneWidget);
    final guardado = (await repo.listar()).single;
    expect(guardado.diasDesde(), 32);
  });

  testWidgets('el botón Regar registra el riego', (tester) async {
    final repo = CultivoRepositorioMemoria([
      _maiz(sembrado: DateTime.now().subtract(const Duration(days: 3))),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    // La tarjeta muestra el agua del suelo y el % del ciclo.
    expect(find.textContaining('Agua'), findsOneWidget);

    await tester.tap(find.text('Regar'));
    await tester.pumpAndSettle();

    expect((await repo.listar()).single.riegos, 1);
  });

  testWidgets('la tarjeta no desborda en una pantalla chica (320x568)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = CultivoRepositorioMemoria([
      _maiz(sembrado: DateTime.now().subtract(const Duration(days: 12))),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(repositorio: repo, climaServicio: _climaFalso()),
      ),
    );
    await tester.pumpAndSettle();

    // Si algún Row/Wrap desborda, Flutter lanza un error de layout.
    expect(tester.takeException(), isNull);
  });

  testWidgets('la campana pide permiso y avisa si el sistema lo niega', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MiJardinScreen(
          repositorio: CultivoRepositorioMemoria(),
          climaServicio: _climaFalso(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Activar avisos del sistema'), findsOneWidget);

    await tester.tap(find.byTooltip('Activar avisos del sistema'));
    await tester.pumpAndSettle();

    // En `flutter test` no hay plugin nativo: el servicio responde que no.
    expect(
      find.textContaining('No se pudieron activar los avisos'),
      findsOneWidget,
    );
    expect(find.byTooltip('Activar avisos del sistema'), findsOneWidget);
  });
}
