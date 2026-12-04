import 'package:flutter/material.dart';

/// ─── Paleta única de Cultiva+ ─────────────────────────────────────────
///
/// Un solo lugar para los colores que antes estaban repetidos (con distintos
/// nombres) dentro de `plant_frames_screen.dart`, `plant_result_screen.dart`
/// y los diálogos del escáner.
///
/// Regla: **ninguna pantalla declara sus propios colores**; si falta uno, se
/// agrega aquí con un nombre semántico (no `_kVerde1`, `_kVerde2`...).

/// Fondo general de la app (blanco verdoso).
const Color kBackgroundColor = Color(0xFFebf2f2);

/// Verde de marca: botones principales, acentos y enlaces.
const Color kPrimaryColor = Color(0xFF21955D);

/// Verde oscuro: títulos de diálogos y textos destacados.
const Color kDarkGreenColor = Color(0xFF1B5E37);

/// Texto principal (casi negro).
const Color kTextColor = Color(0xFF1E1E1E);

/// Texto secundario, labels y atribuciones.
const Color kSoftTextColor = Color(0xFF8A8A8A);

/// Superficie suave: círculos, placeholders y tarjetas de datos.
const Color kSurfaceColor = Color(0xFFF0F5F0);

/// Superficie de la tarjeta "hero" (destacada).
const Color kHeroSurfaceColor = Color(0xFFE4EDE4);

/// Verde lima: campana de notificaciones.
const Color kLimeColor = Color(0xFFB4E051);

/// Verde hoja: insignias y acentos suaves.
const Color kLeafColor = Color(0xFF7CC47C);

/// Verde muy pálido: fondo de imagen por defecto y degradado de cabecera.
const Color kPaleGreenColor = Color(0xFFDCEDC8);

/// Verde muy claro: fondo de los iconos de diálogo.
const Color kSoftGreenSurface = Color(0xFFE8F5EE);

/// Ámbar: coincidencia media del escaneo.
const Color kAmberColor = Color(0xFFE0A008);

/// Rojo: coincidencia baja y punto de notificaciones.
const Color kErrorColor = Color(0xFFD34B4B);
