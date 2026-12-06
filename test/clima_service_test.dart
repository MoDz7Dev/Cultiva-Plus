import 'dart:convert';

import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/services/clima_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object cuerpo) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Cliente falso: contesta la ubicación por IP y el clima de Open-Meteo.
http.Client _clienteFalso({void Function(Uri url)? alPedir}) {
  return MockClient((peticion) async {
    alPedir?.call(peticion.url);

    if (peticion.url.host == 'ipapi.co') {
      return _json({'latitude': 6.25, 'longitude': -75.56, 'city': 'Medellín'});
    }
    if (peticion.url.host == 'api.open-meteo.com') {
      return _json({
        'current': {
          'temperature_2m': 22.3,
          'relative_humidity_2m': 70,
          'is_day': 1,
          'weather_code': 3,
          'wind_speed_10m': 8.0,
        },
      });
    }
    return http.Response('no encontrado', 404);
  });
}

void main() {
  test('climaActual() combina IP + Open-Meteo', () async {
    final servicio = ClimaService(cliente: _clienteFalso());
    addTearDown(servicio.dispose);

    final clima = await servicio.climaActual();

    expect(clima, isNotNull);
    expect(clima!.condicion, CondicionClima.nublado);
    expect(clima.temperaturaC, closeTo(22.3, 0.001));
    expect(clima.lugar, 'Medellín');
  });

  test('usa las coordenadas de respaldo si la IP falla', () async {
    final servicio = ClimaService(
      cliente: MockClient((peticion) async {
        if (peticion.url.host == 'ipapi.co') {
          return http.Response('{"error": true}', 429);
        }
        return _json({
          'current': {'weather_code': 0, 'temperature_2m': 25},
        });
      }),
    );
    addTearDown(servicio.dispose);

    final clima = await servicio.climaActual();

    expect(clima, isNotNull);
    expect(clima!.condicion, CondicionClima.despejado);
    expect(clima.lugar, isNull);
  });

  test('cachea el resultado: una sola consulta por ventana', () async {
    var peticiones = 0;
    final servicio = ClimaService(
      cliente: _clienteFalso(alPedir: (_) => peticiones++),
    );
    addTearDown(servicio.dispose);

    await servicio.climaActual();
    await servicio.climaActual();

    // 1 a ipapi + 1 a open-meteo = 2 (la segunda llamada sale de la caché).
    expect(peticiones, 2);
  });

  test('nunca lanza: si todo falla devuelve null', () async {
    final servicio = ClimaService(
      cliente: MockClient(
        (_) async => throw http.ClientException('sin conexion'),
      ),
    );
    addTearDown(servicio.dispose);

    expect(await servicio.climaActual(), isNull);
  });
}
