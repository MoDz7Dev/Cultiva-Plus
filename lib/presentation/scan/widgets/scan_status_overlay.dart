import 'package:flutter/material.dart';

/// Capa que cubre el preview cuando la cámara está arrancando o falló:
/// spinner mientras [loading] es `true` y, si hay [error], el mensaje con el
/// botón "Reintentar".
class ScanStatusOverlay extends StatelessWidget {
  const ScanStatusOverlay({
    super.key,
    required this.loading,
    this.error,
    required this.onRetry,
  });

  /// true mientras la cámara se está inicializando.
  final bool loading;

  /// Mensaje de error (null si no hubo fallo).
  final String? error;

  /// Vuelve a intentar abrir la cámara.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.no_photography,
                      size: 70,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      error ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
