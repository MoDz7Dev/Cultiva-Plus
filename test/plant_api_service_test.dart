import 'dart:convert';

import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/plant_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object cuerpo, int codigo) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  codigo,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Cliente falso: el backend contesta "listo" en `/health` (el servicio sondea
/// esa ruta antes de cada peticion) y [respuesta] en cualquier otra ruta.
http.Client _clienteFalso(http.Response respuesta) {
  return MockClient((peticion) async {
    if (peticion.url.path == '/health') {
      return _json({
        'estado': 'ok',
        'plantnetConfigurado': true,
        'trefleConfigurado': true,
      }, 200);
    }
    return respuesta;
  });
}

void main() {
  test('detalle() devuelve la ficha cuando el backend responde 200', () async {
    final servicio = PlantApiService(
      cliente: _clienteFalso(
        _json({
          'nombreCientifico': 'Rosa canina',
          'nombreComun': 'Rosa silvestre',
          'luz': 'Pleno sol',
        }, 200),
      ),
    );
    addTearDown(servicio.dispose);

    final detalle = await servicio.detalle('Rosa canina');

    expect(detalle, isA<DetallePlanta>());
    expect(detalle!.nombreComun, 'Rosa silvestre');
    expect(detalle.luz, 'Pleno sol');
  });

  test('detalle() devuelve null cuando Trefle no conoce la especie', () async {
    final servicio = PlantApiService(
      cliente: _clienteFalso(_json({'detail': 'no existe'}, 404)),
    );
    addTearDown(servicio.dispose);

    expect(await servicio.detalle('Especie inventada'), isNull);
  });

  test('propaga el mensaje de error del backend', () async {
    final servicio = PlantApiService(
      cliente: _clienteFalso(
        _json({'detail': 'Se agoto la cuota diaria'}, 429),
      ),
    );
    addTearDown(servicio.dispose);

    await expectLater(
      servicio.detalle('Rosa canina'),
      throwsA(
        isA<PlantApiException>()
            .having((e) => e.mensaje, 'mensaje', 'Se agoto la cuota diaria')
            .having((e) => e.statusCode, 'statusCode', 429),
      ),
    );
  });

  test('un 200 con JSON inesperado se reporta como error de la API', () async {
    final servicio = PlantApiService(cliente: _clienteFalso(_json([1, 2, 3], 200)));
    addTearDown(servicio.dispose);

    await expectLater(
      servicio.detalle('Rosa canina'),
      throwsA(isA<PlantApiException>()),
    );
  });

  test('verificarConexion() avisa cuando el backend no tiene claves', () async {
    final servicio = PlantApiService(
      cliente: MockClient(
        (_) async =>
            _json({'estado': 'ok', 'plantnetConfigurado': false}, 200),
      ),
    );
    addTearDown(servicio.dispose);

    await expectLater(
      servicio.verificarConexion(),
      throwsA(
        isA<PlantApiException>().having(
          (e) => e.mensaje,
          'mensaje',
          contains('PLANTNET_API_KEY'),
        ),
      ),
    );
  });
}
