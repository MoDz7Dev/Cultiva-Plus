import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cultiva_plus/config/api_config.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

/// Error de negocio del backend, con un mensaje ya listo para el usuario.
class PlantApiException implements Exception {
  final String mensaje;
  final int? statusCode;

  const PlantApiException(this.mensaje, {this.statusCode});

  @override
  String toString() => mensaje;
}

/// Resultado de sondear una URL candidata al backend.
enum _Sondeo {
  /// El backend contestó y está listo.
  ok,

  /// Nadie contestó (servidor apagado, IP muerta, firewall...).
  sinConexion,

  /// El backend contestó pero le faltan claves en `.env`.
  sinClaves,
}

/// Cliente HTTP del backend Cultiva+ (Pl@ntNet + Trefle).
class PlantApiService {
  PlantApiService({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  /// Última URL que respondió. Se reutiliza para no sondear en cada análisis.
  String? _baseUrlActiva;

  /// Comprueba que el backend está encendido y accesible.
  ///
  /// Prueba TODAS las URLs candidatas ([ApiConfig.baseUrlsCandidatas]) y se
  /// queda con la primera que conteste. Así funciona igual por USB
  /// (`adb reverse` -> `localhost`) que por Wi-Fi, y no hay que tocar código
  /// cada vez que el router cambia la IP de la PC.
  ///
  /// Lanza [PlantApiException] con instrucciones concretas si no se llega a
  /// ninguna (así no hay que esperar 90 s para saber que el server está apagado).
  Future<void> verificarConexion() async {
    // 1) Lo rápido: si ya sabíamos cuál funcionaba, la probamos primero.
    final activa = _baseUrlActiva;
    if (activa != null) {
      final (estado, motivo) = await _sondear(activa);

      if (estado == _Sondeo.ok) return;
      if (estado == _Sondeo.sinClaves) throw PlantApiException(motivo!);

      _baseUrlActiva = null;   // dejó de servir: volvemos a sondear todas
    }

    // 2) Sondeamos las candidatas en orden de prioridad.
    for (final candidata in ApiConfig.baseUrlsCandidatas) {
      final (estado, motivo) = await _sondear(candidata);

      if (estado == _Sondeo.ok) {
        _baseUrlActiva = candidata;   // ¡encontrada!
        return;
      }

      // Si el backend CONTESTÓ pero le faltan claves, el problema no es la
      // red: no tiene sentido seguir probando otras direcciones.
      if (estado == _Sondeo.sinClaves) throw PlantApiException(motivo!);
    }

    throw PlantApiException(_mensajeSinConexion());
  }

  /// Sondea UNA dirección contra `/health`.
  ///
  /// Devuelve `ok` si el backend responde y está listo, `sinClaves` si
  /// responde pero le falta la API key, o `sinConexion` si nadie contesta.
  Future<(_Sondeo, String?)> _sondear(String base) async {
    try {
      final respuesta = await _cliente
          .get(Uri.parse('$base/health'))
          .timeout(ApiConfig.timeoutSondeo);

      if (respuesta.statusCode != 200) {
        return (_Sondeo.sinConexion, null);
      }

      // Si está encendido pero sin claves, avisamos antes de gastar una foto.
      try {
        final json = jsonDecode(utf8.decode(respuesta.bodyBytes));
        if (json is Map && json['plantnetConfigurado'] == false) {
          return (
            _Sondeo.sinClaves,
            'El backend está encendido, pero le falta la clave de Pl@ntNet.\n\n'
                'Edita backend/.env y coloca PLANTNET_API_KEY '
                '(y TREFLE_TOKEN para la ficha).',
          );
        }
      } on FormatException {
        // Respuesta no JSON: no es crítico, continuamos.
      }

      return (_Sondeo.ok, null);
    } catch (_) {
      // TimeoutException, SocketException, ClientException, DNS...
      // Sea lo que sea, esta dirección no nos sirve: probamos la siguiente.
      return (_Sondeo.sinConexion, null);
    }
  }

  /// Mensaje de ayuda cuando NINGUNA dirección candidata responde.
  String _mensajeSinConexion() {
    final direcciones = ApiConfig.baseUrlsCandidatas
        .map((url) => '  • $url')
        .join('\n');

    return 'No se pudo conectar con el backend.\n\n'
        'Probé estas direcciones:\n$direcciones\n\n'
        'Revisa que:\n'
        '• El servidor esté encendido:  .\\run.ps1   (en la carpeta backend/)\n'
        '• Por USB, ejecuta:  .\\usb.ps1   (hace adb reverse y no toca el firewall)\n'
        '• Por Wi-Fi, el firewall debe permitir el puerto 8000:  '
        '.\\abrir-firewall.ps1  (como administrador)';
  }

  /// URL base para una petición. Si aún no hay ninguna resuelta, la busca
  /// (y lanza [PlantApiException] si no encuentra ninguna que responda).
  Future<String> _baseUrlParaPeticion() async {
    final activa = _baseUrlActiva;
    if (activa != null) return activa;

    await verificarConexion();
    return _baseUrlActiva!;
  }

  /// Envía la foto a `POST /identify` y devuelve las especies probables.
  Future<IdentificacionPlanta> identificar(
    File foto, {
    String organo = 'auto',
  }) async {
    final base = await _baseUrlParaPeticion();
    final peticion = http.MultipartRequest('POST', Uri.parse('$base/identify'))
      ..fields['organ'] = organo
      ..files.add(
        await http.MultipartFile.fromPath(
          'image',
          foto.path,
          // Sin esto, `http` manda "application/octet-stream" y el backend
          // rechaza la foto con "El archivo debe ser una imagen".
          contentType: _tipoDeImagen(foto.path),
        ),
      );

    try {
      final respuesta = await http.Response.fromStream(
        await _cliente.send(peticion).timeout(ApiConfig.timeoutIdentificar),
      );
      return IdentificacionPlanta.fromJson(_decodificar(respuesta));
    } on TimeoutException {
      _baseUrlActiva = null;   // esta dirección dejó de servir
      throw const PlantApiException(
        'El análisis tardó demasiado. Intenta de nuevo con otra foto.',
      );
    } on SocketException {
      _baseUrlActiva = null;
      throw const PlantApiException(
        'Se perdió la conexión con el backend durante el análisis.',
      );
    } on http.ClientException {
      _baseUrlActiva = null;
      throw const PlantApiException(
        'Se perdió la conexión con el backend durante el análisis.',
      );
    } on HttpException {
      throw const PlantApiException('No se pudo leer la foto capturada.');
    } on FileSystemException {
      // La ruta de la foto desaparecio (cache limpiada por el sistema).
      throw const PlantApiException(
        'No se pudo leer la foto capturada. Intenta tomar otra.',
      );
    } on FormatException {
      throw const PlantApiException('El servidor devolvió una respuesta inválida.');
    }
  }

  /// Pide la ficha botánica a `GET /plants/{nombre}`.
  /// Devuelve `null` si Trefle no conoce la especie (no es un error).
  Future<DetallePlanta?> detalle(String nombreCientifico) async {
    final base = await _baseUrlParaPeticion();
    final uri = Uri.parse(
      '$base/plants/${Uri.encodeComponent(nombreCientifico)}',
    );

    try {
      final respuesta = await _cliente.get(uri).timeout(ApiConfig.timeoutDetalle);
      if (respuesta.statusCode == 404) return null;
      return DetallePlanta.fromJson(_decodificar(respuesta));
    } on TimeoutException {
      _baseUrlActiva = null;
      throw const PlantApiException(
        'La ficha de la planta tardó demasiado en llegar.',
      );
    } on SocketException {
      _baseUrlActiva = null;
      throw const PlantApiException(
        'Se perdió la conexión con el backend.',
      );
    } on http.ClientException {
      _baseUrlActiva = null;
      throw const PlantApiException(
        'Se perdió la conexión con el backend.',
      );
    } on FormatException {
      throw const PlantApiException('El servidor devolvió una respuesta inválida.');
    }
  }

  /// Decodifica el cuerpo o lanza [PlantApiException] con el `detail` de FastAPI.
  Map<String, dynamic> _decodificar(http.Response respuesta) {
    final cuerpo = utf8.decode(respuesta.bodyBytes);

    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      final json = jsonDecode(cuerpo);
      if (json is Map) {
        return json.cast<String, dynamic>();
      }
      // Un 200 con un JSON inesperado (lista, texto...) es un error del
      // servidor, no del cliente: lo reportamos con el mismo contrato.
      throw const PlantApiException(
        'El servidor devolvio una respuesta invalida.',
      );
    }

    String mensaje = 'Ocurrió un error en el servidor (${respuesta.statusCode}).';
    try {
      final json = jsonDecode(cuerpo);
      if (json is Map && json['detail'] is String) {
        mensaje = json['detail'] as String;
      }
    } catch (_) {
      // El cuerpo no era JSON; nos quedamos con el mensaje genérico.
    }
    throw PlantApiException(mensaje, statusCode: respuesta.statusCode);
  }

  /// Libera el cliente HTTP.
  void dispose() => _cliente.close();
}

/// Tipo MIME de la foto según su extensión.
///
/// `MultipartFile.fromPath` NO lo deduce: si no se lo pasamos, manda
/// `application/octet-stream` y el backend la rechaza como "no es una imagen".
MediaType _tipoDeImagen(String ruta) {
  final extension = ruta.toLowerCase().split('.').last;

  return switch (extension) {
    'png' => MediaType('image', 'png'),
    'webp' => MediaType('image', 'webp'),
    'heic' || 'heif' => MediaType('image', 'heic'),
    'gif' => MediaType('image', 'gif'),
    'bmp' => MediaType('image', 'bmp'),
    _ => MediaType('image', 'jpeg'),
  };
}

