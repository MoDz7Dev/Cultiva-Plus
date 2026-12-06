// Clima actual del lugar donde está el usuario.
//
// Se usa para que la escena 3D reaccione a lo que pasa afuera: con lluvia
// caen gotas y la planta se inclina, con sol la luz es cálida, de noche se ve
// azulada y crece más despacio...
//
// Es Dart puro (no depende de `flutter_scene` ni de `dart:ui`), así que se
// puede probar con `flutter test` sin GPU.

/// Estado del cielo, ya traducido de los códigos WMO de Open-Meteo.
enum CondicionClima {
  despejado,
  parcial,
  nublado,
  niebla,
  llovizna,
  lluvia,
  tormenta,
  nieve,
}

/// Clima puntual que alimenta la escena 3D.
class Clima {
  const Clima({
    required this.condicion,
    this.temperaturaC = 20,
    this.vientoKmh = 0,
    this.humedad = 50,
    this.esDeNoche = false,
    this.lugar,
  });

  final CondicionClima condicion;

  /// Temperatura en grados Celsius.
  final double temperaturaC;

  /// Viento en km/h.
  final double vientoKmh;

  /// Humedad relativa en porcentaje (0-100).
  final double humedad;

  /// `true` cuando en el lugar ya es de noche.
  final bool esDeNoche;

  /// Ciudad del usuario, si la geolocalización por IP la devolvió.
  final String? lugar;

  /// Lee el bloque `current` de Open-Meteo.
  ///
  /// Ejemplo de respuesta:
  /// ```json
  /// {"current": {"temperature_2m": 18.4, "relative_humidity_2m": 82,
  ///              "is_day": 1, "weather_code": 61, "wind_speed_10m": 9.7}}
  /// ```
  factory Clima.desdeOpenMeteo(Map<String, dynamic> json, {String? lugar}) {
    final actual =
        (json['current'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final codigo = (actual['weather_code'] as num?)?.toInt() ?? 0;

    return Clima(
      condicion: condicionDesdeCodigoWmo(codigo),
      temperaturaC: (actual['temperature_2m'] as num?)?.toDouble() ?? 20,
      vientoKmh: (actual['wind_speed_10m'] as num?)?.toDouble() ?? 0,
      humedad: (actual['relative_humidity_2m'] as num?)?.toDouble() ?? 50,
      esDeNoche: ((actual['is_day'] as num?)?.toInt() ?? 1) == 0,
      lugar: lugar,
    );
  }

  /// Traduce un código WMO (el que usa Open-Meteo) a [CondicionClima].
  static CondicionClima condicionDesdeCodigoWmo(int codigo) {
    if (codigo == 0) return CondicionClima.despejado;
    if (codigo == 1 || codigo == 2) return CondicionClima.parcial;
    if (codigo == 3) return CondicionClima.nublado;
    if (codigo == 45 || codigo == 48) return CondicionClima.niebla;
    if (codigo >= 51 && codigo <= 57) return CondicionClima.llovizna;
    if (codigo >= 61 && codigo <= 67) return CondicionClima.lluvia;
    if (codigo >= 71 && codigo <= 77) return CondicionClima.nieve;
    if (codigo >= 80 && codigo <= 82) return CondicionClima.lluvia;
    if (codigo == 85 || codigo == 86) return CondicionClima.nieve;
    if (codigo >= 95) return CondicionClima.tormenta;
    // 4x no usados y códigos futuros: lo más prudente es "nublado".
    return CondicionClima.nublado;
  }

  /// Texto corto para la tarjeta.
  String get etiqueta => switch (condicion) {
    CondicionClima.despejado => 'Despejado',
    CondicionClima.parcial => 'Parcialmente nublado',
    CondicionClima.nublado => 'Nublado',
    CondicionClima.niebla => 'Niebla',
    CondicionClima.llovizna => 'Llovizna',
    CondicionClima.lluvia => 'Lluvia',
    CondicionClima.tormenta => 'Tormenta',
    CondicionClima.nieve => 'Nieve',
  };

  /// ¿Cae algo del cielo?
  bool get hayPrecipitacion =>
      condicion == CondicionClima.llovizna ||
      condicion == CondicionClima.lluvia ||
      condicion == CondicionClima.tormenta ||
      condicion == CondicionClima.nieve;

  /// Viento normalizado 0..1 (40 km/h ya cuenta como "fuerte").
  ///
  /// A más viento, más se inclina la planta en la escena.
  double get fuerzaViento => (vientoKmh / 40).clamp(0.0, 1.0);

  /// `true` cuando el viento se nota de verdad.
  bool get hayViento => vientoKmh >= 12;

  @override
  String toString() =>
      'Clima($etiqueta, ${temperaturaC.toStringAsFixed(0)} °C, '
      'viento ${vientoKmh.toStringAsFixed(0)} km/h)';
}
