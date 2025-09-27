import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/handwriting_sample.dart';
import '../models/font_generation.dart';

class FontGenerationApiService {
  static const String baseUrl = 'http://localhost:8000/api'; // Backend server URL
  late final Dio _dio;

  FontGenerationApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5), // Font generation can take time
      sendTimeout: const Duration(minutes: 2),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Add interceptors for logging and error handling
    _dio.interceptors.add(LogInterceptor(
      requestBody: false, // Don't log large image data
      responseBody: false,
      logPrint: (obj) => {}, // Disable logging in production
    ));
  }

  /// Test API connection
  Future<bool> testConnection() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      // API connection failed - return false
      return false;
    }
  }

  /// Upload handwriting samples for processing
  Future<String> uploadDataset(HandwritingDataset dataset) async {
    try {
      final formData = FormData();
      
      // Add dataset metadata
      formData.fields.add(MapEntry('dataset_id', dataset.id));
      formData.fields.add(MapEntry('dataset_name', dataset.name));
      formData.fields.add(MapEntry('total_samples', dataset.totalSamples.toString()));

      // Add each sample as a separate file
      for (int i = 0; i < dataset.samples.length; i++) {
        final sample = dataset.samples[i];
        formData.files.add(MapEntry(
          'samples',
          MultipartFile.fromBytes(
            sample.imageData,
            filename: '${sample.character}_${sample.id}.png',
          ),
        ));
        
        // Add sample metadata
        formData.fields.add(MapEntry('sample_${i}_character', sample.character));
        formData.fields.add(MapEntry('sample_${i}_id', sample.id));
        formData.fields.add(MapEntry('sample_${i}_confidence', sample.confidence.toString()));
      }

      final response = await _dio.post('/upload-dataset', data: formData);
      
      if (response.statusCode == 200) {
        return response.data['upload_id'] as String;
      } else {
        throw Exception('Upload failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Upload error: ${e.message}');
    }
  }

  /// Generate font from uploaded dataset
  Future<FontGenerationRequest> generateFont({
    required String uploadId,
    required String fontName,
    Map<String, dynamic> parameters = const {},
  }) async {
    try {
      final requestData = {
        'upload_id': uploadId,
        'font_name': fontName,
        'parameters': {
          'model_type': 'few_shot_font_generation',
          'output_format': 'ttf',
          'style_transfer': true,
          'enhance_quality': true,
          ...parameters,
        },
      };

      final response = await _dio.post('/generate-font', data: requestData);
      
      if (response.statusCode == 200) {
        return FontGenerationRequest.fromJson(response.data);
      } else {
        throw Exception('Font generation request failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Font generation error: ${e.message}');
    }
  }

  /// Check the status of font generation
  Future<FontGenerationRequest> checkGenerationStatus(String requestId) async {
    try {
      final response = await _dio.get('/generation-status/$requestId');
      
      if (response.statusCode == 200) {
        return FontGenerationRequest.fromJson(response.data);
      } else {
        throw Exception('Status check failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Status check error: ${e.message}');
    }
  }

  /// Download the generated font
  Future<GeneratedFont> downloadFont(String requestId) async {
    try {
      final response = await _dio.get(
        '/download-font/$requestId',
        options: Options(responseType: ResponseType.bytes),
      );
      
      if (response.statusCode == 200) {
        final fontData = Uint8List.fromList(response.data);
        final headers = response.headers;
        
        return GeneratedFont(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          requestId: requestId,
          fontName: headers.value('font-name') ?? 'generated_font',
          fontData: fontData,
          format: headers.value('font-format') ?? 'ttf',
          createdAt: DateTime.now(),
          supportedCharacters: (headers.value('supported-characters') ?? '')
              .split(',')
              .where((s) => s.isNotEmpty)
              .toList(),
        );
      } else {
        throw Exception('Font download failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Font download error: ${e.message}');
    }
  }

  /// Get list of available font generation models
  Future<List<Map<String, dynamic>>> getAvailableModels() async {
    try {
      final response = await _dio.get('/models');
      
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(response.data['models']);
      } else {
        throw Exception('Failed to fetch models: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Models fetch error: ${e.message}');
    }
  }

  /// Cancel font generation request
  Future<bool> cancelGeneration(String requestId) async {
    try {
      final response = await _dio.delete('/generation/$requestId');
      return response.statusCode == 200;
    } on DioException catch (e) {
      // Cancel failed - return false
      return false;
    }
  }

  /// Get generation history for user
  Future<List<FontGenerationRequest>> getGenerationHistory() async {
    try {
      final response = await _dio.get('/generation-history');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data['history'];
        return data.map((item) => FontGenerationRequest.fromJson(item)).toList();
      } else {
        throw Exception('Failed to fetch history: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('History fetch error: ${e.message}');
    }
  }

  /// Validate dataset before upload
  Future<Map<String, dynamic>> validateDataset(HandwritingDataset dataset) async {
    try {
      final requestData = {
        'total_samples': dataset.totalSamples,
        'available_characters': dataset.availableCharacters,
        'missing_characters': dataset.missingCharacters,
        'is_complete': dataset.isComplete,
      };

      final response = await _dio.post('/validate-dataset', data: requestData);
      
      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Dataset validation failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Dataset validation error: ${e.message}');
    }
  }

  /// Process single character for preview
  Future<Uint8List> processCharacterPreview({
    required Uint8List imageData,
    required String character,
  }) async {
    try {
      final formData = FormData.fromMap({
        'character': character,
        'image': MultipartFile.fromBytes(
          imageData,
          filename: '${character}_preview.png',
        ),
      });

      final response = await _dio.post(
        '/process-character-preview',
        data: formData,
        options: Options(responseType: ResponseType.bytes),
      );
      
      if (response.statusCode == 200) {
        return Uint8List.fromList(response.data);
      } else {
        throw Exception('Character preview failed: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('Character preview error: ${e.message}');
    }
  }

  void dispose() {
    _dio.close();
  }
}