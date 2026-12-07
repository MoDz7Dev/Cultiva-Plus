import 'dart:async';

import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/evento_cultivo.dart';
import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:cultiva_plus/data/services/analisis_foto.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';
import 'package:cultiva_plus/data/services/clima_simulado.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/manejo_cultivo.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/data/services/notificaciones_service.dart';
import 'package:cultiva_plus/data/services/simulacion_campo.dart';
import 'package:cultiva_plus/presentation/garden/widgets/grafico_salud.dart';
import 'package:cultiva_plus/presentation/garden/widgets/parcela_view.dart';
import 'package:flutter/material.dart';

/// ─── Detalle de un cultivo ────────────────────────────────────────────
///
/// Reúne todo el seguimiento en una pantalla:
///   • estado actual (días, etapa, agua, salud),
///   • alertas agronómicas (helada, calor, sequía, lluvia, viento),
///   • **parcela de campo** en 3D con rendimiento estimado,
///   • historial de eventos y gráfico de salud.
class CultivoDetalleScreen extends StatefulWidget {
  const CultivoDetalleScreen({
    super.key,
    required this.cultivo,
    required this.progreso,
    this.dias = const [],
    this.clima,
    this.repositorio,
  });

  final Cultivo cultivo;
  final ProgresoCultivo progreso;
  final List<ClimaDiario> dias;
  final Clima? clima;
  final CultivoRepositorio? repositorio;

  @override
  State<CultivoDetalleScreen> createState() => _CultivoDetalleScreenState();
}

class _CultivoDetalleScreenState extends State<CultivoDetalleScreen> {
  late Cultivo _cultivo = widget.cultivo;
  late ProgresoCultivo _progreso = widget.progreso;
  late final CultivoRepositorio _repo =
      widget.repositorio ?? CultivoRepositorioPrefs();

  bool _midiendo = false;

  /// Parámetros de la parcela (se pueden ajustar en vivo).
  int _filas = 3;
  int _columnas = 3;
  double _distanciaM = 0.45;
  double _surcoM = 0.75;

  /// Clima simulado: escenario, noche, temperatura y viento.
  CondicionClima? _escenario;
  bool _forzarNoche = false;
  double? _temperaturaDemo;
  double? _vientoDemo;

  /// Método de riego con el que se maneja la parcela.
  MetodoRiego _riego = MetodoRiego.goteo;

  /// Fecha del recordatorio de riego programado (null si no hay).
  DateTime? _recordatorio;

  /// Fecha de siembra original, para poder volver al "hoy real".
  late final DateTime _siembraReal = widget.cultivo.fechaSiembra;

  /// Reloj automático: 0 = detenido; 1/7/30 = días que suma por tick.
  int _velocidad = 0;
  Timer? _reloj;
  bool _avanzando = false;

  /// Id estable de las notificaciones de este cultivo.
  int get _idRecordatorio =>
      NotificacionesService.idDe(_cultivo.id, base: 5000);

  @override
  void initState() {
    super.initState();
    _leerRecordatorio();
  }

  /// Recupera el recordatorio guardado (el plugin ya lo tiene en el sistema).
  Future<void> _leerRecordatorio() async {
    final fecha = await NotificacionesService.instancia.recordatorioProgramado(
      _idRecordatorio,
    );
    if (!mounted) return;
    setState(() => _recordatorio = fecha);
  }

  @override
  void dispose() {
    // El reloj no puede quedar vivo si se sale de la ficha.
    _reloj?.cancel();
    super.dispose();
  }

  /// Clima que se usa para la escena y las alertas.
  Clima? get _climaEfectivo {
    final base = widget.clima;
    final hayAjustes =
        _escenario != null ||
        _forzarNoche ||
        _temperaturaDemo != null ||
        _vientoDemo != null;
    if (!hayAjustes) return base;

    return Clima(
      condicion: _escenario ?? base?.condicion ?? CondicionClima.despejado,
      temperaturaC: _temperaturaDemo ?? base?.temperaturaC ?? 22,
      vientoKmh:
          _vientoDemo ??
          (_escenario == CondicionClima.tormenta ? 38 : (base?.vientoKmh ?? 8)),
      humedad: _humedadSimulada,
      esDeNoche: _forzarNoche,
      lugar: base?.lugar,
    );
  }

  /// Condición que se está simulando: la elegida o, si no hay, el clima real.
  CondicionClima get _condicionActual =>
      _escenario ?? _climaEfectivo?.condicion ?? CondicionClima.despejado;

  /// Humedad estimada según la condición (lluvia = más húmedo, nieve = 80 %).
  double get _humedadSimulada => switch (_condicionActual) {
    CondicionClima.lluvia || CondicionClima.llovizna => 85,
    CondicionClima.tormenta => 92,
    CondicionClima.niebla => 88,
    CondicionClima.nieve => 80,
    CondicionClima.despejado => 45,
    _ => 65,
  };

  /// Temperatura de hoy: la del slider o la del clima real.
  double get _temperaturaActual {
    final base = widget.dias.isNotEmpty ? widget.dias.last.mediaC : 22.0;
    return _temperaturaDemo ?? base;
  }

  /// Histórico + el escenario elegido.
  ///
  /// El escenario reemplaza los **últimos 3 días** (hoy incluido) con cifras
  /// coherentes de ET0 y aporte de agua, así el agua del suelo, el estrés y
  /// las alertas reaccionan de verdad al cambiar el clima.
  List<ClimaDiario> get _diasSimulados {
    // Sin ajustes manuales, el histórico se usa tal cual (datos reales).
    if (_escenario == null && _temperaturaDemo == null) return widget.dias;

    return ClimaSimulado.conEscenario(
      historico: widget.dias,
      condicion: _condicionActual,
      temperaturaC: _temperaturaActual,
    );
  }

  /// Riesgo de plaga según la humedad y la temperatura simuladas.
  RiesgoPlaga? get _plaga => RiesgoPlaga.evaluar(
    humedad: _humedadSimulada,
    temperaturaC: _temperaturaActual,
    etapa: _progreso.progreso,
  );

  void _recalcular() {
    _progreso = MotorCrecimiento.calcular(
      cultivo: _cultivo,
      dias: _diasSimulados,
      eficienciaRiego: _riego.eficiencia,
    );
  }

  /// Recalcula tras tocar el clima o los parámetros de manejo.

  Future<void> _guardar() async {
    await _repo.guardar(_cultivo);
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _regar() async {
    setState(() {
      _cultivo = _cultivo.conRiego(DateTime.now());
      _recalcular();
    });
    await _guardar();

    // Ya está regada: el recordatorio de riego deja de tener sentido.
    if (_recordatorio != null) {
      await NotificacionesService.instancia.cancelarRecordatorio(
        _idRecordatorio,
      );
      if (mounted) setState(() => _recordatorio = null);
    }

    if (!mounted) return;
    _avisar('${_cultivo.nombreComun} regada.');
  }

  /// Programa (o quita) el recordatorio de riego: próxima 7 de la mañana.
  Future<void> _alternarRecordatorio() async {
    final avisos = NotificacionesService.instancia;

    if (_recordatorio != null) {
      await avisos.cancelarRecordatorio(_idRecordatorio);
      if (!mounted) return;
      setState(() => _recordatorio = null);
      _avisar('Recordatorio de riego cancelado.');
      return;
    }

    if (!avisos.permitidas) {
      final ok = await avisos.activar();
      if (!mounted) return;
      if (!ok) {
        _avisar('No se pudieron activar los avisos. Revisá los permisos.');
        return;
      }
    }

    final cuando = NotificacionesService.proximaManana(DateTime.now());
    final programado = await avisos.programarRecordatorio(
      id: _idRecordatorio,
      titulo: 'Hora de regar · ${_cultivo.nombreComun}',
      cuerpo:
          'El suelo está al ${_progreso.porcentajeAgua} %. Revisá y regá si '
          'hace falta.',
      cuando: cuando,
    );
    if (!mounted) return;

    if (!programado) {
      _avisar('No se pudo programar el recordatorio.');
      return;
    }

    setState(() => _recordatorio = cuando);
    _avisar(
      'Te recuerdo regar ${_diaCorto(cuando)} a las '
      '${NotificacionesService.horaRecordatorio}:00.',
    );
  }

  /// "hoy" / "mañana" / "12/6" para los mensajes del recordatorio.
  String _diaCorto(DateTime fecha) {
    final ahora = DateTime.now();
    final dias = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
    ).difference(DateTime(ahora.year, ahora.month, ahora.day)).inDays;

    if (dias == 0) return 'hoy';
    if (dias == 1) return 'mañana';
    return 'el ${fecha.day}/${fecha.month}';
  }

  // ── Tiempo simulado (saltos de días + reloj) ─────────────────────────

  /// Adelanta [dias] la fecha de siembra: el motor (GDD), el agua, la parcela
  /// y el 3D se recalculan al instante.
  Future<void> _adelantar(int dias) async {
    if (dias <= 0) return;

    setState(() {
      _cultivo = _cultivo.conFecha(
        _cultivo.fechaSiembra.subtract(Duration(days: dias)),
      );
      _recalcular();
    });
    await _guardar();
  }

  /// Deshace la simulación: vuelve a la fecha de siembra real.
  Future<void> _volverAHoy() async {
    _detenerReloj();
    if (_cultivo.fechaSiembra == _siembraReal) return;

    setState(() {
      _cultivo = _cultivo.conFecha(_siembraReal);
      _recalcular();
    });
    await _guardar();
    if (!mounted) return;
    _avisar('Volvimos a la fecha real: día ${_progreso.dias}.');
  }

  /// Enciende el reloj automático (x1/x7/x30 días por segundo) o lo apaga si
  /// se toca la misma velocidad.
  void _cambiarVelocidad(int velocidad) {
    _reloj?.cancel();
    _reloj = null;

    if (_velocidad == velocidad) {
      setState(() => _velocidad = 0);
      return;
    }

    setState(() => _velocidad = velocidad);

    _reloj = Timer.periodic(const Duration(milliseconds: 900), (_) async {
      if (!mounted || _avanzando) return;

      _avanzando = true;
      try {
        if (_progreso.progreso >= 1) {
          _detenerReloj(aviso: true);
          return;
        }

        await _adelantar(velocidad);
        if (!mounted) return;
        if (_progreso.progreso >= 1) _detenerReloj(aviso: true);
      } finally {
        _avanzando = false;
      }
    });
  }

  void _detenerReloj({bool aviso = false}) {
    _reloj?.cancel();
    _reloj = null;
    if (!mounted) return;

    setState(() => _velocidad = 0);
    if (aviso) _avisar('Ciclo completo: el cultivo llegó a la madurez.');
  }

  /// Alertas agronómicas del cultivo tal como se ven ahora mismo.
  List<Alerta> get _alertasActuales => Alertas.evaluar(
    hidrico: _hidrico,
    clima: _climaEfectivo,
    dias: _diasSimulados,
  );

  /// Activa los avisos del sistema y manda una notificación con las alertas
  /// críticas del cultivo (o explica por qué no hay nada que avisar).
  Future<void> _avisarAlertas() async {
    final avisos = NotificacionesService.instancia;
    final alertas = _alertasActuales;

    if (!avisos.permitidas) {
      final ok = await avisos.activar();
      if (!mounted) return;
      if (!ok) {
        _avisar('No se pudieron activar los avisos. Revisá los permisos.');
        return;
      }
    }

    final enviado = await avisos.avisarAlertas(
      nombre: _cultivo.nombreComun,
      alertas: alertas,
      id: 200,
    );
    if (!mounted) return;

    if (enviado) {
      _avisar('Te avisamos por notificación.');
    } else if (alertas.every((alerta) => !alerta.critica)) {
      _avisar('Sin alertas críticas: el cultivo está al día.');
    } else {
      _avisar('Ya te avisamos de esto hace poco.');
    }
  }

  /// Vuelve a medir la salud sobre la foto guardada y la suma al historial.
  Future<void> _medirSalud() async {
    final foto = _cultivo.fotoPath;
    if (foto == null || foto.isEmpty) {
      _avisar('Este cultivo no tiene foto guardada.');
      return;
    }

    setState(() => _midiendo = true);
    final resultado = await AnalizadorVegetacion.analizarArchivo(foto);

    if (!mounted) return;
    setState(() => _midiendo = false);

    if (resultado == null) {
      _avisar('No se pudo analizar la foto (¿sigue en el teléfono?).');
      return;
    }

    setState(() {
      _cultivo = _cultivo.conEvento(
        EventoCultivo(
          tipo: TipoEvento.medicion,
          fecha: DateTime.now(),
          valor: resultado.salud.toDouble(),
        ),
        vegetacionNueva: resultado,
      );
      _recalcular();
    });
    await _guardar();
    if (!mounted) return;
    _avisar('Salud medida: ${resultado.salud}/100.');
  }

  EstadoHidrico get _hidrico => EstadoHidrico(
    aguaSuelo: _progreso.aguaSuelo,
    estres: _progreso.estresHidrico,
    milimetros: _progreso.aguaSuelo * BalanceHidrico.capacidadMm,
  );

  @override
  Widget build(BuildContext context) {
    final campo = SimulacionCampo.calcular(
      cultivo: _cultivo,
      progreso: _progreso,
      filas: _filas,
      columnas: _columnas,
      distanciaM: _distanciaM,
      surcoM: _surcoM,
      riego: _riego,
      nutrientes: _cultivo.nutrientes,
      plaga: _plaga,
    );

    // Comparación: cómo rendiría el mismo cultivo sin ningún riego.
    final cultivoSeco = _cultivo.sinRiegos();
    final progresoSeco = MotorCrecimiento.calcular(
      cultivo: cultivoSeco,
      dias: _diasSimulados,
      eficienciaRiego: _riego.eficiencia,
    );
    final campoSinRiego = SimulacionCampo.calcular(
      cultivo: cultivoSeco,
      progreso: progresoSeco,
      filas: _filas,
      columnas: _columnas,
      distanciaM: _distanciaM,
      surcoM: _surcoM,
      riego: _riego,
      nutrientes: _cultivo.nutrientes,
      plaga: _plaga,
    );

    final alertas = Alertas.evaluar(
      hidrico: _hidrico,
      clima: _climaEfectivo,
      dias: _diasSimulados,
    );
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          _cultivo.nombreComun,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: kTextColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Avisarme de alertas críticas',
            onPressed: _avisarAlertas,
            icon: const Icon(
              Icons.notifications_none_outlined,
              color: kPrimaryColor,
            ),
          ),
          IconButton(
            tooltip: 'Regar',
            onPressed: _regar,
            icon: const Icon(Icons.water_drop_outlined, color: kPrimaryColor),
          ),
          IconButton(
            tooltip: 'Medir salud',
            onPressed: _midiendo ? null : _medirSalud,
            icon: _midiendo
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kPrimaryColor,
                    ),
                  )
                : const Icon(Icons.eco_outlined, color: kPrimaryColor),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 16 + bottom),
        children: [
          _cabecera(),
          if (alertas.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._alertas(alertas),
          ],
          const SizedBox(height: 14),
          _estado(),
          const SizedBox(height: 14),
          _tiempo(),
          const SizedBox(height: 18),
          _climaSimulado(),
          const SizedBox(height: 14),
          _parametros(),
          const SizedBox(height: 10),
          _parcela(campo),
          const SizedBox(height: 10),
          _comparacion(campo, campoSinRiego),
          const SizedBox(height: 18),
          _salud(),
          const SizedBox(height: 18),
          _historial(),
        ],
      ),
    );
  }

  Widget _cabecera() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _cultivo.nombreCientifico,
          style: const TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: kPrimaryColor,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chip(
              Icons.calendar_month_outlined,
              _progreso.dias == 0 ? 'Hoy' : 'Día ${_progreso.dias}',
            ),
            _chip(Icons.timelapse_rounded, _cultivo.spec.etiquetaFase),
            _chip(Icons.percent_rounded, '${_progreso.porcentaje} % del ciclo'),
            if (_cultivo.riegos > 0)
              _chip(Icons.water_drop_rounded, '${_cultivo.riegos} riegos'),
            _chip(Icons.event_available_rounded, _cosecha),
          ],
        ),
      ],
    );
  }

  /// Fecha estimada de cosecha a partir de los días que faltan.
  String get _cosecha {
    final dias = _progreso.diasRestantes;
    if (dias == null) return 'Ciclo completo';
    final fecha = DateTime.now().add(Duration(days: dias));
    return 'Cosecha ~${fecha.day}/${fecha.month}';
  }

  Widget _chip(IconData icono, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 13, color: kPrimaryColor),
          const SizedBox(width: 5),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: kTextColor,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _alertas(List<Alerta> alertas) {
    return [
      for (final alerta in alertas.take(3))
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: alerta.critica
                ? kErrorColor.withValues(alpha: 0.12)
                : kSoftGreenSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: alerta.critica ? kErrorColor : kLeafColor,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _iconoAlerta(alerta.tipo),
                size: 18,
                color: alerta.critica ? kErrorColor : kDarkGreenColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alerta.titulo,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: alerta.critica ? kErrorColor : kDarkGreenColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alerta.detalle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: kTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  IconData _iconoAlerta(TipoAlerta tipo) => switch (tipo) {
    TipoAlerta.helada => Icons.ac_unit_rounded,
    TipoAlerta.calor => Icons.wb_sunny_rounded,
    TipoAlerta.sequia => Icons.water_drop_outlined,
    TipoAlerta.lluvia => Icons.umbrella_rounded,
    TipoAlerta.viento => Icons.air_rounded,
  };
  Widget _estado() {
    final salud = _cultivo.vegetacion?.salud;

    return Column(
      children: [
        _barra(
          'Ciclo',
          _progreso.progreso,
          '${_progreso.etiquetaEtapa} · ${_progreso.porcentaje} %',
          kPrimaryColor,
        ),
        const SizedBox(height: 10),
        _barra(
          'Agua en el suelo',
          _progreso.aguaSuelo,
          '${_progreso.porcentajeAgua} %${_progreso.necesitaRiego ? ' · necesita riego' : ''}',
          _progreso.necesitaRiego ? kErrorColor : Colors.blue,
        ),
        if (salud != null) ...[
          const SizedBox(height: 10),
          _barra(
            'Salud por foto',
            salud / 100,
            '$salud/100 · ${_cultivo.vegetacion!.diagnostico}',
            salud >= 70
                ? kPrimaryColor
                : (salud >= 45 ? kAmberColor : kErrorColor),
          ),
        ],
        const SizedBox(height: 12),
        _filaRecordatorio(),
      ],
    );
  }

  /// Recordatorio de riego: se programa para la próxima 7 de la mañana y
  /// desaparece solo cuando el cultivo se riega.
  Widget _filaRecordatorio() {
    final activo = _recordatorio;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _alternarRecordatorio,
        icon: Icon(
          activo == null ? Icons.alarm_add_outlined : Icons.alarm_on_outlined,
          size: 18,
          color: kPrimaryColor,
        ),
        label: Text(
          activo == null
              ? 'Recordarme regar'
              : 'Aviso ${_diaCorto(activo)} a las '
                    '${NotificacionesService.horaRecordatorio}:00 · quitar',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }

  /// Panel de tiempo: saltos de días y reloj automático.
  ///
  /// Mueve la fecha de siembra, así que el motor de GDD, el agua del suelo, la
  /// parcela y el 3D se recalculan en vivo: el cultivo "crece" en segundos.
  Widget _tiempo() {
    final dia = _progreso.dias;
    final restantes = _progreso.diasRestantes;

    final String detalle;
    if (_progreso.progreso >= 1) {
      detalle = 'Ciclo completo · día $dia';
    } else if (restantes == null) {
      detalle = 'Día $dia · sembrado hoy';
    } else {
      detalle = 'Día $dia · faltan ~$restantes';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 15,
                color: kPrimaryColor,
              ),
              const SizedBox(width: 6),
              const Text(
                'Tiempo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  detalle,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: kSoftTextColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final dias in const [1, 7, 30])
                _chipTiempo('+$dias d', () => _adelantar(dias)),
              _chipTiempo('Hoy', _volverAHoy, icono: Icons.restore),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Reloj',
                style: TextStyle(fontSize: 10.5, color: kSoftTextColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final velocidad in const [1, 7, 30])
                      _chipReloj(velocidad),
                  ],
                ),
              ),
            ],
          ),
          if (_velocidad > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Corriendo a x$_velocidad días por segundo…',
                style: const TextStyle(fontSize: 10, color: kPrimaryColor),
              ),
            ),
        ],
      ),
    );
  }

  /// Botón tipo chip para los saltos de días.
  Widget _chipTiempo(String etiqueta, VoidCallback alTocar, {IconData? icono}) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: kSurfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 12, color: kPrimaryColor),
              const SizedBox(width: 4),
            ],
            Text(
              etiqueta,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: kTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Chip de velocidad del reloj: play al tocar, pausa si está activo.
  Widget _chipReloj(int velocidad) {
    final activo = _velocidad == velocidad;
    final color = activo ? Colors.white : kSoftTextColor;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _cambiarVelocidad(velocidad),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: activo ? kPrimaryColor : kSurfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              activo ? Icons.pause : Icons.play_arrow,
              size: 12,
              color: color,
            ),
            Text(
              'x$velocidad',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barra(String titulo, double valor, String detalle, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
            ),
            Flexible(
              child: Text(
                detalle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: kSoftTextColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: valor.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: kSurfaceColor,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  /// Parámetros ajustables de la parcela: hileras, plantas y distancias.
  Widget _parametros() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.tune_rounded, size: 15, color: kPrimaryColor),
              SizedBox(width: 6),
              Text(
                'Parámetros de la parcela',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
            ],
          ),
          _filaChips(
            'Plantas por hilera',
            _columnas,
            (v) => setState(() => _columnas = v),
          ),
          _filaChips('Hileras', _filas, (v) => setState(() => _filas = v)),
          _sliderParametro(
            'Entre plantas',
            _distanciaM,
            0.20,
            1.20,
            '${(_distanciaM * 100).round()} cm',
            (v) => setState(() => _distanciaM = v),
          ),
          _sliderParametro(
            'Entre surcos',
            _surcoM,
            0.40,
            1.60,
            '${(_surcoM * 100).round()} cm',
            (v) => setState(() => _surcoM = v),
          ),
          // Método de riego: cambia cuánta agua aprovecha la planta.
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                const SizedBox(
                  width: 126,
                  child: Text(
                    'Método de riego',
                    style: TextStyle(fontSize: 11, color: kSoftTextColor),
                  ),
                ),
                for (final metodo in MetodoRiego.values)
                  InkWell(
                    onTap: () => setState(() {
                      _riego = metodo;
                      _recalcular();
                    }),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _riego == metodo ? kPrimaryColor : kSurfaceColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${metodo.etiqueta} ${(metodo.eficiencia * 100).round()}%',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _riego == metodo
                              ? Colors.white
                              : kSoftTextColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Nutrientes + abonar.
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Nutrientes ${(_cultivo.nutrientes * 100).round()} %',
                    style: const TextStyle(fontSize: 11, color: kSoftTextColor),
                  ),
                ),
                TextButton.icon(
                  onPressed: _abonar,
                  icon: const Icon(Icons.agriculture_outlined, size: 14),
                  label: const Text('Abonar', style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    foregroundColor: kPrimaryColor,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaChips(String titulo, int valor, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          SizedBox(
            width: 126,
            child: Text(
              titulo,
              style: const TextStyle(fontSize: 11, color: kSoftTextColor),
            ),
          ),
          for (final numero in const [2, 3, 4, 5])
            InkWell(
              onTap: () => onChanged(numero),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: valor == numero ? kPrimaryColor : kSurfaceColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$numero',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: valor == numero ? Colors.white : kSoftTextColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sliderParametro(
    String titulo,
    double valor,
    double min,
    double max,
    String etiqueta,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(fontSize: 11, color: kSoftTextColor),
          ),
        ),
        SizedBox(
          width: 104,
          child: Slider(
            value: valor.clamp(min, max),
            min: min,
            max: max,
            activeColor: kPrimaryColor,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            etiqueta,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: kPrimaryColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _parcela(ResultadoCampo campo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.landscape_outlined, size: 16, color: kPrimaryColor),
            SizedBox(width: 6),
            Text(
              'Parcela de campo (simulación)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ParcelaView(
          spec: _cultivo.spec,
          plantas: campo.plantas,
          clima: _climaEfectivo,
          alto: 300,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _metrica('Plantas', '${campo.totalPlantas}')),
                  Expanded(
                    child: _metrica(
                      'Densidad',
                      '${campo.plantasPorHectarea.round()} /ha',
                    ),
                  ),
                  Expanded(
                    child: _metrica('Rendimiento', _kg(campo.rendimientoKg)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.agriculture_outlined,
                    size: 15,
                    color: kDarkGreenColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Equivale a ${_toneladas(campo.rendimientoTonHa)} '
                      't/ha con esta etapa y salud.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: kDarkGreenColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metrica(String titulo, String valor) {
    return Column(
      children: [
        Text(
          valor,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: kPrimaryColor,
          ),
        ),
        Text(
          titulo,
          style: const TextStyle(fontSize: 10, color: kSoftTextColor),
        ),
      ],
    );
  }

  Widget _salud() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.show_chart_rounded, size: 16, color: kPrimaryColor),
            SizedBox(width: 6),
            Text(
              'Salud en el tiempo',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: GraficoSalud(puntos: _cultivo.serieSalud),
        ),
      ],
    );
  }

  Widget _historial() {
    final eventos = _cultivo.eventos.reversed.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.history_rounded, size: 16, color: kPrimaryColor),
            SizedBox(width: 6),
            Text(
              'Historial',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kTextColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (eventos.isEmpty)
          const Text(
            'Sin eventos todavía. Regá o medí la salud para empezar el historial.',
            style: TextStyle(fontSize: 11.5, color: kSoftTextColor),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (var i = 0; i < eventos.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: kSurfaceColor),
                  ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: Icon(
                      _iconoEvento(eventos[i].tipo),
                      size: 18,
                      color: kPrimaryColor,
                    ),
                    title: Text(
                      eventos[i].etiqueta,
                      style: const TextStyle(fontSize: 12.5, color: kTextColor),
                    ),
                    trailing: Text(
                      _fecha(eventos[i].fecha),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: kSoftTextColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  IconData _iconoEvento(TipoEvento tipo) => switch (tipo) {
    TipoEvento.riego => Icons.water_drop_outlined,
    TipoEvento.medicion => Icons.eco_outlined,
    TipoEvento.nota => Icons.sticky_note_2_outlined,
  };

  /// Panel de clima simulado: escenario, temperatura y viento.
  ///
  /// Mover esto mueve el agua del suelo, el crecimiento y las alertas.
  Widget _climaSimulado() {
    final temperatura = _temperaturaActual.clamp(-5.0, 45.0);
    final viento = (_vientoDemo ?? _climaEfectivo?.vientoKmh ?? 8).clamp(
      0.0,
      60.0,
    );

    final opciones = <(String, CondicionClima?, bool)>[
      ('Real', null, false),
      ('Sol', CondicionClima.despejado, false),
      ('Lluvia', CondicionClima.lluvia, false),
      ('Tormenta', CondicionClima.tormenta, false),
      ('Nieve', CondicionClima.nieve, false),
      ('Noche', CondicionClima.despejado, true),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_outlined, size: 15, color: kPrimaryColor),
              SizedBox(width: 6),
              Text(
                'Clima simulado',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (etiqueta, condicion, noche) in opciones)
                _chipClima(etiqueta, condicion, noche),
            ],
          ),
          const SizedBox(height: 6),
          _notaDelEscenario(),
          _sliderParametro(
            'Temperatura',
            temperatura.toDouble(),
            -5,
            45,
            '${temperatura.round()} °C',
            (v) => setState(() {
              _temperaturaDemo = v;
              _recalcular();
            }),
          ),
          _sliderParametro(
            'Viento',
            viento.toDouble(),
            0,
            60,
            '${viento.round()} km/h',
            (v) => setState(() => _vientoDemo = v),
          ),
        ],
      ),
    );
  }

  /// Explica qué le hace el escenario al agua del suelo: con un solo día de
  /// simulación el cambio se perdía y parecía que el número no se movía.
  Widget _notaDelEscenario() {
    final condicion = _condicionActual;
    final et0 = ClimaSimulado.et0De(condicion, _temperaturaActual);
    final aporte = ClimaSimulado.aporteDeAgua(condicion);
    final dias = ClimaSimulado.diasDeEscenario;

    final texto = aporte > 0
        ? 'Últimos $dias días con este clima: +${aporte.round()} mm y ET0 '
              '${et0.toStringAsFixed(1)} mm/día.'
        : 'Últimos $dias días con este clima: ET0 ${et0.toStringAsFixed(1)} '
              'mm/día y nada de lluvia.';

    return Row(
      children: [
        const Icon(Icons.water_drop_outlined, size: 11, color: kSoftTextColor),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(fontSize: 9.5, color: kSoftTextColor),
          ),
        ),
      ],
    );
  }

  Widget _chipClima(String etiqueta, CondicionClima? condicion, bool noche) {
    final activo = _escenario == condicion && _forzarNoche == noche;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() {
        _escenario = condicion;
        _forzarNoche = noche;

        // La nieve sólo tiene sentido con frío: llevamos el termómetro a 0 °C
        // (y el día simulado fuerza bajo cero, así salta la alerta de helada).
        if (condicion == CondicionClima.nieve) {
          _temperaturaDemo = 0;
        }

        _recalcular();
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: activo ? kPrimaryColor : kSurfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          etiqueta,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: activo ? Colors.white : kSoftTextColor,
          ),
        ),
      ),
    );
  }

  /// Comparación del rendimiento con riego vs sin riego.
  Widget _comparacion(ResultadoCampo conRiego, ResultadoCampo sinRiego) {
    final diferencia = sinRiego.rendimientoKg <= 0
        ? 0.0
        : (conRiego.rendimientoKg / sinRiego.rendimientoKg - 1) * 100;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.compare_arrows_rounded,
                size: 15,
                color: kPrimaryColor,
              ),
              SizedBox(width: 6),
              Text(
                'Con riego vs sin riego',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _metrica('Con riego', _kg(conRiego.rendimientoKg)),
              ),
              Expanded(
                child: _metrica('Sin riego', _kg(sinRiego.rendimientoKg)),
              ),
              Expanded(
                child: _metrica(
                  'Diferencia',
                  '${diferencia >= 0 ? '+' : ''}${diferencia.toStringAsFixed(0)} %',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Aplica abono: sube nutrientes y deja el evento en el historial.
  Future<void> _abonar() async {
    setState(() {
      _cultivo = _cultivo.conAbono(DateTime.now());
      _recalcular();
    });
    await _guardar();
    if (!mounted) return;
    _avisar(
      'Abono aplicado. Nutrientes: ${(_cultivo.nutrientes * 100).round()} %.',
    );
  }

  /// kg con decimales según el tamaño (así no se lee "0.0 kg").
  String _kg(double kg) {
    if (kg >= 100) return '${kg.toStringAsFixed(0)} kg';
    if (kg >= 10) return '${kg.toStringAsFixed(1)} kg';
    return '${kg.toStringAsFixed(2)} kg';
  }

  /// t/ha con 3 decimales cuando el valor es chico.
  String _toneladas(double toneladas) => toneladas >= 0.1
      ? toneladas.toStringAsFixed(2)
      : toneladas.toStringAsFixed(3);

  String _fecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$dia/$mes $hora:$minuto';
  }
}
