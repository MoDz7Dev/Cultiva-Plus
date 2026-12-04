import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CandidatoPlanta.fromJson', () {
    test('lee todos los campos y calcula el porcentaje', () {
      final candidato = CandidatoPlanta.fromJson({
        'nombreComun': 'Monstera',
        'nombreCientifico': 'Monstera deliciosa',
        'familia': 'Araceae',
        'genero': 'Monstera',
        'score': 0.876,
        'gbifId': '2869212',
        'imagenes': [
          {
            'organo': 'leaf',
            'url': 'https://ejemplo.com/hoja.jpg',
            'autor': 'Ana',
            'licencia': 'CC-BY',
          },
        ],
      });

      expect(candidato.nombreComun, 'Monstera');
      expect(candidato.nombreCientifico, 'Monstera deliciosa');
      expect(candidato.familia, 'Araceae');
      expect(candidato.genero, 'Monstera');
      expect(candidato.gbifId, '2869212');
      expect(candidato.porcentaje, 88);
      expect(candidato.imagenes, hasLength(1));
      expect(candidato.imagenes.first.url, 'https://ejemplo.com/hoja.jpg');
    });

    test('tolera un JSON incompleto', () {
      final candidato = CandidatoPlanta.fromJson({'score': 1});

      expect(candidato.nombreCientifico, '—');
      expect(candidato.imagenes, isEmpty);
      expect(candidato.porcentaje, 100);
    });
  });

  group('IdentificacionPlanta.fromJson', () {
    test('separa la mejor coincidencia de las alternativas', () {
      final identificacion = IdentificacionPlanta.fromJson({
        'mejor': {'nombreCientifico': 'Monstera deliciosa', 'score': 0.9},
        'candidatos': [
          {'nombreCientifico': 'Monstera deliciosa', 'score': 0.9},
          {'nombreCientifico': 'Monstera adansonii', 'score': 0.4},
        ],
        'restantes': 499,
        'version': '2024-01-01',
        'fuente': 'Pl@ntNet',
      });

      expect(identificacion.mejor?.nombreCientifico, 'Monstera deliciosa');
      expect(identificacion.restantes, 499);
      expect(identificacion.version, '2024-01-01');
      expect(identificacion.fuente, 'Pl@ntNet');
      expect(identificacion.alternativas, hasLength(1));
      expect(
        identificacion.alternativas.first.nombreCientifico,
        'Monstera adansonii',
      );
    });

    test('acepta una respuesta sin resultados', () {
      final identificacion = IdentificacionPlanta.fromJson({});

      expect(identificacion.mejor, isNull);
      expect(identificacion.candidatos, isEmpty);
      expect(identificacion.alternativas, isEmpty);
      expect(identificacion.fuente, 'Pl@ntNet');
    });
  });

  group('DetallePlanta.fromJson', () {
    test('lee la ficha de Trefle', () {
      final detalle = DetallePlanta.fromJson({
        'nombreCientifico': 'Monstera deliciosa',
        'nombreComun': 'Costilla de Adán',
        'familia': 'Araceae',
        'genero': 'Monstera',
        'anio': 1829,
        'imagen': 'https://ejemplo.com/planta.jpg',
        'resumen': 'Planta trepadora.',
        'luz': 'Luz media',
        'humedad': 'Humedad alta',
      });

      expect(detalle.nombreComun, 'Costilla de Adán');
      expect(detalle.anio, 1829);
      expect(detalle.luz, 'Luz media');
      expect(detalle.fuente, 'Trefle (CC-BY-4.0)');
    });
  });
}
