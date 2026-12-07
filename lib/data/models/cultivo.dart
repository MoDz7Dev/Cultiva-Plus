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
  );

  /// Copia registrando un riego (sube el contador y la fecha).
  Cultivo conRiego(DateTime cuando) => Cultivo(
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
  );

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
    );
  }

  @override
  String toString() => 'Cultivo($nombreComun, sembrado $fechaSiembra)';
}
