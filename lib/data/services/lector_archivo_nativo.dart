import 'dart:io' show File;
import 'dart:typed_data';

/// Lee los bytes de un archivo local. `null` si no existe o falla.
Future<Uint8List?> leerBytesDeArchivo(String ruta) async {
  try {
    final archivo = File(ruta);
    if (!await archivo.exists()) return null;
    return await archivo.readAsBytes();
  } catch (_) {
    return null;
  }
}
