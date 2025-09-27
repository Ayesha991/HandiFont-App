class AppConstants {
  // API Configuration
  static const String defaultApiBaseUrl = 'http://localhost:8000/api';
  static const int apiTimeout = 30000; // 30 seconds
  static const int fontGenerationTimeout = 300000; // 5 minutes

  // Image Processing
  static const int defaultImageSize = 128;
  static const double imageNormalizationFactor = 255.0;
  static const int imagePadding = 10;
  static const int binaryThreshold = 128;

  // Font Generation
  static const List<String> supportedFontFormats = ['ttf', 'otf'];
  static const String defaultFontFormat = 'ttf';
  static const double minimumDatasetCompletion = 0.8; // 80%

  // Required Characters for Font Generation
  static const String uppercaseLetters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String lowercaseLetters = 'abcdefghijklmnopqrstuvwxyz';
  static const String numbers = '0123456789';
  static const String basicPunctuation = '.,:;!?\'"()-';
  
  static const String allRequiredCharacters = 
      uppercaseLetters + lowercaseLetters + numbers + basicPunctuation;

  // UI Constants
  static const double defaultFontSize = 16.0;
  static const double minFontSize = 12.0;
  static const double maxFontSize = 72.0;
  
  // Storage Keys
  static const String currentDatasetKey = 'current_dataset';
  static const String savedFontsKey = 'saved_fonts';
  static const String userPreferencesKey = 'user_preferences';
  static const String apiConfigKey = 'api_config';

  // Error Messages
  static const String networkError = 'Network connection failed. Please check your internet connection.';
  static const String apiError = 'Server error occurred. Please try again later.';
  static const String permissionError = 'Permission required. Please enable necessary permissions in settings.';
  static const String fileError = 'File operation failed. Please check storage permissions.';
  static const String invalidDataError = 'Invalid data format. Please try again.';
  
  // Sample Texts for Preview
  static const List<String> sampleTexts = [
    'The quick brown fox jumps over the lazy dog',
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    'abcdefghijklmnopqrstuvwxyz',
    '0123456789',
    'Hello World! How are you today?',
    'Lorem ipsum dolor sit amet, consectetur adipiscing elit.',
    'My handwriting is now a digital font!',
    'This is a sample of my custom handwritten font.',
    'Handwriting Font Creator - AI Powered',
    'Create beautiful fonts from your handwriting',
  ];

  // Generation Models
  static const Map<String, Map<String, String>> generationModels = {
    'few_shot_font_generation': {
      'name': 'Few-Shot Font Generation',
      'description': 'Fast generation from few samples',
      'speed': 'Fast',
      'quality': 'Good',
    },
    'deep_font': {
      'name': 'DeepFont Style Transfer',
      'description': 'High-quality style transfer',
      'speed': 'Medium',
      'quality': 'Excellent',
    },
    'sketch_rnn': {
      'name': 'SketchRNN',
      'description': 'Vector-based handwriting synthesis',
      'speed': 'Slow',
      'quality': 'Very Good',
    },
  };

  // Validation Rules
  static const int minFontNameLength = 3;
  static const int maxFontNameLength = 50;
  static const int minSamplesPerCharacter = 1;
  static const int maxSamplesPerCharacter = 10;
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB

  // File Extensions
  static const List<String> supportedImageExtensions = ['.png', '.jpg', '.jpeg'];
  static const List<String> supportedFontExtensions = ['.ttf', '.otf'];

  // Colors (Material Design)
  static const Map<String, int> colorCodes = {
    'primary': 0xFF3F51B5, // Indigo
    'primaryDark': 0xFF303F9F,
    'accent': 0xFF009688, // Teal
    'error': 0xFFF44336, // Red
    'success': 0xFF4CAF50, // Green
    'warning': 0xFFFF9800, // Orange
    'info': 0xFF2196F3, // Blue
  };
}