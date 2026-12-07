import 'dart:typed_data';

/// En web no hay sistema de archivos accesible: siempre `null`.
Future<Uint8List?> leerBytesDeArchivo(String ruta) async => null;
