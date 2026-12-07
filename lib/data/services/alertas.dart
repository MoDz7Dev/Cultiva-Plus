import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';

/// Tipo de alerta agronómica.
enum TipoAlerta { helada, calor, sequia, lluvia, viento }

/// Alerta lista para mostrar en la app.
class Alerta {
  const Alerta({
    required this.tipo,
    required this.titulo,
    required this.detalle,
    this.critica = false,
  });

  final TipoAlerta tipo;
  final String titulo;
  final String detalle;

  /// Las críticas se resaltan (rojo) y son las que piden acción inmediata.
  final bool critica;
}

/// ─── Alertas agronómicas ──────────────────────────────────────────────
///
/// Reglas simples y explicables, calculadas con los datos que ya tenemos:
///
///  • **Helada**: mínima de hoy ≤ 3 °C.
///  • **Calor**: máxima de hoy ≥ 35 °C.
///  • **Sequía**: el balance hídrico marca estrés.
///  • **Lluvia**: ≥ 60 mm acumulados en los últimos 3 días.
///  • **Viento**: ≥ 40 km/h (rompe flores y acuesta plantas chicas).
///
/// Dart puro: se prueba sin GPU ni red.
class Alertas {
  const Alertas._();

  static List<Alerta> evaluar({
    EstadoHidrico? hidrico,
    Clima? clima,
    List<ClimaDiario> dias = const [],
  }) {
    final lista = <Alerta>[];

    if (hidrico != null && hidrico.necesitaRiego) {
      lista.add(
        Alerta(
          tipo: TipoAlerta.sequia,
          titulo: 'Falta agua',
          detalle:
              'El suelo está al ${hidrico.porcentaje} %. Regá para no frenar '
              'el crecimiento.',
          critica: hidrico.estres >= 0.7,
        ),
      );
    }

    if (dias.isNotEmpty) {
      final hoy = dias.last;

      if (hoy.temperaturaMinC <= 3) {
        lista.add(
          Alerta(
            tipo: TipoAlerta.helada,
            titulo: 'Riesgo de helada',
            detalle:
                'Mínima de ${hoy.temperaturaMinC.round()} °C. Cubrí el cultivo '
                'o adelantá la cosecha.',
            critica: hoy.temperaturaMinC <= 0,
          ),
        );
      }

      if (hoy.temperaturaMaxC >= 35) {
        lista.add(
          Alerta(
            tipo: TipoAlerta.calor,
            titulo: 'Calor extremo',
            detalle:
                'Máxima de ${hoy.temperaturaMaxC.round()} °C. Regá temprano y '
                'evitá el estrés hídrico.',
            critica: hoy.temperaturaMaxC >= 40,
          ),
        );
      }

      final ultimos = dias.length >= 3 ? dias.sublist(dias.length - 3) : dias;
      final lluvia3 = ultimos.fold<double>(0, (suma, d) => suma + d.lluviaMm);
      if (lluvia3 >= 60) {
        lista.add(
          Alerta(
            tipo: TipoAlerta.lluvia,
            titulo: 'Lluvia acumulada',
            detalle:
                '${lluvia3.round()} mm en 3 días. Revisá encharcamiento y '
                'hongos.',
            critica: lluvia3 >= 100,
          ),
        );
      }
    }

    if (clima != null && clima.vientoKmh >= 40) {
      lista.add(
        Alerta(
          tipo: TipoAlerta.viento,
          titulo: 'Viento fuerte',
          detalle:
              '${clima.vientoKmh.round()} km/h. Puede quebrar tallos y tirar '
              'flores.',
          critica: clima.vientoKmh >= 60,
        ),
      );
    }

    // Las críticas primero.
    lista.sort((a, b) => (b.critica ? 1 : 0).compareTo(a.critica ? 1 : 0));
    return lista;
  }
}
