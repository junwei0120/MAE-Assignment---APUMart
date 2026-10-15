import 'package:flutter/material.dart';


final ThemeData darkMode = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,

  

  colorScheme: const ColorScheme.dark(
    // Main dark background
    surface: Color(0xFF101820),

    // Main brand color
    primary: Color(0xFF6FA4D8),

    // Text/icons on primary
    onPrimary: Color(0xFF071A2D),

    // Secondary brand color
    secondary: Color(0xFF6FA4D8),

    // Yellow accent
    tertiary: Color(0xFFFFC533),

    // Inverse primary
    inversePrimary: Color(0xFF477DB5),

    // Fixed primary
    primaryFixed: Color(0xFFBFD7F2),

    // Bright surface
    surfaceBright: Color.fromARGB(255, 255, 255, 255),


    surfaceContainerLowest: Color(0xFF0D0D0D),
    surfaceContainerLow: Color(0xFF171717),
    surfaceContainer: Color(0xFF1E1E1E),
    surfaceContainerHigh: Color(0xFF292929),
    surfaceContainerHighest: Color(0xFF333333),

    // Text
    onSurface: Color(0xFFF5F5F5),
    onSurfaceVariant: Color(0xFFBDBDBD),
  ),

  scaffoldBackgroundColor: const Color(0xFF101820),

  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF101820),
    foregroundColor: Color(0xFFFFFFFF),
    elevation: 0,
    centerTitle: false,
  ),

  cardTheme: const CardThemeData(
    color: Color(0xFF182536),
    elevation: 0,
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF182536),

    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: Color(0xFF33475B),
      ),
    ),

    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: Color(0xFF33475B),
      ),
    ),

    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: Color(0xFF6FA4D8),
        width: 2,
      ),
    ),

    hintStyle: const TextStyle(
      color: Color(0xFF9AAABD),
    ),
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFFFC533),
      foregroundColor: const Color(0xFF073566),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  ),
);