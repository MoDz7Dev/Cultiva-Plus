import 'dart:async';
import 'dart:convert';

import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:http/http.dart' as http;

/// Clima actual para la escena 3D de una planta.
///
/// Usa dos servicios públicos y **sin claves**, así que no hay que tocar
/// `backend/.env` ni exponer secretos en la app:
///
///   • `https://ipapi.co/json/` ................. ubica al usuario por IP
///   • `https://api.open-meteo.com/v1/forecast` . clima de esas coordenadas
///
/// Contrato importante: **nunca lanza**. Si algo falla (sin internet, servicio
/// caído, JSON raro) devuelve `null` y la ficha sigue funcionando con un clima
/// neutro. El clima es un adorno, no puede tumbar la pantalla.
class ClimaService {
  ClimaService({
    http.Client? cliente,
    this.duracionCache = const Duration(minutes: 15),
  }) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  /// Cuánto vale un clima ya consultado. Evita pedirlo en cada planta.
  final Duration duracionCache;

  static const Duration _timeout = Duration(seconds: 4);

  /// Coordenadas de respaldo: si la geolocalización por IP falla igual
  /// mostramos un clima coherente (Bogotá) en vez de una escena sin datos.
  static const double _latPorDefecto = 4.7110;
  static const double _lonPorDefecto = -74.0721;

  Clima? _cache;
  DateTime? _cacheEl;

  /// Último clima consultado, o `null` si todavía no hay.
  Clima? get ultimoClima => _cache;

  /// Devuelve el clima actual (con caché de [duracionCache]) o `null`.
  Future<Clima?> climaActual() async {
    final enCache = _cache;
    final cacheEl = _cacheEl;
    if (enCache != null &&
        cacheEl != null &&
        DateTime.now().difference(cacheEl) < duracionCache) {
      return enCache;
    }

    try {
      final (lat, lon, lugar) = await _ubicacion();
      final clima = await _climaDe(lat, lon, lugar);
      if (clima != null) {
        _cache = clima;
        _cacheEl = DateTime.now();
      }
      return clima;
    } catch (_) {
      // Timeout, SocketException, FormatException, ClientException...
      // Cualquier fallo del clima es no crítico.
      return null;
    }
  }

  /// Ubica al usuario por IP (sin permisos ni plugins de geolocalización).
  ///
  /// Devuelve `(latitud, longitud, ciudad)`. Si falla, usa las coordenadas de
  /// respaldo con ciudad `null`.
  Future<(double, double, String?)> _ubicacion() async {
    try {
      final respuesta = await _cliente
          .get(Uri.parse('https://ipapi.co/json/'))
          .timeout(_timeout);

      if (respuesta.statusCode == 200) {
        final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
        if (json is Map) {
          final lat = (json['latitude'] as num?)?.toDouble();
          final lon = (json['longitude'] as num?)?.toDouble();
          if (lat != null && lon != null) {
            final ciudad = json['city'];
            return (
              lat,
              lon,
              ciudad is String && ciudad.isNotEmpty ? ciudad : null,
            );
          }
        }
      }
    } catch (_) {
      // Seguimos con las coordenadas de respaldo.
    }
    return (_latPorDefecto, _lonPorDefecto, null);
  }

  /// Pide el clima actual a Open-Meteo para unas coordenadas.
  Future<Clima?> _climaDe(double lat, double lon, String? lugar) async {
    final url = Uri.parse('https://api.open-meteo.com/v1/forecast').replace(
      queryParameters: <String, String>{
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,is_day,weather_code,'
            'wind_speed_10m',
        'timezone': 'auto',
      },
    );

    final respuesta = await _cliente.get(url).timeout(_timeout);
    if (respuesta.statusCode != 200) return null;

    final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
    if (json is! Map) return null;

    return Clima.desdeOpenMeteo(json.cast<String, dynamic>(), lugar: lugar);
  }

  /// Últimos [dias] días de clima diario (para el motor de crecimiento).
  ///
  /// Pide a Open-Meteo los máximos/mínimos y la lluvia de cada día, incluidos
  /// los días pasados (`past_days`). Si algo falla devuelve una lista vacía:
  /// el motor sabe estimar con la media de respaldo.
  Future<List<ClimaDiario>> diasRecientes({int dias = 31}) async {
    try {
      final (lat, lon, _) = await _ubicacion();

      final url = Uri.parse('https://api.open-meteo.com/v1/forecast').replace(
        queryParameters: <String, String>{
          'latitude': lat.toStringAsFixed(4),
          'longitude': lon.toStringAsFixed(4),
          'daily':
              'temperature_2m_max,temperature_2m_min,precipitation_sum,'
              'et0_fao_evapotranspiration',
          'past_days': dias.clamp(1, 92).toString(),
          'forecast_days': '1',
          'timezone': 'auto',
        },
      );

      final respuesta = await _cliente.get(url).timeout(_timeout);
      if (respuesta.statusCode != 200) return const [];

      final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (json is! Map) return const [];

      final diario = (json['daily'] as Map?)?.cast<String, dynamic>();
      if (diario == null) return const [];

      final fechas = (diario['time'] as List?) ?? const [];
      final maximas = (diario['temperature_2m_max'] as List?) ?? const [];
      final minimas = (diario['temperature_2m_min'] as List?) ?? const [];
      final lluvias = (diario['precipitation_sum'] as List?) ?? const [];
      final et0s = (diario['et0_fao_evapotranspiration'] as List?) ?? const [];

      num? valor(List lista, int i) =>
          i < lista.length ? (lista[i] as num?) : null;

      final resultado = <ClimaDiario>[];
      for (var i = 0; i < fechas.length; i++) {
        final fecha = DateTime.tryParse('${fechas[i]}');
        final tMax = valor(maximas, i)?.toDouble();
        final tMin = valor(minimas, i)?.toDouble();
        if (fecha == null || tMax == null || tMin == null) continue;

        resultado.add(
          ClimaDiario(
            fecha: fecha,
            temperaturaMaxC: tMax,
            temperaturaMinC: tMin,
            lluviaMm: valor(lluvias, i)?.toDouble() ?? 0,
            et0Mm: valor(et0s, i)?.toDouble() ?? 0,
          ),
        );
      }
      return resultado;
    } catch (_) {
      return const [];
    }
  }

  /// Libera el cliente HTTP.
  void dispose() => _cliente.close();
}
