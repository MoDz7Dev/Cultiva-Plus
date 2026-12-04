import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

// Imagen remota del avatar (mismo patrón que info_plant.dart / plant_header.dart).
const String _avatarUrl =
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&q=80&auto=format&fit=crop';

/// Cabecera del catálogo: avatar + saludo y los botones de notificaciones y
/// clima. Antes era `_Cabecera` (junto con `_BotonCampana` / `_BotonClima`).
class FramesHeader extends StatelessWidget {
  const FramesHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipOval(
          child: Image.network(
            _avatarUrl,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 48,
              height: 48,
              color: kSurfaceColor,
              child: const Icon(Icons.person, color: kPrimaryColor),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Welcome Back👋',
                style: TextStyle(fontSize: 13, color: kSoftTextColor),
              ),
              SizedBox(height: 2),
              Text(
                'Brooklyn Simmons',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kTextColor,
                ),
              ),
            ],
          ),
        ),
        const _NotificationBell(),
        const SizedBox(width: 10),
        const _WeatherButton(),
      ],
    );
  }
}

/// Botón de notificaciones (campana con punto rojo).
class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: kLimeColor,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.notifications,
            color: kPrimaryColor,
            size: 24,
          ),
        ),
        Positioned(
          top: 2,
          right: 4,
          child: Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: const Color(0xFFE53935),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

/// Botón de clima (sol).
class _WeatherButton extends StatelessWidget {
  const _WeatherButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.wb_sunny_outlined,
        color: kPrimaryColor,
        size: 24,
      ),
    );
  }
}
