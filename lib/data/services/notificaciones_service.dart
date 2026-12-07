import 'package:cultiva_plus/data/services/alertas.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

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

  /// Hora a la que suena el recordatorio de riego.
  static const int horaRecordatorio = 7;

  /// Prefijo de la preferencia que guarda la fecha de cada recordatorio.
  static const String prefRecordatorio = 'recordatorio_';

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _reloj;

  bool _inicializado = false;
  bool _permiso = false;
  bool _zonasListas = false;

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
      await _prepararZonas();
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
        notificationDetails: _detalles,
      );
    } catch (error) {
      debugPrint('No se pudo mostrar la notificación: $error');
    }
  }

  /// Detalles comunes de las notificaciones (canal de alertas del cultivo).
  static const NotificationDetails _detalles = NotificationDetails(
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
  );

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

  // ── Recordatorios programados ────────────────────────────────────────

  /// Programa un aviso para una fecha concreta (ej. "regá mañana a las 7").
  ///
  /// Usa el modo *inexacto* de Android a propósito: no necesita el permiso
  /// especial de alarmas exactas y para un recordatorio de riego sobra.
  Future<bool> programarRecordatorio({
    required int id,
    required String titulo,
    required String cuerpo,
    required DateTime cuando,
    bool repetirDiario = false,
  }) async {
    if (!_permiso) return false;
    await _prepararZonas();

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: titulo,
        body: cuerpo,
        scheduledDate: tz.TZDateTime.from(cuando, tz.local),
        notificationDetails: _detalles,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: repetirDiario ? DateTimeComponents.time : null,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$prefRecordatorio$id', cuando.toIso8601String());
      return true;
    } catch (error) {
      debugPrint('No se pudo programar el recordatorio: $error');
      return false;
    }
  }

  /// Cancela un recordatorio (por ejemplo, cuando el cultivo ya se regó).
  Future<void> cancelarRecordatorio(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Sin plugin no hay nada que cancelar.
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$prefRecordatorio$id');
    } catch (_) {
      // Sin prefs tampoco pasa nada.
    }
  }

  /// Fecha del recordatorio guardado para [id], o `null` si no hay.
  Future<DateTime?> recordatorioProgramado(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texto = prefs.getString('$prefRecordatorio$id');
      if (texto == null) return null;
      return DateTime.tryParse(texto);
    } catch (_) {
      return null;
    }
  }

  /// Prepara el catálogo de zonas horarias (una sola vez).
  Future<void> _prepararZonas() async {
    if (_zonasListas) return;
    _zonasListas = true;

    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(_zonaDelDispositivo());
    } catch (error) {
      debugPrint('Zonas horarias no disponibles: $error');
    }
  }

  /// Zona del catálogo con el mismo desfase que el dispositivo.
  ///
  /// Evita añadir otro plugin nativo sólo para leer el nombre de la zona: al
  /// usuario le importa que la hora sea la suya, no el nombre de la ciudad.
  static tz.Location _zonaDelDispositivo() {
    final desfase = DateTime.now().timeZoneOffset.inMilliseconds;

    for (final zona in tz.timeZoneDatabase.locations.values) {
      if (zona.currentTimeZone.offset.inMilliseconds == desfase) return zona;
    }
    return tz.UTC;
  }

  // ── Helpers puros (testeables sin plugin) ────────────────────────────

  /// Identificador estable y corto para las notificaciones de [clave].
  ///
  /// `String.hashCode` no se garantiza igual entre ejecuciones; esto sí.
  static int idDe(String clave, {int base = 1000}) {
    var suma = 0;
    for (final unidad in clave.codeUnits) {
      suma = (suma * 31 + unidad) & 0xFFFF;
    }
    return base + suma;
  }

  /// Próxima vez que serán las [hora]: hoy si aún no pasó, si no mañana.
  static DateTime proximaManana(DateTime ahora, {int hora = horaRecordatorio}) {
    final hoy = DateTime(ahora.year, ahora.month, ahora.day, hora);
    return hoy.isAfter(ahora) ? hoy : hoy.add(const Duration(days: 1));
  }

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
