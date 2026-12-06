import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/presentation/plants/screens/plant_result_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final identificacion = IdentificacionPlanta.fromJson({
    'mejor': {
      'nombreComun': 'Monstera',
      'nombreCientifico': 'Monstera deliciosa',
      'familia': 'Araceae',
      'genero': 'Monstera',
      'score': 0.87,
      'esCultivo': false,
    },
    'candidatos': [
      {'nombreCientifico': 'Monstera deliciosa', 'score': 0.87},
      {'nombreCientifico': 'Monstera adansonii', 'score': 0.31},
    ],
    'fuente': 'Pl@ntNet',
  });

  final detalle = DetallePlanta.fromJson({
    'nombreCientifico': 'Monstera deliciosa',
    'nombreComun': 'Costilla de Adán',
    'familia': 'Araceae',
    'luz': 'Luz media',
    'humedad': 'Humedad alta',
    'resumen': 'Planta trepadora de hojas perforadas.',
  });

  Widget appCon(
    IdentificacionPlanta identificacion,
    DetallePlanta? detalle, {
    CultivoRepositorio? repositorio,
  }) {
    return MaterialApp(
      home: PlantResultScreen(
        // Ruta inexistente a proposito: la pantalla usa su errorBuilder.
        fotoPath: 'carpeta-que-no-existe/foto.jpg',
        identificacion: identificacion,
        detalle: detalle,
        repositorio: repositorio,
      ),
    );
  }

  testWidgets('muestra la identificacion, la coincidencia y el resumen', (
    tester,
  ) async {
    await tester.pumpWidget(appCon(identificacion, detalle));
    await tester.pump();

    // El nombre común de Pl@ntNet (ya en español) manda sobre el de Trefle.
    // Aparece también como "Género", por eso findsWidgets.
    expect(find.text('Monstera'), findsWidgets);
    expect(find.text('Monstera deliciosa'), findsWidgets);
    expect(find.text('87% de coincidencia'), findsOneWidget);
    expect(find.text('Planta trepadora de hojas perforadas.'), findsOneWidget);
    expect(find.text('Luz media'), findsOneWidget);
    expect(find.text('Humedad alta'), findsOneWidget);
    expect(find.text('Monstera adansonii'), findsOneWidget);
  });

  testWidgets('usa el nombre de Trefle si Pl@ntNet no trae nombre comun', (
    tester,
  ) async {
    final sinNombreComun = IdentificacionPlanta.fromJson({
      'mejor': {'nombreCientifico': 'Monstera deliciosa', 'score': 0.8},
      'candidatos': [
        {'nombreCientifico': 'Monstera deliciosa', 'score': 0.8},
      ],
    });

    await tester.pumpWidget(appCon(sinNombreComun, detalle));
    await tester.pump();

    expect(find.text('Costilla de Adán'), findsOneWidget);
  });

  testWidgets('el boton Aceptar da confirmacion y guarda el cultivo', (
    tester,
  ) async {
    final repo = CultivoRepositorioMemoria();
    await tester.pumpWidget(appCon(identificacion, detalle, repositorio: repo));
    await tester.pump();

    // El boton queda debajo del pliegue: hay que desplazar la ficha.
    await tester.ensureVisible(find.text('Aceptar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Aceptar'));
    // El guardado analiza la foto (IO real): hay que dejar correr el tiempo
    // real de los `Future` antes de avanzar el reloj del test.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('guardada'), findsOneWidget);

    // Lo importante: quedó persistido para el seguimiento.
    final guardados = await repo.listar();
    expect(guardados, hasLength(1));
    expect(guardados.single.nombreComun, 'Monstera');
    expect(guardados.single.nombreCientifico, 'Monstera deliciosa');
  });
}
