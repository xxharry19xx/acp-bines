// lib/core/theme.dart

import 'package:flutter/material.dart';

class AppColors {
  // Paleta Cerro Prieto
  static const verdeOscuro  = Color(0xFF1B5E20);
  static const verdeMedio   = Color(0xFF2E7D32);
  static const verdeAcento  = Color(0xFF4CAF50);
  static const verdeClaro   = Color(0xFFE8F5E9);
  static const verdeSutil   = Color(0xFFA5D6A7);

  // Fondos
  static const blanco       = Color(0xFFFFFFFF);
  static const grisClaro    = Color(0xFFF5F5F5);
  static const grisBorde    = Color(0xFFE0E0E0);
  static const grisMedio    = Color(0xFF757575);

  // Semánticos
  static const rojo         = Color(0xFFEF5350);
  static const rojoClaro    = Color(0xFFFFEBEE);
  static const ambar        = Color(0xFFFFC107);
  static const ambarClaro   = Color(0xFFFFF8E1);
  static const azul         = Color(0xFF1565C0);
  static const azulClaro    = Color(0xFFE3F2FD);
}

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.verdeMedio,
      primary:   AppColors.verdeMedio,
      secondary: AppColors.verdeAcento,
      surface:   AppColors.blanco,
      background: AppColors.grisClaro,
    ),

    // AppBar
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.verdeOscuro,
      foregroundColor: AppColors.blanco,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.blanco,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),

    // Botón principal
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.verdeMedio,
        foregroundColor: AppColors.blanco,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        elevation: 0,
      ),
    ),

    // Campos de texto
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.blanco,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.grisBorde, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.grisBorde, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.verdeAcento, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.grisMedio, fontSize: 14),
    ),

    // Cards
    cardTheme: CardThemeData(
      color: AppColors.blanco,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.grisBorde, width: 0.5),
      ),
      margin: const EdgeInsets.only(bottom: 10),
    ),

    scaffoldBackgroundColor: AppColors.grisClaro,
  );
}