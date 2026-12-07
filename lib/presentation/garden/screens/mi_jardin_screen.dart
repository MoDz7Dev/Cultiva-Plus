import 'package:cultiva_plus/config/feature_flags.dart';
import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima_diario.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:cultiva_plus/data/services/clima_service.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/demo_seed.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/data/services/notificaciones_service.dart';
import 'package:cultiva_plus/presentation/garden/screens/cultivo_detalle_screen.dart';
import 'package:cultiva_plus/presentation/garden/widgets/cultivo_card.dart';
import 'package:cultiva_plus/presentation/scan/screens/scan_screen.dart';
import 'package:flutter/material.dart';

/// ─── Mi jardín ────────────────────────────────────────────────────────
///
/// El "seguimiento de cultivos" empieza acá: cada planta guardada muestra sus
/// días desde la siembra, la etapa fenológica y el avance del ciclo calculados
/// por [MotorCrecimiento] con el clima real de los últimos días.
class MiJardinScreen extends StatefulWidget {
  const MiJardinScreen({super.key, this.repositorio, this.climaServicio});

  /// Inyectables para tests (por defecto: prefs + Open-Meteo).
  final CultivoRepositorio? repositorio;
  final ClimaService? climaServicio;

  @override
  State<MiJardinScreen> createState() => _MiJardinScreenState();
}

class _MiJardinScreenState extends State<MiJardinScreen> {
  late final CultivoRepositorio _repo =
      widget.repositorio ?? CultivoRepositorioPrefs();

  ClimaService? _climaPropio;
  ClimaService get _clima =>
      widget.climaServicio ?? (_climaPropio ??= ClimaService());

  List<Cultivo> _cultivos = const [];
  List<ClimaDiario> _dias = const [];
  bool _cargando = true;

  /// ¿El usuario aceptó recibir avisos del sistema?
  bool _avisosActivos = false;

  @override
  void initState() {
    super.initState();
    _inicio();
  }

  /// Primero el estado de los avisos y después los datos: así el chequeo del
  /// clima en [_cargar] ya sabe si puede notificar (y no se pierde el aviso
  /// de la primera carga).
  Future<void> _inicio() async {
    await _prepararAvisos();
    await _cargar();
  }

  /// Lee (o prepara) el plugin de notificaciones y refleja el estado real.
  Future<void> _prepararAvisos() async {
    final avisos = NotificacionesService.instancia;
    await avisos.inicializar();
    if (!mounted) return;
    setState(() => _avisosActivos = avisos.permitidas);
  }

  @override
  void dispose() {
    _climaPropio?.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    if (mounted) setState(() => _cargando = true);

    final cultivos = await _repo.listar();
    // 92 días: el máximo de histórico que permite Open-Meteo en su plan free.
    final dias = await _clima.diasRecientes(dias: 92);

    if (!mounted) return;
    setState(() {
      _cultivos = cultivos;
      _dias = dias;
      _cargando = false;
    });

    // Aviso al sistema si el clima de hoy trae algo crítico (1 vez cada 12 h).
    await _avisarAlertasDelClima(dias);

    // Mantiene los recordatorios de riego al día (7:00, sólo si hace falta).
    await _programarRecordatoriosDeRiego(cultivos);
  }

  /// Deja programado un recordatorio para los cultivos sedientos y cancela el
  /// de los que ya tienen agua. Es idempotente (el mismo id se reemplaza).
  Future<void> _programarRecordatoriosDeRiego(List<Cultivo> cultivos) async {
    final avisos = NotificacionesService.instancia;
    if (!avisos.permitidas) return;

    final proxima = NotificacionesService.proximaManana(DateTime.now());

    for (final cultivo in cultivos) {
      final progreso = MotorCrecimiento.calcular(cultivo: cultivo, dias: _dias);
      final id = NotificacionesService.idDe(cultivo.id, base: 5000);

      if (!progreso.necesitaRiego) {
        await avisos.cancelarRecordatorio(id);
        continue;
      }

      await avisos.programarRecordatorio(
        id: id,
        titulo: 'Hora de regar · ${cultivo.nombreComun}',
        cuerpo:
            'El suelo está al ${progreso.porcentajeAgua} %. Regá para no '
            'frenar el crecimiento.',
        cuando: proxima,
      );
    }
  }

  /// Notifica heladas, calor extremo, lluvia fuerte o viento si hay algo
  /// crítico hoy. El cooldown lo maneja [NotificacionesService].
  Future<void> _avisarAlertasDelClima(List<ClimaDiario> dias) async {
    if (dias.isEmpty) return;

    final alertas = Alertas.evaluar(dias: dias);
    await NotificacionesService.instancia.avisarAlertas(
      nombre: 'Mi jardín',
      alertas: alertas,
    );
  }

  /// Enciende o apaga los avisos del sistema (campana de la barra superior).
  Future<void> _alternarAvisos() async {
    final avisos = NotificacionesService.instancia;

    if (avisos.permitidas) {
      await avisos.desactivar();
      if (!mounted) return;
      setState(() => _avisosActivos = false);
      _avisar('Avisos desactivados.');
      return;
    }

    final ok = await avisos.activar();
    if (!mounted) return;
    setState(() => _avisosActivos = ok);

    if (!ok) {
      _avisar('No se pudieron activar los avisos. Revisá los permisos.');
      return;
    }

    await avisos.mostrar(
      titulo: 'Avisos activados 🌱',
      cuerpo: 'Te avisamos de heladas, sequías y calor extremo.',
    );
    if (!mounted) return;
    _avisar('Listo: te avisamos cuando haya una alerta crítica.');
  }

  Future<void> _abrirEscaner() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    await _cargar();
  }

  Future<void> _eliminar(Cultivo cultivo) async {
    final ok = await _repo.eliminar(cultivo.id);
    if (!mounted) return;

    if (!ok) {
      _avisar('No se pudo quitar ${cultivo.nombreComun}.');
      return;
    }

    setState(() {
      _cultivos = _cultivos.where((c) => c.id != cultivo.id).toList();
    });
    _avisar('${cultivo.nombreComun} se quitó del jardín.');
  }

  /// Abre el detalle del cultivo (estado, parcela, historial y gráfico).
  Future<void> _abrirDetalle(Cultivo cultivo, ProgresoCultivo progreso) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CultivoDetalleScreen(
          cultivo: cultivo,
          progreso: progreso,
          dias: _dias,
          repositorio: _repo,
        ),
      ),
    );
    await _cargar();
  }

  /// Registra un riego: guarda la fecha y sube el contador.
  Future<void> _regar(Cultivo cultivo) async {
    await _repo.guardar(cultivo.conRiego(DateTime.now()));
    await _cargar();
    if (!mounted) return;
    _avisar('${cultivo.nombreComun} regada.');
  }

  /// Carga 3 cultivos de ejemplo con edades distintas.
  ///
  /// Red de seguridad para la exposición: funciona sin backend y sin internet.
  Future<void> _cargarDemo() async {
    final demo = cultivosDeDemostracion();
    for (final cultivo in demo) {
      await _repo.guardar(cultivo);
    }
    await _cargar();
    if (!mounted) return;
    _avisar('Jardín de ejemplo cargado (3 cultivos).');
  }

  /// Adelanta [dias] la fecha de siembra: el motor recalcula etapa y progreso
  /// al instante, así se ve el crecimiento sin esperar días reales.
  Future<void> _simular(Cultivo cultivo, int dias) async {
    final movido = cultivo.conFecha(
      cultivo.fechaSiembra.subtract(Duration(days: dias)),
    );
    await _repo.guardar(movido);
    await _cargar();
    if (!mounted) return;
    _avisar('Simulados +$dias días de ${cultivo.nombreComun}.');
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Mi jardín',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kTextColor,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _avisosActivos
                ? 'Desactivar avisos'
                : 'Activar avisos del sistema',
            onPressed: _alternarAvisos,
            icon: Icon(
              _avisosActivos
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_none_outlined,
              color: _avisosActivos ? kPrimaryColor : kTextColor,
            ),
          ),
          if (kModoDemo)
            IconButton(
              tooltip: 'Cargar jardín de ejemplo',
              onPressed: _cargarDemo,
              icon: const Icon(Icons.science_outlined, color: kPrimaryColor),
            ),
          IconButton(
            tooltip: 'Identificar una planta',
            onPressed: _abrirEscaner,
            icon: const Icon(Icons.add_a_photo_outlined, color: kPrimaryColor),
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: kPrimaryColor),
      );
    }
    if (_cultivos.isEmpty) return _vacio();

    return RefreshIndicator(
      onRefresh: _cargar,
      color: kPrimaryColor,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: _cultivos.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final cultivo = _cultivos[i];
          final progreso = MotorCrecimiento.calcular(
            cultivo: cultivo,
            dias: _dias,
          );

          return CultivoCard(
            cultivo: cultivo,
            progreso: progreso,
            // En listas largas apagamos el 3D: cada escena cuesta GPU.
            con3D: i < 4,
            onEliminar: () => _eliminar(cultivo),
            // En modo demo se puede adelantar el tiempo para verlo crecer.
            onSimular: kModoDemo ? () => _simular(cultivo, 30) : null,
            onRegar: () => _regar(cultivo),
            onTocar: () => _abrirDetalle(cultivo, progreso),
          );
        },
      ),
    );
  }

  Widget _vacio() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.yard_outlined, size: 54, color: kLeafColor),
            const SizedBox(height: 12),
            const Text(
              'Tu jardín está vacío',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kTextColor,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Escanea una planta y guarda el resultado para empezar a '
              'seguir su crecimiento día por día.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: kSoftTextColor,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _abrirEscaner,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Escanear una planta'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
            if (kModoDemo) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _cargarDemo,
                icon: const Icon(Icons.science_outlined, size: 16),
                label: const Text('Ver jardín de ejemplo'),
                style: TextButton.styleFrom(foregroundColor: kDarkGreenColor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
