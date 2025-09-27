import 'package:flutter/material.dart';

class ValidationHelper {
  /// Validate font name
  static String? validateFontName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Font name is required';
    }
    
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      return 'Font name must be at least 3 characters long';
    }
    
    if (trimmed.length > 50) {
      return 'Font name must be less than 50 characters';
    }
    
    final validChars = RegExp(r'^[a-zA-Z0-9_\-\s]+$');
    if (!validChars.hasMatch(trimmed)) {
      return 'Font name can only contain letters, numbers, spaces, hyphens, and underscores';
    }
    
    return null;
  }
  
  /// Validate API URL
  static String? validateApiUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'API URL is required';
    }
    
    final trimmed = value.trim();
    final uri = Uri.tryParse(trimmed);
    
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return 'Please enter a valid URL';
    }
    
    if (!['http', 'https'].contains(uri.scheme)) {
      return 'URL must use HTTP or HTTPS protocol';
    }
    
    return null;
  }
  
  /// Validate character input
  static String? validateCharacter(String? value) {
    if (value == null || value.isEmpty) {
      return 'Character is required';
    }
    
    if (value.length != 1) {
      return 'Please enter exactly one character';
    }
    
    return null;
  }
  
  /// Check if email format is valid
  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }
  
  /// Check if string contains only alphanumeric characters
  static bool isAlphanumeric(String value) {
    return RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value);
  }
  
  /// Check if file size is within limits
  static bool isValidFileSize(int sizeInBytes, int maxSizeInBytes) {
    return sizeInBytes <= maxSizeInBytes;
  }
  
  /// Format file size to human readable string
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
  
  /// Check if dataset is complete enough for font generation
  static bool isDatasetComplete(int completedCharacters, int totalCharacters, {double threshold = 0.8}) {
    return (completedCharacters / totalCharacters) >= threshold;
  }
  
  /// Sanitize filename for cross-platform compatibility
  static String sanitizeFilename(String filename) {
    // Remove or replace invalid characters
    String sanitized = filename.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    
    // Trim whitespace and dots
    sanitized = sanitized.trim().replaceAll(RegExp(r'^\.+|\.+$'), '');
    
    // Ensure it's not empty
    if (sanitized.isEmpty) {
      sanitized = 'unnamed_font';
    }
    
    // Limit length
    if (sanitized.length > 100) {
      sanitized = sanitized.substring(0, 100);
    }
    
    return sanitized;
  }
}

class DateHelper {
  /// Format date for display
  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  /// Format date and time for display
  static String formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  
  /// Format relative time (e.g., "2 hours ago")
  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return formatDate(date);
    }
  }
  
  /// Check if date is today
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }
}

class ColorHelper {
  /// Get color based on completion percentage
  static Color getProgressColor(double percentage) {
    if (percentage >= 0.8) return Colors.green;
    if (percentage >= 0.5) return Colors.orange;
    return Colors.red;
  }
  
  /// Get status color for font generation
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'processing':
        return Colors.blue;
      case 'failed':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }
  
  /// Convert hex string to Color
  static Color hexToColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
  
  /// Convert Color to hex string
  static String colorToHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2, 8)}';
  }
}