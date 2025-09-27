import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/handwriting_sample.dart';
import '../models/font_generation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class LocalFontGenerationService {
  /// Generate a font locally from handwriting samples
  static Future<GeneratedFont> generateFont({
    required String fontName,
    required List<HandwritingSample> samples,
    String style = 'regular',
    int size = 12,
    Function(double)? onProgress,
  }) async {
    try {
      onProgress?.call(0.1);
      
      // Simulate processing time
      await Future.delayed(const Duration(milliseconds: 500));
      onProgress?.call(0.3);
      
      // Create character map from samples
      final characterMap = <String, Uint8List>{};
      for (final sample in samples) {
        characterMap[sample.character] = sample.imageData;
      }
      
      onProgress?.call(0.6);
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Generate font data (simplified - in reality this would be complex font file generation)
      final fontData = await _generateFontFile(fontName, characterMap, style, size);
      
      onProgress?.call(0.9);
      await Future.delayed(const Duration(milliseconds: 300));
      
      final generatedFont = GeneratedFont(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        requestId: 'local_${DateTime.now().millisecondsSinceEpoch}',
        fontName: fontName,
        fontData: fontData,
        format: 'pdf', // We're generating PDF format
        createdAt: DateTime.now(),
        metadata: {
          'samples_count': samples.length,
          'characters': samples.map((s) => s.character).toList(),
          'generation_method': 'local',
          'style': style,
          'size': size,
        },
        supportedCharacters: samples.map((s) => s.character).toList(),
      );
      
      onProgress?.call(1.0);
      return generatedFont;
      
    } catch (e) {
      throw Exception('Local font generation failed: $e');
    }
  }
  
  /// Generate font file data from character samples
  static Future<Uint8List> _generateFontFile(
    String fontName, 
    Map<String, Uint8List> characterMap, 
    String style, 
    int size
  ) async {
    // For this implementation, we'll create a PDF-based font representation
    // In a real app, this would generate actual font files (TTF/OTF)
    
    final pdf = pw.Document();
    
    // Create font preview pages
    final chunks = _chunkMap(characterMap, 20); // 20 characters per page
    
    for (int i = 0; i < chunks.length; i++) {
      final chunk = chunks[i];
      
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Text(
                    '$fontName Font - Page ${i + 1}',
                    style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: chunk.entries.map((entry) {
                    return pw.Container(
                      width: 60,
                      height: 60,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(),
                      ),
                      child: pw.Center(
                        child: pw.Text(
                          entry.key,
                          style: pw.TextStyle(fontSize: 24),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Characters: ${chunk.keys.join(", ")}',
                  style: pw.TextStyle(fontSize: 12),
                ),
              ],
            );
          },
        ),
      );
    }
    
    return await pdf.save();
  }
  
  /// Chunk a map into smaller maps
  static List<Map<String, Uint8List>> _chunkMap(Map<String, Uint8List> map, int chunkSize) {
    final chunks = <Map<String, Uint8List>>[];
    final entries = map.entries.toList();
    
    for (int i = 0; i < entries.length; i += chunkSize) {
      final chunk = <String, Uint8List>{};
      for (int j = i; j < i + chunkSize && j < entries.length; j++) {
        chunk[entries[j].key] = entries[j].value;
      }
      chunks.add(chunk);
    }
    
    return chunks;
  }
  
  /// Check if font generation is available (always true for local generation)
  static Future<bool> isAvailable() async {
    return true;
  }
  
  /// Get estimated generation time
  static Duration getEstimatedTime(int sampleCount) {
    // Estimate based on sample count
    final baseTime = 2; // Base 2 seconds
    final perSample = (sampleCount * 0.1).round(); // 0.1 second per sample
    return Duration(seconds: baseTime + perSample);
  }
  
  /// Validate samples for font generation
  static String? validateSamples(List<HandwritingSample> samples) {
    if (samples.isEmpty) {
      return 'No handwriting samples provided';
    }
    
    if (samples.length < 26) {
      return 'At least 26 character samples are recommended for a complete font';
    }
    
    // Check for duplicate characters
    final characters = samples.map((s) => s.character).toSet();
    if (characters.length != samples.length) {
      return 'Duplicate character samples found';
    }
    
    return null; // All valid
  }
  
  /// Get supported font styles
  static List<String> getSupportedStyles() {
    return ['regular', 'bold', 'italic', 'light'];
  }
  
  /// Get supported font sizes
  static List<int> getSupportedSizes() {
    return [8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 36, 48, 72];
  }
}