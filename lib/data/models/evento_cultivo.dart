// Un evento del historial de un cultivo: riego, medición de salud o nota.
//
// Es Dart puro: se serializa con el cultivo y se prueba sin GPU.

/// Tipo de evento del historial.
enum TipoEvento { riego, medicion, nota }

/// Entrada del historial de un cultivo.
class EventoCultivo {
  const EventoCultivo({
    required this.tipo,
    required this.fecha,
    this.valor = 0,
    this.detalle,
  });

  final TipoEvento tipo;
  final DateTime fecha;

  /// Salud 0-100 en las mediciones, mm en los riegos.
  final double valor;

  final String? detalle;

  /// Texto listo para el historial.
  String get etiqueta => switch (tipo) {
    TipoEvento.riego => 'Riego',
    TipoEvento.medicion => 'Salud ${valor.round()}/100',
    TipoEvento.nota => detalle ?? 'Nota',
  };

  Map<String, dynamic> toJson() => {
    'tipo': tipo.name,
    'fecha': fecha.toIso8601String(),
    'valor': valor,
    'detalle': detalle,
  };

  factory EventoCultivo.fromJson(Map<String, dynamic> json) {
    return EventoCultivo(
      tipo: TipoEvento.values.firstWhere(
        (t) => t.name == json['tipo'],
        orElse: () => TipoEvento.nota,
      ),
      fecha:
          DateTime.tryParse((json['fecha'] as String?) ?? '') ?? DateTime.now(),
      valor: (json['valor'] as num?)?.toDouble() ?? 0,
      detalle: json['detalle'] as String?,
    );
  }
}
