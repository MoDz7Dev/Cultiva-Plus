// Un día de clima, ya resumido: es lo que consume el motor de crecimiento.
//
// Es Dart puro (sin dependencias), así que se prueba sin GPU ni internet.
class ClimaDiario {
  const ClimaDiario({
    required this.fecha,
    required this.temperaturaMaxC,
    required this.temperaturaMinC,
    this.lluviaMm = 0,
    this.et0Mm = 0,
  });

  final DateTime fecha;
  final double temperaturaMaxC;
  final double temperaturaMinC;

  /// Lluvia acumulada del día, en milímetros.
  final double lluviaMm;

  /// Evapotranspiración de referencia (ET0) del día, en milímetros.
  ///
  /// Es el agua que la planta y el suelo pierden por calor y viento.
  final double et0Mm;

  /// Temperatura media del día (la que usa el cálculo de grados día).
  double get mediaC => (temperaturaMaxC + temperaturaMinC) / 2;

  @override
  String toString() =>
      'ClimaDiario(${fecha.toIso8601String().substring(0, 10)}, '
      '${temperaturaMinC.toStringAsFixed(1)}-'
      '${temperaturaMaxC.toStringAsFixed(1)} °C, '
      '${lluviaMm.toStringAsFixed(1)} mm)';
}
