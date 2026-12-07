import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';

/// ─── Jardín de ejemplo (modo demostración) ────────────────────────────
///
/// Tres cultivos con edades muy distintas para que, al abrir el jardín, se vean
/// **tres etapas de crecimiento a la vez** sin esperar días reales.
///
/// Sirve también de red de seguridad en una exposición: si el backend no
/// responde o no hay internet, la demo arranca igual.
List<Cultivo> cultivosDeDemostracion({DateTime? hoy}) {
  final ahora = hoy ?? DateTime.now();

  Cultivo crear({
    required String id,
    required String comun,
    required String cientifico,
    required String familia,
    required int dias,
    String? luz,
    String? humedad,
  }) {
    return Cultivo.desde(
      mejor: CandidatoPlanta(
        nombreComun: comun,
        nombreCientifico: cientifico,
        familia: familia,
        esCultivo: true,
      ),
      detalle: DetallePlanta(
        nombreCientifico: cientifico,
        nombreComun: comun,
        familia: familia,
        luz: luz,
        humedad: humedad,
        resumen: 'Cultivo de ejemplo para la demostración de Cultiva+.',
      ),
      fechaSiembra: ahora.subtract(Duration(days: dias)),
      id: id,
    );
  }

  return [
    // Brote: pocos días -> etapa temprana.
    crear(
      id: 'demo-maiz',
      comun: 'Maíz',
      cientifico: 'Zea mays',
      familia: 'Poaceae',
      dias: 12,
      luz: 'Pleno sol',
      humedad: 'Media',
    ),
    // Crecimiento: ya se nota el avance del ciclo.
    crear(
      id: 'demo-cafe',
      comun: 'Café',
      cientifico: 'Coffea arabica',
      familia: 'Rubiaceae',
      dias: 45,
      luz: 'Luz media',
      humedad: 'Alta',
    ),
    // Adulto: cerca del final del ciclo.
    crear(
      id: 'demo-mango',
      comun: 'Mango',
      cientifico: 'Mangifera indica',
      familia: 'Anacardiaceae',
      dias: 150,
      luz: 'Pleno sol',
      humedad: 'Media',
    ),
  ];
}
