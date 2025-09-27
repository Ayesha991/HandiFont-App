import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../models/handwriting_sample.dart';

class HandwritingRendererService {
  static final Random _random = Random();
  
  // Page dimensions (A4 size in pixels at 300 DPI)
  static const double pageWidth = 2480;
  static const double pageHeight = 3508;
  
  /// Render text as handwriting using user's character samples
  static Future<List<Uint8List>> renderTextToHandwriting({
    required String text,
    required List<HandwritingSample> handwritingSamples,
    double fontSize = 16.0,
    double lineSpacing = 1.5,
    EdgeInsets margins = const EdgeInsets.all(50),
    int wordsPerLine = 8,
    bool useRandomVariation = true,
  }) async {
    // Create character map from samples
    final characterMap = <String, List<HandwritingSample>>{};
    for (final sample in handwritingSamples) {
      if (!characterMap.containsKey(sample.character)) {
        characterMap[sample.character] = [];
      }
      characterMap[sample.character]!.add(sample);
    }
    
    // Split text into words
    final words = text.split(' ');
    final pages = <Uint8List>[];
    
    // Calculate page layout
    final contentHeight = pageHeight - margins.top - margins.bottom;
    final lineHeight = fontSize * lineSpacing;
    final maxLinesPerPage = (contentHeight / lineHeight).floor();
    
    // Process words into pages
    int wordIndex = 0;
    
    while (wordIndex < words.length) {
      final page = await _renderPage(
        words: words,
        startWordIndex: wordIndex,
        characterMap: characterMap,
        fontSize: fontSize,
        lineSpacing: lineSpacing,
        margins: margins,
        wordsPerLine: wordsPerLine,
        maxLinesPerPage: maxLinesPerPage,
        useRandomVariation: useRandomVariation,
      );
      
      pages.add(page.pageImage);
      wordIndex = page.nextWordIndex;
    }
    
    return pages;
  }
  
  /// Render a single page
  static Future<PageResult> _renderPage({
    required List<String> words,
    required int startWordIndex,
    required Map<String, List<HandwritingSample>> characterMap,
    required double fontSize,
    required double lineSpacing,
    required EdgeInsets margins,
    required int wordsPerLine,
    required int maxLinesPerPage,
    required bool useRandomVariation,
  }) async {
    // Create page canvas
    final pageImage = img.Image(
      width: pageWidth.toInt(),
      height: pageHeight.toInt(),
    );
    
    // Fill with white background
    img.fill(pageImage, color: img.ColorRgb8(255, 255, 255));
    
    // Draw ruled lines (optional)
    _drawRuledLines(pageImage, margins, lineSpacing * fontSize);
    
    double currentX = margins.left;
    double currentY = margins.top + fontSize;
    int currentLine = 0;
    int wordIndex = startWordIndex;
    int wordsInCurrentLine = 0;
    
    while (wordIndex < words.length && currentLine < maxLinesPerPage) {
      final word = words[wordIndex];
      
      // Check if we need to start a new line
      if (wordsInCurrentLine >= wordsPerLine || 
          currentX + _estimateWordWidth(word, fontSize) > pageWidth - margins.right) {
        currentLine++;
        if (currentLine >= maxLinesPerPage) break;
        
        currentX = margins.left;
        currentY += lineSpacing * fontSize;
        wordsInCurrentLine = 0;
        
        // Add some natural line variation
        if (useRandomVariation) {
          currentX += _random.nextDouble() * 10 - 5; // ±5 pixels
          currentY += _random.nextDouble() * 4 - 2; // ±2 pixels
        }
      }
      
      // Render the word
      final wordResult = await _renderWord(
        word: word,
        characterMap: characterMap,
        fontSize: fontSize,
        useRandomVariation: useRandomVariation,
      );
      
      // Place word on page
      _placeImageOnPage(
        pageImage,
        wordResult,
        currentX.toInt(),
        currentY.toInt(),
      );
      
      // Move to next position
      currentX += wordResult.width + fontSize * 0.3; // Space between words
      wordsInCurrentLine++;
      wordIndex++;
      
      // Add some random variation to word spacing
      if (useRandomVariation) {
        currentX += _random.nextDouble() * 6 - 3; // ±3 pixels
      }
    }
    
    // Convert to bytes
    final pngBytes = img.encodePng(pageImage);
    
    return PageResult(
      pageImage: pngBytes,
      nextWordIndex: wordIndex,
    );
  }
  
  /// Render a single word using character samples
  static Future<img.Image> _renderWord({
    required String word,
    required Map<String, List<HandwritingSample>> characterMap,
    required double fontSize,
    required bool useRandomVariation,
  }) async {
    final characterImages = <img.Image>[];
    double totalWidth = 0;
    double maxHeight = fontSize;
    
    for (int i = 0; i < word.length; i++) {
      final char = word[i];
      final charImage = await _renderCharacter(
        character: char,
        characterMap: characterMap,
        fontSize: fontSize,
        useRandomVariation: useRandomVariation,
      );
      
      if (charImage != null) {
        characterImages.add(charImage);
        totalWidth += charImage.width;
        maxHeight = max(maxHeight, charImage.height.toDouble());
      } else {
        // Fallback for missing characters
        final fallbackImage = _createFallbackCharacter(char, fontSize);
        characterImages.add(fallbackImage);
        totalWidth += fallbackImage.width;
        maxHeight = max(maxHeight, fallbackImage.height.toDouble());
      }
      
      // Add letter spacing (except for last character)
      if (i < word.length - 1) {
        totalWidth += fontSize * 0.1;
      }
    }
    
    // Create word image
    final wordImage = img.Image(
      width: totalWidth.toInt(),
      height: maxHeight.toInt(),
    );
    
    // Fill with transparent background
    img.fill(wordImage, color: img.ColorRgba8(255, 255, 255, 0));
    
    // Place characters
    double currentX = 0;
    for (final charImage in characterImages) {
      _placeImageOnPage(
        wordImage,
        charImage,
        currentX.toInt(),
        (maxHeight - charImage.height) ~/ 2, // Center vertically
      );
      currentX += charImage.width + fontSize * 0.1;
    }
    
    return wordImage;
  }
  
  /// Render a single character from samples
  static Future<img.Image?> _renderCharacter({
    required String character,
    required Map<String, List<HandwritingSample>> characterMap,
    required double fontSize,
    required bool useRandomVariation,
  }) async {
    final samples = characterMap[character];
    if (samples == null || samples.isEmpty) {
      return null;
    }
    
    // Select a random sample for variation
    final sample = samples[_random.nextInt(samples.length)];
    
    // Decode the character image
    final charImage = img.decodeImage(sample.imageData);
    if (charImage == null) return null;
    
    // Scale to desired font size
    final scaleFactor = fontSize / 32.0; // Assuming samples are ~32px
    final scaledWidth = (charImage.width * scaleFactor).toInt();
    final scaledHeight = (charImage.height * scaleFactor).toInt();
    
    var scaled = img.copyResize(
      charImage,
      width: scaledWidth,
      height: scaledHeight,
      interpolation: img.Interpolation.cubic,
    );
    
    // Apply random variations if enabled
    if (useRandomVariation) {
      // Slight rotation (±2 degrees)
      final rotation = (_random.nextDouble() - 0.5) * 4 * pi / 180;
      if (rotation.abs() > 0.01) {
        scaled = img.copyRotate(scaled, angle: rotation);
      }
      
      // Slight scale variation (±5%)
      final scaleVariation = 0.95 + _random.nextDouble() * 0.1;
      if ((scaleVariation - 1.0).abs() > 0.02) {
        scaled = img.copyResize(
          scaled,
          width: (scaled.width * scaleVariation).toInt(),
          height: (scaled.height * scaleVariation).toInt(),
        );
      }
    }
    
    return scaled;
  }
  
  /// Create fallback character for missing samples
  static img.Image _createFallbackCharacter(String character, double fontSize) {
    final size = fontSize.toInt();
    final image = img.Image(width: size, height: size);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    
    // Draw a simple placeholder (could be improved with text rendering)
    img.drawRect(
      image,
      x1: 2,
      y1: 2,
      x2: size - 2,
      y2: size - 2,
      color: img.ColorRgb8(200, 200, 200),
    );
    
    return image;
  }
  
  /// Draw ruled lines on the page
  static void _drawRuledLines(img.Image page, EdgeInsets margins, double lineSpacing) {
    final lineColor = img.ColorRgb8(230, 230, 250); // Light blue
    
    double currentY = margins.top + lineSpacing;
    while (currentY < pageHeight - margins.bottom) {
      img.drawLine(
        page,
        x1: margins.left.toInt(),
        y1: currentY.toInt(),
        x2: (pageWidth - margins.right).toInt(),
        y2: currentY.toInt(),
        color: lineColor,
      );
      currentY += lineSpacing;
    }
  }
  
  /// Place an image on the page at the specified position
  static void _placeImageOnPage(img.Image page, img.Image source, int x, int y) {
    img.compositeImage(
      page,
      source,
      dstX: x,
      dstY: y,
      blend: img.BlendMode.alpha,
    );
  }
  
  /// Estimate the width of a word for layout purposes
  static double _estimateWordWidth(String word, double fontSize) {
    return word.length * fontSize * 0.6; // Rough approximation
  }
}

class PageResult {
  final Uint8List pageImage;
  final int nextWordIndex;
  
  PageResult({
    required this.pageImage,
    required this.nextWordIndex,
  });
}