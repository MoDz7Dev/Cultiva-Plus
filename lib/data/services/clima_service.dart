import 'dart:async';
import 'dart:convert';

import 'package:cultiva_plus/data/models/clima.dart';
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

  static const Duration _timeout = Duration(seconds: 6);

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

  /// Libera el cliente HTTP.
  void dispose() => _cliente.close();
}
