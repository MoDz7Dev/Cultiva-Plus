import 'package:cultiva_plus/data/models/evento_cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/analisis_foto.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';

/// ─── Un cultivo del jardín del usuario ────────────────────────────────
///
/// Es la pieza que faltaba para poder hacer **seguimiento**: guarda qué planta
/// es, cuándo se sembró/registró y con qué parámetros 3D se dibuja, para que
/// el jardín la muestre igual dentro de un mes.
///
/// Es Dart puro: se serializa a JSON y se prueba sin GPU ni almacenamiento.
class Cultivo {
  const Cultivo({
    required this.id,
    required this.nombreComun,
    required this.nombreCientifico,
    required this.fechaSiembra,
    required this.spec,
    this.familia,
    this.fotoPath,
    this.luz,
    this.humedad,
    this.vegetacion,
    this.ultimoRiego,
    this.riegos = 0,
    this.eventos = const [],
    this.nutrientes = 0.7,
  });

  /// Identificador local (microsegundos de cuando se guardó).
  final String id;

  final String nombreComun;
  final String nombreCientifico;
  final String? familia;

  /// Ruta de la foto con la que se identificó (puede desaparecer del cache).
  final String? fotoPath;

  /// Fecha en la que se registró el cultivo. Es el día 0 del motor.
  final DateTime fechaSiembra;

  /// Parámetros del modelo 3D (se guardan enteros, no se recalculan).
  final Planta3DSpec spec;

  final String? luz;
  final String? humedad;

  /// Medición de visión artificial sobre la foto (cobertura verde / salud).
  final ResultadoVegetacion? vegetacion;

  /// Última vez que se regó (para el seguimiento de riego).
  final DateTime? ultimoRiego;

  /// Cuántas veces se regó desde que se registró.
  final int riegos;

  /// Historial de eventos (riegos, mediciones de salud y notas).
  final List<EventoCultivo> eventos;

  /// Nutrientes disponibles (0..1). Se sube abonando.
  final double nutrientes;

  /// Días desde el último riego (`null` si nunca se regó).
  int? diasSinRiego([DateTime? hoy]) {
    final ultimo = ultimoRiego;
    if (ultimo == null) return null;
    return (hoy ?? DateTime.now()).difference(ultimo).inHours ~/ 24;
  }

  /// Días transcurridos desde la siembra (nunca negativo).
  int diasDesde([DateTime? hoy]) {
    final dias = (hoy ?? DateTime.now()).difference(fechaSiembra).inHours / 24;
    return dias <= 0 ? 0 : dias.floor();
  }

  /// Copia con otra fecha de siembra.
  ///
  /// Es la base de la simulación "en el tiempo": adelantar la fecha equivale a
  /// dejar pasar los días, y el motor recalcula etapa y progreso al instante.
  Cultivo conFecha(DateTime nuevaFecha) => Cultivo(
    id: id,
    nombreComun: nombreComun,
    nombreCientifico: nombreCientifico,
    familia: familia,
    fotoPath: fotoPath,
    fechaSiembra: nuevaFecha,
    spec: spec,
    luz: luz,
    humedad: humedad,
    vegetacion: vegetacion,
    ultimoRiego: ultimoRiego,
    riegos: riegos,
    eventos: eventos,
  );

  /// Copia registrando un riego (contador, fecha e historial).
  Cultivo conRiego(DateTime cuando) {
    final evento = EventoCultivo(
      tipo: TipoEvento.riego,
      fecha: cuando,
      valor: 18,
    );

    return Cultivo(
      id: id,
      nombreComun: nombreComun,
      nombreCientifico: nombreCientifico,
      familia: familia,
      fotoPath: fotoPath,
      fechaSiembra: fechaSiembra,
      spec: spec,
      luz: luz,
      humedad: humedad,
      vegetacion: vegetacion,
      ultimoRiego: cuando,
      riegos: riegos + 1,
      eventos: _conEvento(evento),
    );
  }

  /// Copia con un evento nuevo (y opcionalmente una medición de salud).
  Cultivo conEvento(
    EventoCultivo evento, {
    ResultadoVegetacion? vegetacionNueva,
  }) {
    return Cultivo(
      id: id,
      nombreComun: nombreComun,
      nombreCientifico: nombreCientifico,
      familia: familia,
      fotoPath: fotoPath,
      fechaSiembra: fechaSiembra,
      spec: spec,
      luz: luz,
      humedad: humedad,
      vegetacion: vegetacionNueva ?? vegetacion,
      ultimoRiego: ultimoRiego,
      riegos: riegos,
      eventos: _conEvento(evento),
    );
  }

  /// Copia sin riegos (sirve para comparar "sin manejo" en la simulación).
  Cultivo sinRiegos() => Cultivo(
    id: id,
    nombreComun: nombreComun,
    nombreCientifico: nombreCientifico,
    familia: familia,
    fotoPath: fotoPath,
    fechaSiembra: fechaSiembra,
    spec: spec,
    luz: luz,
    humedad: humedad,
    vegetacion: vegetacion,
    ultimoRiego: null,
    riegos: 0,
    eventos: eventos,
    nutrientes: nutrientes,
  );

  /// Copia con un abono aplicado: sube nutrientes y deja el evento.
  Cultivo conAbono(DateTime cuando) => Cultivo(
    id: id,
    nombreComun: nombreComun,
    nombreCientifico: nombreCientifico,
    familia: familia,
    fotoPath: fotoPath,
    fechaSiembra: fechaSiembra,
    spec: spec,
    luz: luz,
    humedad: humedad,
    vegetacion: vegetacion,
    ultimoRiego: ultimoRiego,
    riegos: riegos,
    eventos: _conEvento(
      EventoCultivo(
        tipo: TipoEvento.nota,
        fecha: cuando,
        detalle: 'Abono aplicado',
      ),
    ),
    nutrientes: (nutrientes + 0.2).clamp(0.0, 1.0),
  );

  /// Agrega el evento al historial (guarda los últimos 60).
  List<EventoCultivo> _conEvento(EventoCultivo evento) {
    final lista = [...eventos, evento];
    if (lista.length > 60) lista.removeRange(0, lista.length - 60);
    return lista;
  }

  /// Serie de salud para el gráfico (fecha + valor), del historial.
  List<(DateTime, double)> get serieSalud => [
    for (final evento in eventos)
      if (evento.tipo == TipoEvento.medicion) (evento.fecha, evento.valor),
  ];

  /// Crea un cultivo a partir de lo que devolvió la identificación.
  factory Cultivo.desde({
    required CandidatoPlanta? mejor,
    DetallePlanta? detalle,
    String? fotoPath,
    DateTime? fechaSiembra,
    String? id,
    ResultadoVegetacion? vegetacion,
  }) {
    final ahora = fechaSiembra ?? DateTime.now();
    return Cultivo(
      id: id ?? ahora.microsecondsSinceEpoch.toString(),
      nombreComun:
          mejor?.nombreComun ?? detalle?.nombreComun ?? 'Planta sin nombre',
      nombreCientifico:
          detalle?.nombreCientifico ?? mejor?.nombreCientifico ?? '—',
      familia: detalle?.familia ?? mejor?.familia,
      fotoPath: fotoPath,
      fechaSiembra: ahora,
      spec: Planta3DSpec.desde(mejor: mejor, detalle: detalle),
      luz: detalle?.luz,
      humedad: detalle?.humedad,
      vegetacion: vegetacion,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombreComun': nombreComun,
    'nombreCientifico': nombreCientifico,
    'familia': familia,
    'fotoPath': fotoPath,
    'fechaSiembra': fechaSiembra.toIso8601String(),
    'spec': spec.toJson(),
    'luz': luz,
    'humedad': humedad,
    'vegetacion': vegetacion?.toJson(),
    'ultimoRiego': ultimoRiego?.toIso8601String(),
    'riegos': riegos,
    'eventos': eventos.map((e) => e.toJson()).toList(),
    'nutrientes': nutrientes,
  };

  factory Cultivo.fromJson(Map<String, dynamic> json) {
    final vegetacionJson = json['vegetacion'];
    return Cultivo(
      id: (json['id'] as String?) ?? '',
      nombreComun: (json['nombreComun'] as String?) ?? 'Planta',
      nombreCientifico: (json['nombreCientifico'] as String?) ?? '—',
      familia: json['familia'] as String?,
      fotoPath: json['fotoPath'] as String?,
      fechaSiembra:
          DateTime.tryParse((json['fechaSiembra'] as String?) ?? '') ??
          DateTime.now(),
      spec: Planta3DSpec.fromJson(
        ((json['spec'] as Map?) ?? const {}).cast<String, dynamic>(),
      ),
      luz: json['luz'] as String?,
      humedad: json['humedad'] as String?,
      vegetacion: vegetacionJson is Map
          ? ResultadoVegetacion.fromJson(vegetacionJson.cast<String, dynamic>())
          : null,
      ultimoRiego: DateTime.tryParse((json['ultimoRiego'] as String?) ?? ''),
      riegos: (json['riegos'] as num?)?.toInt() ?? 0,
      eventos: ((json['eventos'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => EventoCultivo.fromJson(e.cast<String, dynamic>()))
          .toList(),
      nutrientes: (json['nutrientes'] as num?)?.toDouble() ?? 0.7,
    );
  }

  @override
  String toString() => 'Cultivo($nombreComun, sembrado $fechaSiembra)';
}
