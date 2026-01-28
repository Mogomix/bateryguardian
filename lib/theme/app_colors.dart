import 'package:flutter/material.dart';

/// Sistema de colores centralizado
/// REGLA: Solo usar el color primario (verde) para estados positivos y acciones importantes
class AppColors {
  // COLOR PRIMARIO - Usar con intención estratégica (más vibrante)
  static const Color primary = Color(0xFF00FFA3); // Verde neón más saturado

  // BACKGROUNDS (más oscuros y profundos)
  static const Color backgroundDeep = Color(0xFF030508); // Casi negro
  static const Color backgroundMedium = Color(0xFF070B14); // Muy oscuro
  static const Color backgroundLight = Color(
    0xFF0E1525,
  ); // Oscuro con tinte azul

  // GRISES PARA JERARQUÍA (más contraste)
  static const Color textPrimary = Color(0xFFFFFFFF); // Blanco puro
  static const Color textSecondary = Color(
    0xFFB8B8B8,
  ); // Gris claro más vibrante
  static const Color textTertiary = Color(0xFF6B6B6B); // Gris medio más visible

  // ESTADOS FUNCIONALES (colores más saturados)
  static const Color success = Color(0xFF4ADE80); // Verde más vibrante
  static const Color warning = Color(0xFFFB923C); // Naranja más saturado
  static const Color danger = Color(0xFFEF4444); // Rojo más vibrante

  // OVERLAYS (ajustados para el fondo más oscuro)
  static Color overlayLight = Colors.white.withOpacity(0.04);
  static Color overlayMedium = Colors.white.withOpacity(0.08);
  static Color overlayHeavy = Colors.white.withOpacity(0.15);

  // SHADOWS (sombras más pronunciadas)
  static Color shadowPrimary = primary.withOpacity(0.4);
  static Color shadowSubtle = Colors.black.withOpacity(0.5);
  static Color shadowDeep = Colors.black.withOpacity(0.8);
}
