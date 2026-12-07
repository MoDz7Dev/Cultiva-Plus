import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/evento_cultivo.dart';
import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:cultiva_plus/data/services/analisis_foto.dart';
import 'package:cultiva_plus/data/services/balance_hidrico.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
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

  void _recalcular() {
    _progreso = MotorCrecimiento.calcular(cultivo: _cultivo, dias: widget.dias);
  }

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
    if (!mounted) return;
    _avisar('${_cultivo.nombreComun} regada.');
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
    );
    final alertas = Alertas.evaluar(
      hidrico: _hidrico,
      clima: widget.clima,
      dias: widget.dias,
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
          const SizedBox(height: 18),
          _parametros(),
          const SizedBox(height: 10),
          _parcela(campo),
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
          ],
        ),
      ],
    );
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
      ],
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
          clima: widget.clima,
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
