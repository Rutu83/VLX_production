// lib/utils/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // --- COLORS ---
  // These are the primary colors used throughout your app, based on your designs.
  static const Color primaryColor =
      Color(0xFF6A5AE0); // Main purple from your UI
  static const Color secondaryColor =
      Color(0xFFFA8B57); // Accent orange from your UI
  static const Color backgroundColor = Colors.white;
  static const Color surfaceColor =
      Color(0xFFF8F8F8); // For light grey backgrounds on cards/dialogs
  static const Color textPrimaryColor =
      Color(0xFF1D1D1D); // A very dark, near-black for titles
  static const Color textSecondaryColor =
      Color(0xFF6C757D); // A softer grey for subtitles

  // --- THEME DATA ---
  // This is the main theme configuration for your entire app.
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: backgroundColor,

    // Define the default font family for the entire app.
    // Poppins is a clean, modern font that works well.
    textTheme: GoogleFonts.poppinsTextTheme(_baseTextTheme),

    // Define a ColorScheme. This is crucial for Material 3 and ensures
    // that Flutter's built-in widgets use your brand colors correctly.
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      background: backgroundColor,
      surface: surfaceColor,
      onPrimary: Colors
          .white, // Text on top of primary color (e.g., on a purple button)
      onSecondary: Colors.white, // Text on top of secondary color
      onBackground: textPrimaryColor, // Default text color on the background
      onSurface: textPrimaryColor, // Default text color on cards
      error: Colors.redAccent,
    ),

    // --- UNIVERSAL COMPONENT STYLES ---
    // Define styles for common widgets once, so you don't have to repeat them.

    appBarTheme: AppBarTheme(
      backgroundColor: backgroundColor,
      elevation: 0,
      centerTitle: true,
      iconTheme: const IconThemeData(color: textPrimaryColor),
      titleTextStyle: GoogleFonts.poppins(
        color: textPrimaryColor,
        fontSize: 18.0,
        fontWeight: FontWeight.w600, // Semibold is a good weight for titles
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        textStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      labelStyle: const TextStyle(color: textSecondaryColor),
      hintStyle: const TextStyle(color: textSecondaryColor),
    ),

    // cardTheme: CardTheme(
    //   color: Colors.white,
    //   elevation: 1,
    //   shape: RoundedRectangleBorder(
    //     borderRadius: BorderRadius.circular(16.0),
    //   ),
    //   shadowColor: Colors.black.withOpacity(0.05),
    // ),
  );

  // --- UNIVERSAL TEXT STYLES ---
  // This is where you define specific font sizes and weights for different uses.
  // Using these ensures every title, subtitle, and body text looks the same everywhere.
  static final TextTheme _baseTextTheme = TextTheme(
    // For large page titles (e.g., "Choose Your Role")
    headlineSmall: GoogleFonts.poppins(
        fontSize: 24, fontWeight: FontWeight.bold, color: textPrimaryColor),

    // For section headers or card titles (e.g., "Hi, Dipak!")
    titleLarge: GoogleFonts.poppins(
        fontSize: 20, fontWeight: FontWeight.w600, color: textPrimaryColor),

    // For standard body text.
    bodyLarge:
        GoogleFonts.poppins(fontSize: 16, color: textPrimaryColor, height: 1.5),

    // For smaller body text or subtitles (e.g., "Welcome back")
    bodyMedium: GoogleFonts.poppins(
        fontSize: 14, color: textSecondaryColor, height: 1.5),

    // For text on buttons
    labelLarge: GoogleFonts.poppins(
        fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
  );
}
