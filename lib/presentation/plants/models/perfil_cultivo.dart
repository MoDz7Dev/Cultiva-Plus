/// ─── Perfil de crecimiento por tipo de cultivo ────────────────────────
///
/// Define **cómo se ve y cómo crece** cada familia de planta en el 3D:
/// un maíz no es un tomate ni un mango. Con esto, al identificar una especie
/// el modelo sale con la forma de su grupo (cereal, hoja verde, tubérculo,
/// solanácea, arbusto o árbol).
///
/// Son valores de forma, no de botánica fina: están pensados para que el
/// modelo "se parezca" y para que el crecimiento se note.
enum PerfilCultivo {
  /// Maíz, trigo, arroz, caña: alto, hojas largas y algo colgantes.
  cereal(
    etiqueta: 'Cereal',
    alturaRelativa: 1.15,
    anchoHoja: 0.38,
    largoHoja: 2.2,
    anguloHoja: 0.55,
    grosorTallo: 0.8,
    dispersion: 1.0,
  ),

  /// Lechuga, espinaca, acelga, albahaca: bajo y frondoso.
  hojaVerde(
    etiqueta: 'Hoja verde',
    alturaRelativa: 0.70,
    anchoHoja: 1.00,
    largoHoja: 1.05,
    anguloHoja: 0.90,
    grosorTallo: 0.7,
    dispersion: 0.70,
  ),

  /// Papa, yuca, zanahoria, cebolla: tallo corto y hojas compuestas.
  tuberculo(
    etiqueta: 'Tubérculo',
    alturaRelativa: 0.80,
    anchoHoja: 0.82,
    largoHoja: 1.30,
    anguloHoja: 0.60,
    grosorTallo: 1.0,
    dispersion: 0.90,
  ),

  /// Tomate, ají, pimiento, berenjena, lulo.
  solanacea(
    etiqueta: 'Solanácea',
    alturaRelativa: 1.00,
    anchoHoja: 0.78,
    largoHoja: 1.40,
    anguloHoja: 0.50,
    grosorTallo: 1.0,
    dispersion: 1.00,
  ),

  /// Café, cacao, rosa, mora, vid: leñoso, hojas densas y pequeñas.
  arbusto(
    etiqueta: 'Arbusto',
    alturaRelativa: 1.05,
    anchoHoja: 0.62,
    largoHoja: 1.00,
    anguloHoja: 0.40,
    grosorTallo: 1.6,
    dispersion: 1.20,
  ),

  /// Mango, aguacate, cítricos, pino: tronco grueso y copa alta.
  arbol(
    etiqueta: 'Árbol',
    alturaRelativa: 1.35,
    anchoHoja: 0.72,
    largoHoja: 1.20,
    anguloHoja: 0.35,
    grosorTallo: 2.0,
    dispersion: 1.40,
  ),

  /// Sin datos suficientes: forma equilibrada.
  generico(
    etiqueta: 'Planta',
    alturaRelativa: 1.00,
    anchoHoja: 0.80,
    largoHoja: 1.30,
    anguloHoja: 0.50,
    grosorTallo: 1.0,
    dispersion: 1.00,
  );

  const PerfilCultivo({
    required this.etiqueta,
    required this.alturaRelativa,
    required this.anchoHoja,
    required this.largoHoja,
    required this.anguloHoja,
    required this.grosorTallo,
    required this.dispersion,
  });

  /// Nombre legible del perfil (para mostrar/tests).
  final String etiqueta;

  /// Multiplicador de la altura del tallo.
  final double alturaRelativa;

  /// Ancho de la hoja (eje X).
  final double anchoHoja;

  /// Largo de la hoja (eje Z).
  final double largoHoja;

  /// Inclinación de la hoja respecto al tallo (radianes).
  final double anguloHoja;

  /// Grosor del tallo relativo.
  final double grosorTallo;

  /// Qué tan lejos del tallo se reparten las hojas.
  final double dispersion;

  /// Elige el perfil según el nombre común, la familia y el porte.
  ///
  /// [porte] es el nombre del `PortePlanta` (`herbacea` | `arbustiva` |
  /// `arborea`); se recibe como texto para no crear un import circular.
  static PerfilCultivo para(String nombre, {String? familia, String? porte}) {
    final clave = '$nombre ${familia ?? ''}'.toLowerCase();

    for (final entrada in _porNombre.entries) {
      if (clave.contains(entrada.key)) return entrada.value;
    }

    // Sin pistas por nombre: manda el porte de la planta.
    return switch (porte) {
      'arbustiva' => PerfilCultivo.arbusto,
      'arborea' => PerfilCultivo.arbol,
      'herbacea' => PerfilCultivo.hojaVerde,
      _ => PerfilCultivo.generico,
    };
  }

  /// Nombres reconocibles -> perfil. Se busca por subcadena.
  static const Map<String, PerfilCultivo> _porNombre = {
    // Cereales
    'maiz': PerfilCultivo.cereal,
    'maíz': PerfilCultivo.cereal,
    'trigo': PerfilCultivo.cereal,
    'arroz': PerfilCultivo.cereal,
    'cebada': PerfilCultivo.cereal,
    'avena': PerfilCultivo.cereal,
    'sorgo': PerfilCultivo.cereal,
    'caña': PerfilCultivo.cereal,
    'cana de azucar': PerfilCultivo.cereal,
    'poaceae': PerfilCultivo.cereal,
    // Hojas verdes
    'lechuga': PerfilCultivo.hojaVerde,
    'espinaca': PerfilCultivo.hojaVerde,
    'acelga': PerfilCultivo.hojaVerde,
    'repollo': PerfilCultivo.hojaVerde,
    'albahaca': PerfilCultivo.hojaVerde,
    'cilantro': PerfilCultivo.hojaVerde,
    'perejil': PerfilCultivo.hojaVerde,
    'menta': PerfilCultivo.hojaVerde,
    'monstera': PerfilCultivo.hojaVerde,
    // Tubérculos y raíces
    'papa': PerfilCultivo.tuberculo,
    'patata': PerfilCultivo.tuberculo,
    'yuca': PerfilCultivo.tuberculo,
    'mandioca': PerfilCultivo.tuberculo,
    'zanahoria': PerfilCultivo.tuberculo,
    'remolacha': PerfilCultivo.tuberculo,
    'cebolla': PerfilCultivo.tuberculo,
    'ajo': PerfilCultivo.tuberculo,
    'ñame': PerfilCultivo.tuberculo,
    // Solanáceas
    'tomate': PerfilCultivo.solanacea,
    'jitomate': PerfilCultivo.solanacea,
    'aji': PerfilCultivo.solanacea,
    'ají': PerfilCultivo.solanacea,
    'pimiento': PerfilCultivo.solanacea,
    'berenjena': PerfilCultivo.solanacea,
    'lulo': PerfilCultivo.solanacea,
    'solanum': PerfilCultivo.solanacea,
    // Arbustos
    'cafe': PerfilCultivo.arbusto,
    'café': PerfilCultivo.arbusto,
    'cacao': PerfilCultivo.arbusto,
    'rosa': PerfilCultivo.arbusto,
    'mora': PerfilCultivo.arbusto,
    'vid': PerfilCultivo.arbusto,
    'uva': PerfilCultivo.arbusto,
    'algodón': PerfilCultivo.arbusto,
    'algodon': PerfilCultivo.arbusto,
    'cactus': PerfilCultivo.arbusto,
    // Árboles
    'mango': PerfilCultivo.arbol,
    'aguacate': PerfilCultivo.arbol,
    'naranja': PerfilCultivo.arbol,
    'limón': PerfilCultivo.arbol,
    'limon': PerfilCultivo.arbol,
    'manzana': PerfilCultivo.arbol,
    'guayaba': PerfilCultivo.arbol,
    'papaya': PerfilCultivo.arbol,
    'pino': PerfilCultivo.arbol,
    'roble': PerfilCultivo.arbol,
    'cedro': PerfilCultivo.arbol,
    'nogal': PerfilCultivo.arbol,
    'eucalipto': PerfilCultivo.arbol,
  };
}
