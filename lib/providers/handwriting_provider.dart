import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/handwriting_sample.dart';
import '../models/font_generation.dart';
import '../services/local_font_generation_service.dart';

class HandwritingProvider extends ChangeNotifier {
  HandwritingDataset? _currentDataset;
  List<FontGenerationRequest> _generationHistory = [];
  List<GeneratedFont> _savedFonts = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  HandwritingDataset? get currentDataset => _currentDataset;
  List<FontGenerationRequest> get generationHistory => _generationHistory;
  List<GeneratedFont> get savedFonts => _savedFonts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Initialize new dataset
  void initializeDataset(String name) {
    _currentDataset = HandwritingDataset(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      samples: [],
      createdAt: DateTime.now(),
    );
    _error = null;
    notifyListeners();
    _saveToPreferences();
  }

  // Add sample to current dataset
  void addSample(HandwritingSample sample) {
    if (_currentDataset == null) {
      initializeDataset('Default Dataset');
    }

    final updatedSamples = List<HandwritingSample>.from(_currentDataset!.samples);
    updatedSamples.add(sample);

    _currentDataset = HandwritingDataset(
      id: _currentDataset!.id,
      name: _currentDataset!.name,
      samples: updatedSamples,
      createdAt: _currentDataset!.createdAt,
    );

    notifyListeners();
    _saveToPreferences();
  }

  // Remove sample from dataset
  void removeSample(String sampleId) {
    if (_currentDataset == null) return;

    final updatedSamples = _currentDataset!.samples
        .where((sample) => sample.id != sampleId)
        .toList();

    _currentDataset = HandwritingDataset(
      id: _currentDataset!.id,
      name: _currentDataset!.name,
      samples: updatedSamples,
      createdAt: _currentDataset!.createdAt,
    );

    notifyListeners();
    _saveToPreferences();
  }

  // Get samples for a specific character
  List<HandwritingSample> getSamplesForCharacter(String character) {
    return _currentDataset?.characterMap[character] ?? [];
  }

  // Get completed characters (characters with at least one sample)
  List<String> getCompletedCharacters() {
    return _currentDataset?.availableCharacters ?? [];
  }

  // Get missing characters
  List<String> getMissingCharacters() {
    return _currentDataset?.missingCharacters ?? [];
  }

  // Check if dataset is ready for font generation
  bool get isDatasetReady {
    if (_currentDataset == null) return false;
    
    // Require at least 80% of characters for font generation
    const requiredCharacters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final availableCount = _currentDataset!.availableCharacters.length;
    final requiredCount = requiredCharacters.length;
    
    return availableCount >= (requiredCount * 0.8);
  }

  // Generate font from current dataset using local service
  Future<void> generateFont(String fontName, {Map<String, dynamic>? parameters}) async {
    if (_currentDataset == null || !isDatasetReady) {
      _setError('Dataset not ready for font generation');
      return;
    }

    _setLoading(true);
    _setError(null);

    try {
      // Validate samples
      final validationError = LocalFontGenerationService.validateSamples(_currentDataset!.samples);
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Extract parameters
      final style = parameters?['style'] ?? 'regular';
      final size = parameters?['size'] ?? 12;

      // Generate font locally
      final generatedFont = await LocalFontGenerationService.generateFont(
        fontName: fontName,
        samples: _currentDataset!.samples,
        style: style,
        size: size,
        onProgress: (progress) {
          // You can add progress tracking here if needed
          notifyListeners();
        },
      );

      // Add to saved fonts
      _savedFonts.insert(0, generatedFont);
      
      // Create and add generation request for history
      final request = FontGenerationRequest(
        id: generatedFont.id,
        datasetId: _currentDataset!.id,
        fontName: fontName,
        status: FontGenerationStatus.completed,
        createdAt: DateTime.now(),
        parameters: parameters ?? {},
        progress: 1.0,
      );
      
      _generationHistory.insert(0, request);
      
      // Save to preferences
      await _saveToPreferences();
      
      notifyListeners();

    } catch (e) {
      _setError('Font generation failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Local font generation doesn't need polling - it's immediate

  // Cancel ongoing font generation (not needed for local generation)
  Future<void> cancelGeneration(String requestId) async {
    // Local generation is immediate, so just mark as cancelled if found
    final index = _generationHistory.indexWhere((r) => r.id == requestId);
    if (index != -1) {
      _generationHistory[index] = FontGenerationRequest(
        id: _generationHistory[index].id,
        datasetId: _generationHistory[index].datasetId,
        fontName: _generationHistory[index].fontName,
        status: FontGenerationStatus.failed, // Using failed as cancelled equivalent
        createdAt: _generationHistory[index].createdAt,
        parameters: _generationHistory[index].parameters,
        progress: _generationHistory[index].progress,
        errorMessage: 'Cancelled by user',
      );
      notifyListeners();
    }
  }

  // Load generation history from local storage
  Future<void> loadGenerationHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('generation_history');
      if (historyJson != null) {
        final List<dynamic> historyList = json.decode(historyJson);
        _generationHistory = historyList
            .map((json) => FontGenerationRequest.fromJson(json))
            .toList();
        notifyListeners();
      }
    } catch (e) {
      print('Failed to load generation history: $e');
    }
  }

  // Test local service availability (always true)
  Future<bool> testApiConnection() async {
    return await LocalFontGenerationService.isAvailable();
  }

  // Clear current dataset
  void clearDataset() {
    _currentDataset = null;
    _error = null;
    notifyListeners();
    _saveToPreferences();
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Private helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  // Persistence methods
  Future<void> _saveToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (_currentDataset != null) {
        await prefs.setString('current_dataset', jsonEncode(_currentDataset!.toJson()));
      } else {
        await prefs.remove('current_dataset');
      }

      if (_savedFonts.isNotEmpty) {
        final fontsJson = _savedFonts.map((f) => f.toJson()).toList();
        await prefs.setString('saved_fonts', jsonEncode(fontsJson));
      }

      if (_generationHistory.isNotEmpty) {
        final historyJson = _generationHistory.map((r) => r.toJson()).toList();
        await prefs.setString('generation_history', jsonEncode(historyJson));
      }
    } catch (e) {
      // Silently handle error - preferences save not critical
    }
  }

  Future<void> loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load current dataset
      final datasetJson = prefs.getString('current_dataset');
      if (datasetJson != null) {
        final datasetMap = jsonDecode(datasetJson) as Map<String, dynamic>;
        _currentDataset = HandwritingDataset.fromJson(datasetMap);
      }

      // Load saved fonts
      final fontsJson = prefs.getString('saved_fonts');
      if (fontsJson != null) {
        final fontsList = jsonDecode(fontsJson) as List;
        _savedFonts = fontsList
            .map((f) => GeneratedFont.fromJson(f as Map<String, dynamic>))
            .toList();
      }

      notifyListeners();
    } catch (e) {
      // Silently handle error - preferences load not critical
    }
  }

  // Get dataset statistics
  Map<String, dynamic> getDatasetStats() {
    if (_currentDataset == null) {
      return {
        'totalSamples': 0,
        'completedCharacters': 0,
        'missingCharacters': 0,
        'completionPercentage': 0.0,
      };
    }

    const requiredChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final completed = _currentDataset!.availableCharacters.length;
    final total = requiredChars.length;

    return {
      'totalSamples': _currentDataset!.totalSamples,
      'completedCharacters': completed,
      'missingCharacters': total - completed,
      'completionPercentage': (completed / total) * 100,
    };
  }

  @override
  void dispose() {
    // Local service doesn't need disposal
    super.dispose();
  }
}