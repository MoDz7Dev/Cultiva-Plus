import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:cultiva_plus/data/services/notificaciones_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los avisos locales se apoyan en dos helpers puros: la firma del grupo de
/// alertas (para no repetir el mismo aviso) y la decisión de avisar o no.
/// Se prueban sin plugin ni sistema operativo.
void main() {
  test('firmaDe usa sólo las críticas, ordenadas y sin repetir', () {
    const alertas = [
      Alerta(tipo: TipoAlerta.sequia, titulo: 'Falta agua', detalle: 'x'),
      Alerta(
        tipo: TipoAlerta.viento,
        titulo: 'Viento fuerte',
        detalle: 'x',
        critica: true,
      ),
      Alerta(
        tipo: TipoAlerta.helada,
        titulo: 'Riesgo de helada',
        detalle: 'x',
        critica: true,
      ),
    ];

    expect(NotificacionesService.firmaDe(alertas), 'helada+viento');
    expect(NotificacionesService.firmaDe(alertas.take(1).toList()), '');
    expect(NotificacionesService.firmaDe(const []), '');
  });

  test('tocaAvisar respeta el cooldown y los cambios de firma', () {
    final ahora = DateTime(2026, 6, 12, 10);
    String sello(String firma, Duration hace) =>
        '$firma|${ahora.subtract(hace).millisecondsSinceEpoch}';

    // Nunca se avisó: avisa.
    expect(
      NotificacionesService.tocaAvisar(
        firma: 'helada',
        ultimo: null,
        ahora: ahora,
      ),
      isTrue,
    );

    // Misma alerta hace 1 h: no molesta de nuevo.
    expect(
      NotificacionesService.tocaAvisar(
        firma: 'helada',
        ultimo: sello('helada', const Duration(hours: 1)),
        ahora: ahora,
      ),
      isFalse,
    );

    // Cambió el peligro (ahora también sequía): avisa aunque sea pronto.
    expect(
      NotificacionesService.tocaAvisar(
        firma: 'helada+sequia',
        ultimo: sello('helada', const Duration(hours: 1)),
        ahora: ahora,
      ),
      isTrue,
    );

    // Pasaron 13 h: vuelve a avisar del mismo tema.
    expect(
      NotificacionesService.tocaAvisar(
        firma: 'helada',
        ultimo: sello('helada', const Duration(hours: 13)),
        ahora: ahora,
      ),
      isTrue,
    );

    // Registro corrupto: se prefiere avisar.
    expect(
      NotificacionesService.tocaAvisar(
        firma: 'helada',
        ultimo: 'basura',
        ahora: ahora,
      ),
      isTrue,
    );
  });

  test('proximaManana da hoy si aún no son las 7 y mañana si ya pasaron', () {
    // Antes de las 7: el recordatorio es hoy mismo.
    expect(
      NotificacionesService.proximaManana(DateTime(2026, 6, 12, 6, 30)),
      DateTime(2026, 6, 12, 7),
    );

    // Justo a las 7 (o después): pasa a mañana.
    expect(
      NotificacionesService.proximaManana(DateTime(2026, 6, 12, 7)),
      DateTime(2026, 6, 13, 7),
    );
    expect(
      NotificacionesService.proximaManana(DateTime(2026, 6, 12, 23, 59)),
      DateTime(2026, 6, 13, 7),
    );

    // Cambio de mes/año, para no confiar en el calendario.
    expect(
      NotificacionesService.proximaManana(DateTime(2026, 12, 31, 20)),
      DateTime(2027, 1, 1, 7),
    );
  });

  test('idDe es estable y distinto por cultivo', () {
    expect(
      NotificacionesService.idDe('maiz-1'),
      NotificacionesService.idDe('maiz-1'),
    );
    expect(
      NotificacionesService.idDe('maiz-1'),
      isNot(NotificacionesService.idDe('maiz-2')),
    );
    expect(
      NotificacionesService.idDe('maiz-1', base: 5000),
      greaterThanOrEqualTo(5000),
    );
  });

  test('sin permiso no avisa ni toca el sistema', () async {
    final avisos = NotificacionesService(reloj: () => DateTime(2026, 6, 12));

    // No se inicializó (en tests no hay plugin): debe responder sin lanzar.
    final enviado = await avisos.avisarAlertas(
      nombre: 'Maíz',
      alertas: const [
        Alerta(
          tipo: TipoAlerta.helada,
          titulo: 'Riesgo de helada',
          detalle: '-2 °C',
          critica: true,
        ),
      ],
    );

    expect(enviado, isFalse);
    expect(avisos.permitidas, isFalse);
  });
}
