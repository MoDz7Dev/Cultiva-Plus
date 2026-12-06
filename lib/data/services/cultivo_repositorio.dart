import 'dart:convert';

import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ─── Almacenamiento de los cultivos del usuario ───────────────────────
///
/// Contrato mínimo para poder cambiar de almacenamiento sin tocar la UI:
/// hoy `shared_preferences` (JSON), mañana puede ser SQLite o el backend.
abstract class CultivoRepositorio {
  /// Lista los cultivos guardados, del más nuevo al más viejo.
  Future<List<Cultivo>> listar();

  /// Guarda (o reemplaza por `id`) un cultivo. Devuelve `false` si falló.
  Future<bool> guardar(Cultivo cultivo);

  /// Borra un cultivo por `id`. Devuelve `false` si falló.
  Future<bool> eliminar(String id);
}

/// Implementación real: un JSON dentro de `shared_preferences`.
///
/// Se eligió `shared_preferences` (y no SQLite) porque funciona igual en
/// Android, iOS **y web**, y para un jardín de pocas decenas de plantas
/// alcanza de sobra.
class CultivoRepositorioPrefs implements CultivoRepositorio {
  static const String _clave = 'cultiva.cultivos.v1';

  @override
  Future<List<Cultivo>> listar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final crudo = prefs.getString(_clave);
      if (crudo == null || crudo.isEmpty) return const [];

      final json = jsonDecode(crudo);
      if (json is! List) return const [];

      final cultivos = json
          .whereType<Map>()
          .map((e) => Cultivo.fromJson(e.cast<String, dynamic>()))
          .toList();
      cultivos.sort((a, b) => b.fechaSiembra.compareTo(a.fechaSiembra));
      return cultivos;
    } catch (_) {
      // Datos corruptos o almacenamiento no disponible: jardín vacío, sin
      // romper la app.
      return const [];
    }
  }

  @override
  Future<bool> guardar(Cultivo cultivo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final actuales = await listar();
      final nuevos = actuales.where((c) => c.id != cultivo.id).toList()
        ..add(cultivo);
      final json = jsonEncode(nuevos.map((c) => c.toJson()).toList());
      return await prefs.setString(_clave, json);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> eliminar(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final restantes = (await listar()).where((c) => c.id != id).toList();
      final json = jsonEncode(restantes.map((c) => c.toJson()).toList());
      return await prefs.setString(_clave, json);
    } catch (_) {
      return false;
    }
  }
}

/// Implementación en memoria: la usan los tests (y sirve de respaldo).
class CultivoRepositorioMemoria implements CultivoRepositorio {
  CultivoRepositorioMemoria([List<Cultivo> inicial = const []])
    : _datos = [...inicial];

  final List<Cultivo> _datos;

  @override
  Future<List<Cultivo>> listar() async {
    final copia = [..._datos]
      ..sort((a, b) => b.fechaSiembra.compareTo(a.fechaSiembra));
    return copia;
  }

  @override
  Future<bool> guardar(Cultivo cultivo) async {
    _datos
      ..removeWhere((c) => c.id == cultivo.id)
      ..add(cultivo);
    return true;
  }

  @override
  Future<bool> eliminar(String id) async {
    _datos.removeWhere((c) => c.id == id);
    return true;
  }
}
