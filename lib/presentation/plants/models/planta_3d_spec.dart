import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/presentation/plants/models/perfil_cultivo.dart';

/// Porte (forma general) de la planta: decide cómo se arma en 3D.
enum PortePlanta {
  /// Baja y de tallo blando: maíz, yuca, tomate, lechuga...
  herbacea,

  /// Leñosa y mediana: café, cacao, rosa, ají...
  arbustiva,

  /// Leñosa y alta: mango, aguacate, pino...
  arborea,
}

/// Fase visible del ciclo de vida, derivada de la etapa (0..1).
///
/// Es lo que hace que la planta **cambie** y no sólo crezca: brota, crece,
/// florece, fructifica y al final senesce (amarillea y pierde hojas).
enum FaseVisible { brote, vegetativo, floracion, fructificacion, senescencia }

/// ─── Especificación 3D de una planta ──────────────────────────────────
///
/// Traduce lo que devolvió la API (Pl@ntNet + Trefle) a los parámetros con
/// los que se construye el modelo 3D: porte, altura, número de hojas, colores
/// y etapa de crecimiento.
///
/// Dos reglas de diseño:
///   1. **Determinista**: la misma especie dibuja siempre la misma planta
///      (la semilla sale del nombre científico, no de un `Random()` suelto).
///   2. **Dart puro**: no toca GPU ni `flutter_scene`, así se testea fácil.
class Planta3DSpec {
  const Planta3DSpec({
    required this.nombre,
    required this.porte,
    required this.altura,
    required this.numeroHojas,
    required this.numeroFlores,
    required this.colorTallo,
    required this.colorHoja,
    required this.colorFlor,
    this.etapaCrecimiento = 0.85,
    this.perfil = PerfilCultivo.generico,
  });

  /// Nombre con el que se eligió el modelo (para logs y tests).
  final String nombre;

  final PortePlanta porte;

  /// Forma de crecimiento del tipo de cultivo (cereal, hoja verde, árbol...).
  final PerfilCultivo perfil;

  /// Altura del tallo, en unidades de escena (≈ metros).
  final double altura;

  /// Cuántas hojas lleva el modelo (4 a 14).
  final int numeroHojas;

  /// Cuántas flores/frutos lleva (0 a 3).
  final int numeroFlores;

  final Color colorTallo;
  final Color colorHoja;
  final Color colorFlor;

  /// Qué tan desarrollada está la planta (0 = brote, 1 = adulta).
  final double etapaCrecimiento;

  /// Construye la especificación a partir de la identificación y la ficha.
  ///
  /// Ninguno de los dos es obligatorio: si la API solo dio el nombre
  /// científico, igual se genera una planta coherente.
  factory Planta3DSpec.desde({
    CandidatoPlanta? mejor,
    DetallePlanta? detalle,
    double etapaCrecimiento = 0.85,
  }) {
    final nombre =
        mejor?.nombreComun ??
        detalle?.nombreComun ??
        detalle?.nombreCientifico ??
        mejor?.nombreCientifico ??
        'Planta';

    // La semilla depende de la especie: misma planta -> mismo modelo.
    final semilla = _semilla(
      detalle?.nombreCientifico ?? mejor?.nombreCientifico ?? nombre,
    );
    final azar = math.Random(semilla);

    final porte = _porteDe(
      nombre: nombre,
      familia: detalle?.familia ?? mejor?.familia,
      genero: detalle?.genero ?? mejor?.genero,
      semilla: semilla,
    );

    final perfil = PerfilCultivo.para(
      nombre,
      familia: detalle?.familia ?? mejor?.familia,
      porte: porte.name,
    );

    final (minAltura, maxAltura) = switch (porte) {
      PortePlanta.herbacea => (0.55, 1.05),
      PortePlanta.arbustiva => (0.95, 1.55),
      PortePlanta.arborea => (1.45, 2.10),
    };
    final altura =
        _entre(azar, minAltura, maxAltura) *
        etapaCrecimiento *
        perfil.alturaRelativa;

    final (minHojas, maxHojas) = switch (porte) {
      PortePlanta.herbacea => (4, 7),
      PortePlanta.arbustiva => (6, 10),
      PortePlanta.arborea => (8, 14),
    };
    var hojas = minHojas + azar.nextInt(maxHojas - minHojas + 1);

    // La ficha de Trefle dice cuánta luz y humedad necesita: eso se nota.
    final luz = (detalle?.luz ?? '').toLowerCase();
    final humedad = (detalle?.humedad ?? '').toLowerCase();
    if (luz.contains('som') || humedad.contains('baj')) {
      hojas = math.max(minHojas, hojas - 2); // media sombra: menos hojas
    }
    if (luz.contains('sol') && humedad.contains('alt')) {
      hojas = math.min(maxHojas, hojas + 1); // pleno sol + humedad: frondosa
    }

    // Los cultivos suelen mostrar flor/fruto, y llaman más la atención.
    final flores = (mejor?.esCultivo ?? false)
        ? azar.nextInt(4)
        : azar.nextInt(3);

    final verdes = luz.contains('som') ? _verdesSombra : _verdes;
    return Planta3DSpec(
      nombre: nombre,
      porte: porte,
      perfil: perfil,
      altura: altura,
      numeroHojas: hojas,
      numeroFlores: flores,
      colorTallo: _tallos[azar.nextInt(_tallos.length)],
      colorHoja: verdes[azar.nextInt(verdes.length)],
      colorFlor: _flores[azar.nextInt(_flores.length)],
      etapaCrecimiento: etapaCrecimiento,
    );
  }

  /// Copia con otra etapa de crecimiento (para "regar y ver crecer").
  Planta3DSpec conEtapa(double nuevaEtapa) {
    final etapa = nuevaEtapa.clamp(0.15, 1.0);
    return Planta3DSpec(
      nombre: nombre,
      porte: porte,
      perfil: perfil,
      altura: altura / etapaCrecimiento * etapa,
      numeroHojas: numeroHojas,
      numeroFlores: numeroFlores,
      colorTallo: colorTallo,
      colorHoja: colorHoja,
      colorFlor: colorFlor,
      etapaCrecimiento: etapa,
    );
  }

  /// Hojas que se dibujan según la etapa: al inicio pocas, al final todas.
  ///
  /// Así el crecimiento se **ve**: un brote no puede tener 14 hojas. En la
  /// senescencia (etapa > 0.92) la planta vuelve a perder hojas.
  int get hojasVisibles {
    if (numeroHojas <= 2) return numeroHojas;

    final etapa = etapaCrecimiento.clamp(0.0, 1.0);
    var proporcion = 0.35 + 0.65 * etapa;

    if (etapa > 0.92) {
      // Se le caen las hojas: hasta un 45 % menos en el final del ciclo.
      proporcion *= 1 - ((etapa - 0.92) / 0.08) * 0.45;
    }

    return (numeroHojas * proporcion).round().clamp(2, numeroHojas);
  }

  /// Fase del ciclo de vida que corresponde a la etapa actual.
  FaseVisible get fase {
    final etapa = etapaCrecimiento.clamp(0.0, 1.0);
    if (etapa < 0.25) return FaseVisible.brote;
    if (etapa < 0.50) return FaseVisible.vegetativo;
    if (etapa < 0.70) return FaseVisible.floracion;
    if (etapa < 0.92) return FaseVisible.fructificacion;
    return FaseVisible.senescencia;
  }

  /// Texto de la fase para la interfaz.
  String get etiquetaFase => switch (fase) {
    FaseVisible.brote => 'Brote',
    FaseVisible.vegetativo => 'Crecimiento',
    FaseVisible.floracion => 'Floración',
    FaseVisible.fructificacion => 'Fructificación',
    FaseVisible.senescencia => 'Senescencia',
  };

  /// ¿Muestra flores? Sólo en floración y si la especie tiene flores.
  bool get tieneFlores => fase == FaseVisible.floracion && numeroFlores > 0;

  /// ¿Muestra frutos? Sólo en fructificación (los frutos ocupan el lugar de
  /// las flores).
  bool get tieneFrutos =>
      fase == FaseVisible.fructificacion && numeroFlores > 0;

  /// Color de la hoja según la fase: claro al brotar, pleno en el crecimiento
  /// y amarillento en la senescencia.
  Color get colorHojaEnFase => switch (fase) {
    FaseVisible.brote => Color.lerp(colorHoja, const Color(0xFF9CCC65), 0.35)!,
    FaseVisible.vegetativo || FaseVisible.floracion => colorHoja,
    FaseVisible.fructificacion => Color.lerp(
      colorHoja,
      const Color(0xFF6B8E23),
      0.15,
    )!,
    FaseVisible.senescencia => Color.lerp(
      colorHoja,
      const Color(0xFFD9B44A),
      0.75,
    )!,
  };

  /// Color del fruto: el de la flor, más maduro.
  Color get colorFrutoEnFase =>
      Color.lerp(colorFlor, const Color(0xFFC62828), 0.35)!;

  /// Serializa la spec para poder guardarla junto al cultivo.
  ///
  /// Se guarda completa (no se recalcula al leer) para que la planta del
  /// jardín se siga viendo igual aunque mañana cambie la tabla de portes.
  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'porte': porte.name,
    'perfil': perfil.name,
    'altura': altura,
    'numeroHojas': numeroHojas,
    'numeroFlores': numeroFlores,
    'colorTallo': colorTallo.toARGB32(),
    'colorHoja': colorHoja.toARGB32(),
    'colorFlor': colorFlor.toARGB32(),
    'etapaCrecimiento': etapaCrecimiento,
  };

  factory Planta3DSpec.fromJson(Map<String, dynamic> json) {
    return Planta3DSpec(
      nombre: (json['nombre'] as String?) ?? 'Planta',
      porte: PortePlanta.values.firstWhere(
        (p) => p.name == json['porte'],
        orElse: () => PortePlanta.herbacea,
      ),
      perfil: PerfilCultivo.values.firstWhere(
        (p) => p.name == json['perfil'],
        orElse: () => PerfilCultivo.generico,
      ),
      altura: (json['altura'] as num?)?.toDouble() ?? 0.8,
      numeroHojas: (json['numeroHojas'] as num?)?.toInt() ?? 5,
      numeroFlores: (json['numeroFlores'] as num?)?.toInt() ?? 0,
      colorTallo: Color((json['colorTallo'] as num?)?.toInt() ?? 0xFF4E7A3A),
      colorHoja: Color((json['colorHoja'] as num?)?.toInt() ?? 0xFF388E3C),
      colorFlor: Color((json['colorFlor'] as num?)?.toInt() ?? 0xFFF2C14E),
      etapaCrecimiento: (json['etapaCrecimiento'] as num?)?.toDouble() ?? 0.85,
    );
  }

  /// Semilla estable por especie (no usar `hashCode`: cambia entre ejecuciones).
  static int _semilla(String texto) {
    var valor = 17;
    for (final unidad in texto.toLowerCase().codeUnits) {
      valor = (valor * 31 + unidad) & 0x7fffffff;
    }
    return valor;
  }

  static double _entre(math.Random azar, double min, double max) =>
      min + azar.nextDouble() * (max - min);

  /// Porte según el nombre común, la familia o —si no hay pistas— la semilla.
  static PortePlanta _porteDe({
    required String nombre,
    String? familia,
    String? genero,
    required int semilla,
  }) {
    final clave = '$nombre ${familia ?? ''} ${genero ?? ''}'.toLowerCase();

    for (final entrada in _portesConocidos.entries) {
      if (clave.contains(entrada.key)) return entrada.value;
    }

    // Familias botánicas con porte bastante predecible.
    final fam = (familia ?? '').toLowerCase();
    if (fam.contains('poaceae') || fam.contains('asteraceae')) {
      return PortePlanta.herbacea;
    }
    if (fam.contains('rosaceae') || fam.contains('cactaceae')) {
      return PortePlanta.arbustiva;
    }
    if (fam.contains('anacardiaceae') ||
        fam.contains('lauraceae') ||
        fam.contains('myrtaceae') ||
        fam.contains('pinaceae') ||
        fam.contains('arecaceae')) {
      return PortePlanta.arborea;
    }

    // Sin datos: reparto estable por especie (60 % herbáceas).
    final dado = semilla % 100;
    if (dado < 60) return PortePlanta.herbacea;
    if (dado < 85) return PortePlanta.arbustiva;
    return PortePlanta.arborea;
  }

  // ─── Paleta (coherente con `app_colors.dart`) ────────────────────────

  static const List<Color> _verdes = [
    Color(0xFF2E7D32),
    Color(0xFF388E3C),
    Color(0xFF43A047),
    Color(0xFF4CAF50),
    Color(0xFF66BB6A),
    Color(0xFF7CC47C),
  ];

  static const List<Color> _verdesSombra = [
    Color(0xFF1B5E37),
    Color(0xFF2E7D32),
    Color(0xFF255B2E),
    Color(0xFF33691E),
  ];

  static const List<Color> _tallos = [
    Color(0xFF4E7A3A),
    Color(0xFF5D8A45),
    Color(0xFF6B5B3E),
    Color(0xFF7A6A4F),
  ];

  static const List<Color> _flores = [
    Color(0xFFE9A6C7),
    Color(0xFFF2C14E),
    Color(0xFFE36B6B),
    Color(0xFFB39DDB),
    Color(0xFFFFF3C4),
  ];

  /// Cultivos y plantas típicos: porte "a ojo de buen cubero".
  ///
  /// La clave se busca como subcadena del nombre en minúsculas, así que
  /// "Maíz", "maiz" y "Zea mays (maíz)" caen todos en el mismo caso.
  static const Map<String, PortePlanta> _portesConocidos = {
    // Herbáceas / cultivos bajos
    'maiz': PortePlanta.herbacea,
    'maíz': PortePlanta.herbacea,
    'arroz': PortePlanta.herbacea,
    'trigo': PortePlanta.herbacea,
    'yuca': PortePlanta.herbacea,
    'papa': PortePlanta.herbacea,
    'tomate': PortePlanta.herbacea,
    'lechuga': PortePlanta.herbacea,
    'frijol': PortePlanta.herbacea,
    'soya': PortePlanta.herbacea,
    'girasol': PortePlanta.herbacea,
    'cebolla': PortePlanta.herbacea,
    'zanahoria': PortePlanta.herbacea,
    'caña': PortePlanta.herbacea,
    'cana de azucar': PortePlanta.herbacea,
    'platano': PortePlanta.herbacea,
    'plátano': PortePlanta.herbacea,
    'banano': PortePlanta.herbacea,
    'monstera': PortePlanta.herbacea,
    // Arbustivas
    'cafe': PortePlanta.arbustiva,
    'café': PortePlanta.arbustiva,
    'cacao': PortePlanta.arbustiva,
    'rosa': PortePlanta.arbustiva,
    'aji': PortePlanta.arbustiva,
    'ají': PortePlanta.arbustiva,
    'pimiento': PortePlanta.arbustiva,
    'berenjena': PortePlanta.arbustiva,
    'algodon': PortePlanta.arbustiva,
    'algodón': PortePlanta.arbustiva,
    'mora': PortePlanta.arbustiva,
    'lulo': PortePlanta.arbustiva,
    'uva': PortePlanta.arbustiva,
    'vid': PortePlanta.arbustiva,
    'cactus': PortePlanta.arbustiva,
    'suculenta': PortePlanta.arbustiva,
    // Arbóreas
    'mango': PortePlanta.arborea,
    'aguacate': PortePlanta.arborea,
    'naranja': PortePlanta.arborea,
    'limon': PortePlanta.arborea,
    'limón': PortePlanta.arborea,
    'manzana': PortePlanta.arborea,
    'guayaba': PortePlanta.arborea,
    'pino': PortePlanta.arborea,
    'roble': PortePlanta.arborea,
    'cedro': PortePlanta.arborea,
    'nogal': PortePlanta.arborea,
    'eucalipto': PortePlanta.arborea,
    'papaya': PortePlanta.arborea,
  };
}
