import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF12365A);
  static const secondary = Color(0xFF1762A8);
  static const background = Color(0xFFF4F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF172438);
  static const textSecondary = Color(0xFF788494);
  static const success = Color(0xFF19866B);
  static const warning = Color(0xFFC68A35);
  static const error = Color(0xFFC84D4D);
  static const border = Color(0xFFE3E8F0);
  static const softBlue = Color(0xFFE8F0FF);
  static const gradientHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const azulOscuro = primary;
  static const azul = Color(0xFF204A78);
  static const azulMarca = secondary;
  static const fondo = background;
  static const gris = textSecondary;
  static const verde = success;
  static const naranja = warning;
  static const rojo = error;
}
