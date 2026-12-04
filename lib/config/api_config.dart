/// Configuración de acceso al backend de Cultiva+.
///
/// ── IMPORTANTE ───────────────────────────────────────────────────────
/// La app NO usa una sola URL: prueba varias y se queda con la primera que
/// responda (ver [baseUrlsCandidatas]). Así funciona tanto por **USB** como
/// por **Wi-Fi**, y no hay que tocar código cada vez que el router cambia la
/// IP de la PC (que es justo lo que pasa por DHCP).
///
///   • USB (cable + `backend/usb.ps1`) .. http://localhost:8000
///   • Wi-Fi (misma red que la PC) ...... `http://IP-de-tu-PC:8000`
///   • Emulador Android ................. http://10.0.2.2:8000
///
/// El backend SIEMPRE debe arrancarse escuchando en toda la red:
///   uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
class ApiConfig {
  const ApiConfig._();

  /// URL base principal. Se usa como referencia en los mensajes de error;
  /// para las peticiones se resuelve una de [baseUrlsCandidatas].
  static const String baseUrl = 'http://localhost:8000';

  /// URLs candidatas al backend, EN ORDEN DE PRIORIDAD.
  ///
  /// [PlantApiService] las sondea contra `/health` y usa la primera que
  /// conteste. Si cambias de red, añade aquí la IP nueva.
  static const List<String> baseUrlsCandidatas = [
    baseUrl,                      // USB: `backend/usb.ps1` (adb reverse)
    'http://192.168.1.12:8000',   // Wi-Fi: IP actual de la PC
    'http://192.168.0.10:8000',   // Wi-Fi: IP anterior (por si el router la repite)
  ];

  /// Tiempo máximo para comprobar que el backend responde.
  static const Duration timeoutSalud = Duration(seconds: 6);

  /// Tiempo máximo para sondear UNA candidata. Es más corto que
  /// [timeoutSalud] porque, si hay varias IPs muertas, no queremos esperar
  /// 6 s por cada una antes de dar el error.
  static const Duration timeoutSondeo = Duration(seconds: 3);

  /// Tiempo máximo para identificar la planta (Pl@ntNet puede tardar).
  static const Duration timeoutIdentificar = Duration(seconds: 90);

  /// Tiempo máximo para la ficha de Trefle.
  static const Duration timeoutDetalle = Duration(seconds: 30);
}
