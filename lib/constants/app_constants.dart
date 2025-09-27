import 'package:flutter/material.dart';

class AppConstants {
  // App Information
  static const String appName = 'Handwriting Font Creator';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Transform your handwriting into digital fonts using AI';

  // API Configuration
  static const String defaultApiUrl = 'http://localhost:8000/api';
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration fontGenerationTimeout = Duration(minutes: 5);
  
  // Image Processing
  static const int defaultImageSize = 128;
  static const double normalizationFactor = 255.0;
  static const int imagePadding = 10;
  static const int binaryThreshold = 128;
  
  // Font Generation
  static const double minDatasetCompletion = 0.8; // 80% completion required
  static const List<String> supportedFontFormats = ['ttf', 'otf'];
  static const int maxFontSize = 10 * 1024 * 1024; // 10MB
  
  // Required Characters for Complete Font
  static const String uppercaseLetters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String lowercaseLetters = 'abcdefghijklmnopqrstuvwxyz';
  static const String numbers = '0123456789';
  static const String basicPunctuation = '.,!?;:\'"()-';
  
  static String get allRequiredCharacters => 
      uppercaseLetters + lowercaseLetters + numbers + basicPunctuation;
  
  // UI Constants
  static const double defaultPadding = 16.0;
  static const double cardBorderRadius = 12.0;
  static const double buttonBorderRadius = 8.0;
  
  // Colors
  static const Color primaryColor = Colors.indigo;
  static const Color secondaryColor = Colors.purple;
  static const Color accentColor = Colors.teal;
  static const Color errorColor = Colors.red;
  static const Color successColor = Colors.green;
  static const Color warningColor = Colors.orange;
  
  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 500);
  static const Duration longAnimation = Duration(seconds: 1);
  
  // Validation
  static const int minFontNameLength = 3;
  static const int maxFontNameLength = 50;
  static final RegExp fontNameRegex = RegExp(r'^[a-zA-Z0-9_\-\s]+$');
  
  // Storage Keys
  static const String currentDatasetKey = 'current_dataset';
  static const String savedFontsKey = 'saved_fonts';
  static const String settingsKey = 'app_settings';
  static const String apiUrlKey = 'api_url';
  
  // Error Messages
  static const String networkErrorMessage = 'Network connection error. Please check your internet connection.';
  static const String serverErrorMessage = 'Server error. Please try again later.';
  static const String invalidDataMessage = 'Invalid data format. Please try again.';
  static const String permissionDeniedMessage = 'Permission denied. Please enable required permissions in settings.';
  static const String insufficientDataMessage = 'Insufficient handwriting samples. Please collect more characters.';
  
  // Success Messages
  static const String sampleSavedMessage = 'Handwriting sample saved successfully!';
  static const String fontGeneratedMessage = 'Font generated successfully!';
  static const String fontSavedMessage = 'Font saved to device storage.';
  static const String fontSharedMessage = 'Font shared successfully!';
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppConstants.primaryColor,
        brightness: Brightness.light,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 2,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.buttonBorderRadius),
          ),
          elevation: 2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.buttonBorderRadius),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
    );
  }
  
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppConstants.primaryColor,
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 2,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.buttonBorderRadius),
          ),
          elevation: 2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.buttonBorderRadius),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
    );
  }
}