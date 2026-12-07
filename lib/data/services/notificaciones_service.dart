import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ─── Notificaciones locales ───────────────────────────────────────────
///
/// Avisos del sistema (helada, calor, sequía, lluvia, viento) que se
/// muestran sin backend y sin internet, con el plugin del SO.
///
/// Diseño:
///  • [inicializar] es idempotente y **nunca lanza**: si el plugin no está
///    disponible (tests, escritorio sin soporte) la app sigue igual.
///  • El permiso se pide sólo cuando el usuario toca la campana
///    ([activar]) — en web y en Android 13+ el sistema exige un gesto.
///  • [avisarAlertas] no repite el mismo aviso antes de 12 h (se guarda en
///    `shared_preferences`), así no molesta cada vez que se abre el jardín.
class NotificacionesService {
  NotificacionesService({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? reloj,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _reloj = reloj ?? DateTime.now;

  /// Instancia única que usa la app.
  static final NotificacionesService instancia = NotificacionesService();

  static const String canalId = 'cultiva_alertas';

  /// Clave de preferencia: el usuario aceptó los avisos.
  static const String prefActivadas = 'notificaciones_activadas';

  /// Clave de preferencia: último aviso mostrado (`firma|milisegundos`).
  static const String prefUltimoAviso = 'notificaciones_ultimo_aviso';

  /// Tiempo mínimo entre avisos con el mismo contenido.
  static const Duration esperaEntreAvisos = Duration(hours: 12);

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _reloj;

  bool _inicializado = false;
  bool _permiso = false;

  /// ¿Se pudo preparar el plugin en esta plataforma?
  bool get disponible => _inicializado;

  /// ¿Hay permiso para mostrar notificaciones ahora mismo?
  bool get permitidas => _permiso;

  /// Prepara el plugin (idempotente). No pide permisos ni muestra nada.
  Future<void> inicializar() async {
    if (_inicializado) return;
    _inicializado = true;

    try {
      const android = AndroidInitializationSettings('ic_notificacion');
      const darwin = DarwinInitializationSettings(
        // El permiso se pide explícitamente al pulsar la campana.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: android,
          iOS: darwin,
          macOS: darwin,
        ),
      );
      _permiso = await _permisoActual();
    } catch (error) {
      // Sin plugin (tests, plataforma no soportada): la app sigue funcionando.
      debugPrint('Notificaciones no disponibles: $error');
      _permiso = false;
    }
  }

  /// Pide el permiso del sistema y, si lo dan, deja los avisos activados.
  /// Devuelve `true` cuando la app ya puede mostrar notificaciones.
  Future<bool> activar() async {
    await inicializar();

    try {
      if (kIsWeb) {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        if (web != null &&
            web.permissionStatus != WebNotificationPermission.granted) {
          _permiso = await web.requestNotificationsPermission() ?? false;
        } else {
          _permiso = web != null;
        }
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        _permiso = await android?.requestNotificationsPermission() ?? false;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        _permiso =
            await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      } else if (defaultTargetPlatform == TargetPlatform.macOS) {
        final mac = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        _permiso =
            await mac?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      } else {
        _permiso = false;
      }
    } catch (error) {
      debugPrint('No se pudo pedir permiso de notificaciones: $error');
      _permiso = false;
    }

    await _guardarActivadas(_permiso);
    return _permiso;
  }

  /// Muestra una notificación simple. Silenciosa si no hay permiso.
  Future<void> mostrar({
    required String titulo,
    required String cuerpo,
    int id = 100,
  }) async {
    if (!_permiso) return;

    try {
      await _plugin.show(
        id: id,
        title: titulo,
        body: cuerpo,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            canalId,
            'Alertas del cultivo',
            channelDescription:
                'Heladas, calor, sequía, lluvia y viento en tus cultivos',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
      );
    } catch (error) {
      debugPrint('No se pudo mostrar la notificación: $error');
    }
  }

  /// Avisa de las alertas **críticas** de un cultivo.
  ///
  /// Devuelve `true` si mostró la notificación (la UI lo usa para decir
  /// "te avisamos"). Respeta el cooldown de [esperaEntreAvisos].
  Future<bool> avisarAlertas({
    required String nombre,
    required List<Alerta> alertas,
    int id = 100,
  }) async {
    final criticas = alertas.where((alerta) => alerta.critica).toList();
    if (criticas.isEmpty || !_permiso) return false;

    final firma = '$id|${firmaDe(criticas)}';
    final prefs = await SharedPreferences.getInstance();
    final ultimo = prefs.getString(prefUltimoAviso);

    if (!tocaAvisar(firma: firma, ultimo: ultimo, ahora: _reloj())) {
      return false;
    }

    final primera = criticas.first;
    await mostrar(
      id: id,
      titulo: '${primera.titulo} · $nombre',
      cuerpo: primera.detalle,
    );
    await prefs.setString(
      prefUltimoAviso,
      '$firma|${_reloj().millisecondsSinceEpoch}',
    );
    return true;
  }

  /// Apaga los avisos (y los que ya estaban en la barra).
  Future<void> desactivar() async {
    _permiso = false;
    await _guardarActivadas(false);
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Sin plugin no hay nada que cancelar.
    }
  }

  // ── Helpers puros (testeables sin plugin) ────────────────────────────

  /// Firma estable de un grupo de alertas: qué son (sólo las críticas).
  static String firmaDe(List<Alerta> alertas) {
    final tipos =
        alertas
            .where((alerta) => alerta.critica)
            .map((alerta) => alerta.tipo.name)
            .toList()
          ..sort();
    return tipos.join('+');
  }

  /// ¿Toca mostrar el aviso? Sí si nunca se avisó, si cambió la firma o si
  /// ya pasó [espera] desde el último.
  static bool tocaAvisar({
    required String firma,
    required String? ultimo,
    required DateTime ahora,
    Duration espera = esperaEntreAvisos,
  }) {
    if (ultimo == null || ultimo.isEmpty) return true;

    final corte = ultimo.lastIndexOf('|');
    if (corte <= 0) return true;

    final firmaPrevia = ultimo.substring(0, corte);
    final cuando = int.tryParse(ultimo.substring(corte + 1));
    if (cuando == null) return true;

    final ultimaVez = DateTime.fromMillisecondsSinceEpoch(cuando);
    if (ahora.difference(ultimaVez) >= espera) return true;

    return firmaPrevia != firma;
  }

  // ── Internos ─────────────────────────────────────────────────────────

  Future<bool> _permisoActual() async {
    final prefs = await SharedPreferences.getInstance();
    final activadas = prefs.getBool(prefActivadas) ?? false;

    if (kIsWeb) {
      final web = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      return activadas &&
          web?.permissionStatus == WebNotificationPermission.granted;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? activadas;
    }

    return activadas;
  }

  Future<void> _guardarActivadas(bool valor) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefActivadas, valor);
    } catch (error) {
      debugPrint('No se pudo guardar la preferencia de avisos: $error');
    }
  }
}
