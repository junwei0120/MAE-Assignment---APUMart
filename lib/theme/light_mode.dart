import 'package:flutter/material.dart';

final ThemeData lightMode = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,

  colorScheme: const ColorScheme.light(
  // Main background
  surface: Color(0xFFFFFCF5),

  // Main brand color
  primary: Color(0xFF073566),
  onPrimary: Color(0xFFFFFFFF),

  // Secondary brand color
  secondary: Color(0xFF477DB5),

  // Accent
  tertiary: Color(0xFFFFB719),

  // Inverse primary
  inversePrimary: Color(0xFF6FA4D8),

  // Fixed primary
  primaryFixed: Color(0xFFBFD7F2),

  // Bright surface
  surfaceBright: Color(0xFFFFFFFF),

  // Grey / neutral colors
  surfaceContainerLowest: Color(0xFFFFFFFF), 
  surfaceContainerLow: Color(0xFFF9F9F9), //light grey
  surfaceContainer: Color(0xFFF2F2F2),    //grey
  surfaceContainerHigh: Color(0xFFEAEAEA),  
  surfaceContainerHighest: Color(0xFFE0E0E0), //dark grey

  // Text / icons
  onSurface: Color(0xFF222222),  //text dark
  onSurfaceVariant: Color(0xFF666666),  // text grey

   // Outline
  outline: Color(0xFF9E9E9E),
  outlineVariant: Color(0xFFD6D6D6),
),

  scaffoldBackgroundColor: const Color(0xFFFFFCF5),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFFFFCF5),
    foregroundColor: Color(0xFF073566),
    elevation: 0,
    centerTitle: false,
  ),

  cardTheme: const CardThemeData(
    color: Color(0xFFFFFFFF),
    elevation: 0,
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,

    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(14),
      ),
      borderSide: BorderSide(
        color: Color(0xFFE5E7EB),
      ),
    ),

    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(14),
      ),
      borderSide: BorderSide(
        color: Color(0xFFE5E7EB),
      ),
    ),

    focusedBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(14),
      ),
      borderSide: BorderSide(
        color: Color(0xFF477DB5),
        width: 2,
      ),
    ),

    hintStyle: const TextStyle(
      color: Color(0xFF718096),
    ),
  ),


  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF073566),
      foregroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
  ),
);