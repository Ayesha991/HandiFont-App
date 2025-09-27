import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;
import '../models/handwriting_sample.dart';

class CharacterDetectionService {
  /// Extract individual characters from a single image containing multiple characters
  static Future<List<HandwritingSample>> extractCharactersFromImage(
    Uint8List imageData, {
    String? expectedText,
    bool autoDetect = true,
  }) async {
    final originalImage = img.decodeImage(imageData);
    if (originalImage == null) return [];

    // Convert to grayscale for better processing
    final grayImage = img.grayscale(originalImage);
    
    if (autoDetect) {
      return _autoDetectCharacters(grayImage);
    } else if (expectedText != null) {
      return _extractCharactersWithTemplate(grayImage, expectedText);
    }
    
    return [];
  }

  /// Automatically detect and extract characters from image
  static List<HandwritingSample> _autoDetectCharacters(img.Image image) {
    final samples = <HandwritingSample>[];
    
    // Apply threshold to create binary image
    final binaryImage = _applyThreshold(image);
    
    // Find connected components (character regions)
    final regions = _findConnectedComponents(binaryImage);
    
    // Filter and sort regions
    final validRegions = _filterAndSortRegions(regions, image);
    
    // Extract each character
    for (int i = 0; i < validRegions.length; i++) {
      final region = validRegions[i];
      final characterImage = _extractRegion(image, region);
      
      if (characterImage != null) {
        final processedImage = _preprocessCharacter(characterImage);
        final imageData = _imageToUint8List(processedImage);
        
        final sample = HandwritingSample(
          id: '${DateTime.now().millisecondsSinceEpoch}_$i',
          character: _predictCharacter(i), // Simple position-based prediction
          imageData: imageData,
          createdAt: DateTime.now(),
          confidence: 0.8,
          metadata: {
            'region': region,
            'auto_detected': true,
            'index': i,
          },
        );
        
        samples.add(sample);
      }
    }
    
    return samples;
  }

  /// Extract characters when expected text is provided
  static List<HandwritingSample> _extractCharactersWithTemplate(img.Image image, String expectedText) {
    final samples = <HandwritingSample>[];
    final binaryImage = _applyThreshold(image);
    final regions = _findConnectedComponents(binaryImage);
    final validRegions = _filterAndSortRegions(regions, image);
    
    final characters = expectedText.split('');
    final minLength = validRegions.length < characters.length ? validRegions.length : characters.length;
    
    for (int i = 0; i < minLength; i++) {
      final region = validRegions[i];
      final characterImage = _extractRegion(image, region);
      
      if (characterImage != null) {
        final processedImage = _preprocessCharacter(characterImage);
        final imageData = _imageToUint8List(processedImage);
        
        final sample = HandwritingSample(
          id: '${DateTime.now().millisecondsSinceEpoch}_$i',
          character: characters[i],
          imageData: imageData,
          createdAt: DateTime.now(),
          confidence: 0.9,
          metadata: {
            'region': region,
            'template_based': true,
            'expected_character': characters[i],
          },
        );
        
        samples.add(sample);
      }
    }
    
    return samples;
  }

  /// Apply binary threshold to image
  static img.Image _applyThreshold(img.Image image, {int threshold = 128}) {
    final binaryImage = img.Image.from(image);
    
    for (int y = 0; y < binaryImage.height; y++) {
      for (int x = 0; x < binaryImage.width; x++) {
        final pixel = binaryImage.getPixel(x, y);
        final gray = pixel.r;
        
        final binaryValue = gray > threshold ? 255 : 0;
        binaryImage.setPixel(x, y, img.ColorRgb8(binaryValue, binaryValue, binaryValue));
      }
    }
    
    return binaryImage;
  }

  /// Find connected components (character regions) using flood fill
  static List<CharacterRegion> _findConnectedComponents(img.Image binaryImage) {
    final visited = List.generate(binaryImage.height, (_) => List.filled(binaryImage.width, false));
    final regions = <CharacterRegion>[];
    
    for (int y = 0; y < binaryImage.height; y++) {
      for (int x = 0; x < binaryImage.width; x++) {
        if (!visited[y][x] && _isCharacterPixel(binaryImage, x, y)) {
          final region = _floodFill(binaryImage, visited, x, y);
          if (region.isValid) {
            regions.add(region);
          }
        }
      }
    }
    
    return regions;
  }

  /// Flood fill algorithm to find connected pixels
  static CharacterRegion _floodFill(img.Image image, List<List<bool>> visited, int startX, int startY) {
    final points = <Point>[];
    final stack = <Point>[Point(startX, startY)];
    
    int minX = startX, maxX = startX;
    int minY = startY, maxY = startY;
    
    while (stack.isNotEmpty) {
      final point = stack.removeLast();
      final x = point.x;
      final y = point.y;
      
      if (x < 0 || x >= image.width || y < 0 || y >= image.height || visited[y][x]) {
        continue;
      }
      
      if (!_isCharacterPixel(image, x, y)) {
        continue;
      }
      
      visited[y][x] = true;
      points.add(point);
      
      // Update bounding box
      minX = minX < x ? minX : x;
      maxX = maxX > x ? maxX : x;
      minY = minY < y ? minY : y;
      maxY = maxY > y ? maxY : y;
      
      // Add neighbors to stack
      stack.addAll([
        Point(x + 1, y),
        Point(x - 1, y),
        Point(x, y + 1),
        Point(x, y - 1),
      ]);
    }
    
    return CharacterRegion(
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
      pixelCount: points.length,
      points: points,
    );
  }

  /// Check if pixel is part of character (dark pixel)
  static bool _isCharacterPixel(img.Image image, int x, int y) {
    final pixel = image.getPixel(x, y);
    return pixel.r < 128; // Dark pixel
  }

  /// Filter and sort regions by position (left to right, top to bottom)
  static List<CharacterRegion> _filterAndSortRegions(List<CharacterRegion> regions, img.Image image) {
    // Filter out regions that are too small or too large
    final filtered = regions.where((region) {
      final width = region.width;
      final height = region.height;
      final area = region.pixelCount;
      
      // Filter by size constraints
      final minSize = 10;
      final maxSize = image.width * 0.8;
      final minArea = 50;
      final maxArea = image.width * image.height * 0.3;
      
      return width >= minSize && width <= maxSize &&
             height >= minSize && height <= maxSize &&
             area >= minArea && area <= maxArea;
    }).toList();
    
    // Sort by position (left to right, top to bottom)
    filtered.sort((a, b) {
      // If characters are on roughly the same line (within 20% of height difference)
      final heightThreshold = image.height * 0.2;
      if ((a.centerY - b.centerY).abs() < heightThreshold) {
        return a.centerX.compareTo(b.centerX); // Sort left to right
      } else {
        return a.centerY.compareTo(b.centerY); // Sort top to bottom
      }
    });
    
    return filtered;
  }

  /// Extract character region from image
  static img.Image? _extractRegion(img.Image image, CharacterRegion region) {
    try {
      // Add padding around the character
      final padding = 10;
      final x = (region.minX - padding).clamp(0, image.width - 1);
      final y = (region.minY - padding).clamp(0, image.height - 1);
      final width = (region.width + padding * 2).clamp(1, image.width - x);
      final height = (region.height + padding * 2).clamp(1, image.height - y);
      
      return img.copyCrop(image, x: x, y: y, width: width, height: height);
    } catch (e) {
      return null;
    }
  }

  /// Preprocess extracted character
  static img.Image _preprocessCharacter(img.Image character) {
    // Apply same preprocessing as individual character collection
    var processed = img.grayscale(character);
    
    // Resize to standard size
    processed = img.copyResize(processed, width: 128, height: 128);
    
    // Enhance contrast
    processed = img.contrast(processed, contrast: 1.2);
    
    return processed;
  }

  /// Convert image to Uint8List
  static Uint8List _imageToUint8List(img.Image image) {
    return Uint8List.fromList(img.encodePng(image));
  }

  /// Simple character prediction based on position (placeholder)
  static String _predictCharacter(int index) {
    const commonSequences = [
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
      'abcdefghijklmnopqrstuvwxyz',
      '0123456789',
    ];
    
    // Try to predict based on common sequences
    for (final sequence in commonSequences) {
      if (index < sequence.length) {
        return sequence[index];
      }
    }
    
    return '?'; // Unknown character
  }

  /// Detect handwriting in grid layout (like practice sheets)
  static Future<List<HandwritingSample>> detectGridLayout(Uint8List imageData, {
    int rows = 4,
    int cols = 7,
    String? expectedCharacters,
  }) async {
    final originalImage = img.decodeImage(imageData);
    if (originalImage == null) return [];

    final samples = <HandwritingSample>[];
    final characters = expectedCharacters?.split('') ?? [];
    
    final cellWidth = originalImage.width / cols;
    final cellHeight = originalImage.height / rows;
    
    int characterIndex = 0;
    
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final x = (col * cellWidth).round();
        final y = (row * cellHeight).round();
        final width = cellWidth.round();
        final height = cellHeight.round();
        
        try {
          final cellImage = img.copyCrop(
            originalImage,
            x: x,
            y: y,
            width: width,
            height: height,
          );
          
          // Check if cell contains character (has enough dark pixels)
          if (_cellContainsCharacter(cellImage)) {
            final processedImage = _preprocessCharacter(cellImage);
            final imageData = _imageToUint8List(processedImage);
            
            final character = characterIndex < characters.length
                ? characters[characterIndex]
                : _predictCharacter(characterIndex);
            
            final sample = HandwritingSample(
              id: '${DateTime.now().millisecondsSinceEpoch}_${row}_$col',
              character: character,
              imageData: imageData,
              createdAt: DateTime.now(),
              confidence: 0.85,
              metadata: {
                'grid_position': {'row': row, 'col': col},
                'cell_bounds': {'x': x, 'y': y, 'width': width, 'height': height},
                'grid_layout': true,
              },
            );
            
            samples.add(sample);
            characterIndex++;
          }
        } catch (e) {
          // Skip invalid cells
          continue;
        }
      }
    }
    
    return samples;
  }

  /// Check if a cell contains a character
  static bool _cellContainsCharacter(img.Image cellImage, {double threshold = 0.05}) {
    int darkPixels = 0;
    final totalPixels = cellImage.width * cellImage.height;
    
    for (int y = 0; y < cellImage.height; y++) {
      for (int x = 0; x < cellImage.width; x++) {
        final pixel = cellImage.getPixel(x, y);
        if (pixel.r < 128) { // Dark pixel
          darkPixels++;
        }
      }
    }
    
    return (darkPixels / totalPixels) > threshold;
  }
}

class CharacterRegion {
  final int minX, minY, maxX, maxY;
  final int pixelCount;
  final List<Point> points;

  CharacterRegion({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
    required this.pixelCount,
    required this.points,
  });

  int get width => maxX - minX + 1;
  int get height => maxY - minY + 1;
  int get centerX => (minX + maxX) ~/ 2;
  int get centerY => (minY + maxY) ~/ 2;
  int get area => width * height;
  
  bool get isValid => width > 5 && height > 5 && pixelCount > 20;

  Map<String, dynamic> toMap() {
    return {
      'minX': minX,
      'minY': minY,
      'maxX': maxX,
      'maxY': maxY,
      'width': width,
      'height': height,
      'pixelCount': pixelCount,
      'centerX': centerX,
      'centerY': centerY,
    };
  }
}

class Point {
  final int x, y;
  Point(this.x, this.y);
  
  @override
  String toString() => 'Point($x, $y)';
  
  @override
  bool operator ==(Object other) => other is Point && x == other.x && y == other.y;
  
  @override
  int get hashCode => x.hashCode ^ y.hashCode;
}