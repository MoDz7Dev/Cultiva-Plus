import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// El repositorio es lo que convierte "identificar" en "seguir".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Cultivo cultivo(String nombre, {DateTime? fecha}) => Cultivo.desde(
    mejor: CandidatoPlanta(
      nombreComun: nombre,
      nombreCientifico: '$nombre sp.',
    ),
    fechaSiembra: fecha,
    id: nombre,
  );

  group('en memoria', () {
    test('guarda, lista y elimina', () async {
      final repo = CultivoRepositorioMemoria();
      expect(await repo.listar(), isEmpty);

      expect(await repo.guardar(cultivo('Maíz')), isTrue);
      expect((await repo.listar()).single.nombreComun, 'Maíz');

      expect(await repo.eliminar('Maíz'), isTrue);
      expect(await repo.listar(), isEmpty);
    });

    test('lista del más nuevo al más viejo', () async {
      final repo = CultivoRepositorioMemoria([
        cultivo('Viejo', fecha: DateTime(2026, 1, 1)),
        cultivo('Nuevo', fecha: DateTime(2026, 6, 1)),
      ]);

      final lista = await repo.listar();

      expect(lista.first.nombreComun, 'Nuevo');
      expect(lista.last.nombreComun, 'Viejo');
    });
  });

  group('en shared_preferences', () {
    test('persiste entre instancias distintas', () async {
      SharedPreferences.setMockInitialValues({});

      final primero = CultivoRepositorioPrefs();
      expect(await primero.guardar(cultivo('Café')), isTrue);

      // Otra instancia (como si se reabriera la app) debe verlo.
      final segundo = CultivoRepositorioPrefs();
      final lista = await segundo.listar();

      expect(lista.length, 1);
      expect(lista.single.nombreComun, 'Café');
      expect(lista.single.spec.altura, greaterThan(0));
    });

    test('guardar el mismo id no duplica', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = CultivoRepositorioPrefs();

      await repo.guardar(cultivo('Rosa'));
      await repo.guardar(cultivo('Rosa'));

      expect((await repo.listar()).length, 1);
    });

    test('datos corruptos -> jardín vacío, sin romper', () async {
      SharedPreferences.setMockInitialValues({
        'cultiva.cultivos.v1': 'esto no es json',
      });

      expect(await CultivoRepositorioPrefs().listar(), isEmpty);
    });
  });
}
