import 'dart:typed_data';
import 'dart:math';
import 'package:image/image.dart' as img;
import '../models/extracted_character.dart';
import 'image_processing_service.dart';

class ContentInfo {
  final bool hasContent;
  final double confidence;
  final Rectangle<int> contentBounds;
  final double density;

  ContentInfo({
    required this.hasContent,
    required this.confidence,
    required this.contentBounds,
    required this.density,
  });
}

class CellBounds {
  final int x;
  final int y;
  final int width;
  final int height;

  CellBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });
}

class CharacterExtractionService {
  static const int minContentThreshold = 5; // Minimum dark pixels for content (more sensitive)
  static const double minDensityThreshold = 0.005; // Minimum content density (more sensitive)
  static const int adaptiveThreshold = 140; // Lower threshold for binarization (more sensitive)
  static const int morphologyKernel = 1; // Smaller kernel to preserve detail

  /// Extract individual characters from a grid image using advanced detection
  static Future<List<ExtractedCharacter>> extractCharacters(
    Uint8List imageData, {
    int gridRows = 6,
    int gridCols = 13,
  }) async {
    final image = img.decodeImage(imageData);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    // Enhanced preprocessing pipeline
    var processedImage = _enhanceImage(image);
    
    final extractedChars = <ExtractedCharacter>[];
    final cellWidth = processedImage.width / gridCols;
    final cellHeight = processedImage.height / gridRows;

    // Expected character order
    final characters = [
      'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
      'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
      'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm',
      'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
      '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '.', ',', '!',
    ];

    for (int row = 0; row < gridRows; row++) {
      for (int col = 0; col < gridCols; col++) {
        final charIndex = row * gridCols + col;
        if (charIndex >= characters.length) break;

        // Extract cell with improved bounds
        final bounds = _calculateCellBounds(
          processedImage, 
          row, 
          col, 
          gridRows, 
          gridCols,
          cellWidth,
          cellHeight,
        );

        final cellImage = img.copyCrop(
          processedImage,
          x: bounds.x,
          y: bounds.y,
          width: bounds.width,
          height: bounds.height,
        );

        // Enhanced content detection
        final contentInfo = _analyzeContent(cellImage);
        
        if (contentInfo.hasContent) {
          // Advanced character processing
          final characterImage = _extractCharacterFromCell(cellImage);
          final finalImage = ImageProcessingService.preprocessImage(characterImage);
          final imageBytes = ImageProcessingService.imageToUint8List(finalImage);

          extractedChars.add(ExtractedCharacter(
            character: characters[charIndex],
            imageData: imageBytes,
            boundingBox: Rectangle(
              bounds.x.toDouble(), 
              bounds.y.toDouble(), 
              bounds.width.toDouble(), 
              bounds.height.toDouble()
            ),
            confidence: contentInfo.confidence,
          ));
        }
      }
    }

    return extractedChars;
  }

  /// Detect characters using contour analysis (more accurate)
  static Future<List<ExtractedCharacter>> detectCharactersWithContours(
    Uint8List imageData,
    List<String> expectedCharacters,
  ) async {
    final image = img.decodeImage(imageData);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    // Enhanced preprocessing
    var processedImage = _enhanceImage(image);
    
    // Find contours (approximate using connected components)
    final contours = _findConnectedComponents(processedImage);
    final extractedChars = <ExtractedCharacter>[];

    // Sort contours by position (left-to-right, top-to-bottom)
    contours.sort((a, b) {
      final yDiff = a.top - b.top;
      if (yDiff.abs() < 20) { // Same row
        return a.left - b.left; // Sort by x
      }
      return yDiff; // Sort by y
    });

    for (int i = 0; i < contours.length && i < expectedCharacters.length; i++) {
      final contour = contours[i];
      
      // Extract character from contour bounds
      final characterImage = img.copyCrop(
        processedImage,
        x: contour.left,
        y: contour.top,
        width: contour.width,
        height: contour.height,
      );

      // Process the extracted character
      final finalImage = ImageProcessingService.preprocessImage(characterImage);
      final imageBytes = ImageProcessingService.imageToUint8List(finalImage);

      extractedChars.add(ExtractedCharacter(
        character: expectedCharacters[i],
        imageData: imageBytes,
        boundingBox: Rectangle(
          contour.left.toDouble(),
          contour.top.toDouble(),
          contour.width.toDouble(),
          contour.height.toDouble(),
        ),
        confidence: _calculateContourConfidence(characterImage),
      ));
    }

    return extractedChars;
  }

  /// Automatically detect characters without knowing expected characters
  static Future<List<ExtractedCharacter>> detectCharactersAutomatically(
    Uint8List imageData,
  ) async {
    final image = img.decodeImage(imageData);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    // Enhanced preprocessing
    var processedImage = _enhanceImage(image);
    
    // Find contours (approximate using connected components)
    final contours = _findConnectedComponents(processedImage);
    final extractedChars = <ExtractedCharacter>[];

    // Sort contours by position (left-to-right, top-to-bottom)
    contours.sort((a, b) {
      final yDiff = a.top - b.top;
      if (yDiff.abs() < 20) { // Same row
        return a.left - b.left; // Sort by x
      }
      return yDiff; // Sort by y
    });

    // Create a reasonable list of possible characters
    final commonChars = [
      'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
      'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
      'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm',
      'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
      '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
    ];

    for (int i = 0; i < contours.length; i++) {
      final contour = contours[i];
      
      // Extract character from contour bounds
      final characterImage = img.copyCrop(
        processedImage,
        x: contour.left,
        y: contour.top,
        width: contour.width,
        height: contour.height,
      );

      // Process the extracted character
      final finalImage = ImageProcessingService.preprocessImage(characterImage);
      final imageBytes = ImageProcessingService.imageToUint8List(finalImage);

      // Use a placeholder character or attempt simple recognition
      String detectedChar;
      if (i < commonChars.length) {
        detectedChar = commonChars[i];
      } else {
        detectedChar = '?'; // Unknown character
      }

      extractedChars.add(ExtractedCharacter(
        character: detectedChar,
        imageData: imageBytes,
        boundingBox: Rectangle(
          contour.left.toDouble(),
          contour.top.toDouble(),
          contour.width.toDouble(),
          contour.height.toDouble(),
        ),
        confidence: _calculateContourConfidence(characterImage),
      ));
    }

    return extractedChars;
  }

  /// Enhanced image preprocessing
  static img.Image _enhanceImage(img.Image image) {
    // Convert to grayscale
    var enhanced = img.grayscale(image);
    
    // Normalize brightness and contrast
    enhanced = img.normalize(enhanced, min: 0, max: 255);
    
    // Enhance contrast more aggressively
    enhanced = img.contrast(enhanced, contrast: 1.5);
    
    // Apply slight blur to reduce noise
    enhanced = img.gaussianBlur(enhanced, radius: 1);
    
    // Try multiple threshold approaches
    enhanced = _applyRobustThreshold(enhanced);
    
    // Light morphological operations to clean up
    enhanced = _morphologicalClosing(enhanced);
    
    return enhanced;
  }

  /// Apply robust thresholding with multiple methods
  static img.Image _applyRobustThreshold(img.Image image) {
    // Calculate image statistics
    int sum = 0;
    int count = 0;
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        sum += pixel.r.toInt();
        count++;
      }
    }
    
    final average = count > 0 ? sum / count : 128;
    
    // Use dynamic threshold based on image brightness
    int threshold;
    if (average > 180) {
      threshold = 200; // Bright image - higher threshold
    } else if (average > 120) {
      threshold = adaptiveThreshold; // Normal image
    } else {
      threshold = 100; // Dark image - lower threshold
    }
    
    final result = img.Image.from(image);
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final intensity = pixel.r.toInt();
        
        // Apply threshold
        final binaryValue = intensity < threshold ? 0 : 255;
        
        result.setPixel(x, y, img.ColorRgb8(binaryValue, binaryValue, binaryValue));
      }
    }
    
    return result;
  }

  /// Calculate improved cell bounds with overlap handling
  static CellBounds _calculateCellBounds(
    img.Image image,
    int row,
    int col,
    int gridRows,
    int gridCols,
    double cellWidth,
    double cellHeight,
  ) {
    // Add small margin to avoid grid lines
    final margin = 3;
    
    final x = ((col * cellWidth) + margin).round();
    final y = ((row * cellHeight) + margin).round();
    final width = (cellWidth - 2 * margin).round();
    final height = (cellHeight - 2 * margin).round();

    return CellBounds(
      x: x.clamp(0, image.width - 1),
      y: y.clamp(0, image.height - 1),
      width: width.clamp(1, image.width - x),
      height: height.clamp(1, image.height - y),
    );
  }

  /// Advanced content analysis
  static ContentInfo _analyzeContent(img.Image cellImage) {
    int darkPixels = 0;
    int totalPixels = cellImage.width * cellImage.height;
    
    int minX = cellImage.width;
    int minY = cellImage.height;
    int maxX = 0;
    int maxY = 0;
    
    for (int y = 0; y < cellImage.height; y++) {
      for (int x = 0; x < cellImage.width; x++) {
        final pixel = cellImage.getPixel(x, y);
        final intensity = pixel.r;
        
        if (intensity < adaptiveThreshold) {
          darkPixels++;
          minX = min(minX, x);
          minY = min(minY, y);
          maxX = max(maxX, x);
          maxY = max(maxY, y);
        }
      }
    }

    final density = darkPixels / totalPixels;
    final hasContent = darkPixels > minContentThreshold && density > minDensityThreshold;
    
    // Calculate confidence based on content characteristics
    double confidence = 0.0;
    if (hasContent) {
      final contentWidth = maxX - minX + 1;
      final contentHeight = maxY - minY + 1;
      final aspectRatio = contentWidth / contentHeight;
      
      // Good confidence if reasonable aspect ratio and density
      confidence = (density * 100).clamp(0.1, 1.0);
      
      // Bonus for reasonable aspect ratio
      if (aspectRatio > 0.3 && aspectRatio < 3.0) {
        confidence = min(confidence * 1.2, 1.0);
      }
    }

    return ContentInfo(
      hasContent: hasContent,
      confidence: confidence,
      contentBounds: Rectangle(minX, minY, maxX - minX, maxY - minY),
      density: density,
    );
  }

  /// Extract character from cell using content bounds
  static img.Image _extractCharacterFromCell(img.Image cellImage) {
    final contentInfo = _analyzeContent(cellImage);
    
    if (!contentInfo.hasContent) {
      return cellImage;
    }

    // Add padding around content
    final padding = 5;
    final bounds = contentInfo.contentBounds;
    
    final x = max(0, bounds.left - padding);
    final y = max(0, bounds.top - padding);
    final width = min(cellImage.width - x, bounds.width + 2 * padding);
    final height = min(cellImage.height - y, bounds.height + 2 * padding);

    return img.copyCrop(
      cellImage,
      x: x,
      y: y,
      width: width,
      height: height,
    );
  }

  /// Apply adaptive thresholding
  static img.Image _applyAdaptiveThreshold(img.Image image) {
    final result = img.Image.from(image);
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final intensity = pixel.r;
        
        // Use local threshold
        final localThreshold = _calculateLocalThreshold(image, x, y, 5);
        final binaryValue = intensity < localThreshold ? 0 : 255;
        
        result.setPixel(x, y, img.ColorRgb8(binaryValue, binaryValue, binaryValue));
      }
    }
    
    return result;
  }

  /// Calculate local threshold for adaptive processing
  static int _calculateLocalThreshold(img.Image image, int centerX, int centerY, int radius) {
    int sum = 0;
    int count = 0;
    
    for (int y = max(0, centerY - radius); y < min(image.height, centerY + radius + 1); y++) {
      for (int x = max(0, centerX - radius); x < min(image.width, centerX + radius + 1); x++) {
        final pixel = image.getPixel(x, y);
        sum += pixel.r.toInt();
        count++;
      }
    }
    
    return count > 0 ? (sum / count).round() - 10 : adaptiveThreshold; // Subtract bias
  }

  /// Morphological closing to connect broken characters
  static img.Image _morphologicalClosing(img.Image image) {
    // Dilation followed by erosion
    final dilated = _morphologicalDilation(image, morphologyKernel);
    return _morphologicalErosion(dilated, morphologyKernel);
  }

  /// Morphological dilation
  static img.Image _morphologicalDilation(img.Image image, int kernelSize) {
    final result = img.Image.from(image);
    
    for (int y = kernelSize; y < image.height - kernelSize; y++) {
      for (int x = kernelSize; x < image.width - kernelSize; x++) {
        int minValue = 255;
        
        // Check kernel area
        for (int ky = -kernelSize; ky <= kernelSize; ky++) {
          for (int kx = -kernelSize; kx <= kernelSize; kx++) {
            final pixel = image.getPixel(x + kx, y + ky);
            minValue = min(minValue, pixel.r.toInt());
          }
        }
        
        result.setPixel(x, y, img.ColorRgb8(minValue, minValue, minValue));
      }
    }
    
    return result;
  }

  /// Morphological erosion
  static img.Image _morphologicalErosion(img.Image image, int kernelSize) {
    final result = img.Image.from(image);
    
    for (int y = kernelSize; y < image.height - kernelSize; y++) {
      for (int x = kernelSize; x < image.width - kernelSize; x++) {
        int maxValue = 0;
        
        // Check kernel area
        for (int ky = -kernelSize; ky <= kernelSize; ky++) {
          for (int kx = -kernelSize; kx <= kernelSize; kx++) {
            final pixel = image.getPixel(x + kx, y + ky);
            maxValue = max(maxValue, pixel.r.toInt());
          }
        }
        
        result.setPixel(x, y, img.ColorRgb8(maxValue, maxValue, maxValue));
      }
    }
    
    return result;
  }

  /// Find connected components (approximation of contour detection)
  static List<Rectangle<int>> _findConnectedComponents(img.Image image) {
    final visited = List.generate(
      image.height,
      (i) => List.generate(image.width, (j) => false),
    );
    
    final components = <Rectangle<int>>[];
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        if (!visited[y][x]) {
          final pixel = image.getPixel(x, y);
          // Use lower threshold for dark pixel detection (more sensitive)
          if (pixel.r.toInt() < 200) { // More lenient - detect dark and gray pixels
            final bounds = _floodFill(image, visited, x, y);
            
            // Filter out very small noise but be more lenient
            if (bounds.width >= 2 && bounds.height >= 2 && 
                bounds.width < image.width * 0.8 && bounds.height < image.height * 0.8) {
              components.add(bounds);
            }
          }
        }
      }
    }
    
    return components;
  }

  /// Flood fill to find connected component bounds
  static Rectangle<int> _floodFill(
    img.Image image,
    List<List<bool>> visited,
    int startX,
    int startY,
  ) {
    final stack = <Point<int>>[];
    stack.add(Point(startX, startY));
    
    int minX = startX, maxX = startX;
    int minY = startY, maxY = startY;
    
    while (stack.isNotEmpty) {
      final point = stack.removeLast();
      final x = point.x;
      final y = point.y;
      
      if (x < 0 || x >= image.width || y < 0 || y >= image.height || visited[y][x]) {
        continue;
      }
      
      final pixel = image.getPixel(x, y);
      if (pixel.r.toInt() >= 200) { // Light pixel - more lenient threshold
        continue;
      }
      
      visited[y][x] = true;
      
      minX = min(minX, x);
      maxX = max(maxX, x);
      minY = min(minY, y);
      maxY = max(maxY, y);
      
      // Add neighbors
      stack.add(Point(x + 1, y));
      stack.add(Point(x - 1, y));
      stack.add(Point(x, y + 1));
      stack.add(Point(x, y - 1));
    }
    
    return Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
  }

  /// Calculate confidence for contour-based extraction
  static double _calculateContourConfidence(img.Image characterImage) {
    final contentInfo = _analyzeContent(characterImage);
    return contentInfo.confidence;
  }

  /// Validate extracted character quality
  static bool isValidCharacter(ExtractedCharacter character) {
    return character.confidence > 0.1 && 
           character.boundingBox.width > 5 && 
           character.boundingBox.height > 5;
  }

  /// Auto-detect grid structure
  static Map<String, int> detectGridStructure(img.Image image) {
    // Simple heuristic based on image dimensions
    final aspectRatio = image.width / image.height;
    
    if (aspectRatio > 2.5) {
      // Wide format - probably horizontal layout
      return {'rows': 5, 'cols': 15};
    } else if (aspectRatio < 0.8) {
      // Tall format - probably vertical layout
      return {'rows': 15, 'cols': 5};
    } else {
      // Standard format
      return {'rows': 6, 'cols': 13};
    }
  }
}