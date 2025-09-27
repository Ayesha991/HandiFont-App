import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;

class ImageProcessingService {
  static const int defaultSize = 128;
  static const double normalizationFactor = 255.0;

  /// Convert image to grayscale
  static img.Image convertToGrayscale(img.Image image) {
    return img.grayscale(image);
  }

  /// Resize image to specified dimensions
  static img.Image resizeImage(img.Image image, {int width = defaultSize, int height = defaultSize}) {
    return img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
  }

  /// Normalize pixel values to 0-1 range
  static List<double> normalizePixels(img.Image image) {
    final pixels = <double>[];
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final red = pixel.r;
        final green = pixel.g;
        final blue = pixel.b;
        
        // Convert to grayscale if not already
        final gray = (0.299 * red + 0.587 * green + 0.114 * blue);
        pixels.add(gray / normalizationFactor);
      }
    }
    
    return pixels;
  }

  /// Apply padding to center the character in the image
  static img.Image addPadding(img.Image image, {int padding = 10}) {
    final newWidth = image.width + (padding * 2);
    final newHeight = image.height + (padding * 2);
    
    final paddedImage = img.Image(
      width: newWidth,
      height: newHeight,
    );
    
    // Fill with white background
    img.fill(paddedImage, color: img.ColorRgb8(255, 255, 255));
    
    // Copy original image to center
    img.compositeImage(
      paddedImage,
      image,
      dstX: padding,
      dstY: padding,
    );
    
    return paddedImage;
  }

  /// Remove extra whitespace around the character
  static img.Image cropToContent(img.Image image, {int threshold = 240}) {
    int minX = image.width;
    int minY = image.height;
    int maxX = 0;
    int maxY = 0;
    
    // Find content bounds
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final gray = pixel.r; // Assuming grayscale
        
        if (gray < threshold) { // Dark pixel (content)
          minX = minX < x ? minX : x;
          minY = minY < y ? minY : y;
          maxX = maxX > x ? maxX : x;
          maxY = maxY > y ? maxY : y;
        }
      }
    }
    
    // If no content found, return original
    if (minX >= maxX || minY >= maxY) {
      return image;
    }
    
    // Add small margin
    final margin = 5;
    minX = (minX - margin).clamp(0, image.width - 1);
    minY = (minY - margin).clamp(0, image.height - 1);
    maxX = (maxX + margin).clamp(0, image.width - 1);
    maxY = (maxY + margin).clamp(0, image.height - 1);
    
    return img.copyCrop(
      image,
      x: minX,
      y: minY,
      width: maxX - minX + 1,
      height: maxY - minY + 1,
    );
  }

  /// Complete preprocessing pipeline
  static img.Image preprocessImage(img.Image originalImage) {
    // 1. Convert to grayscale
    var processedImage = convertToGrayscale(originalImage);
    
    // 2. Crop to content
    processedImage = cropToContent(processedImage);
    
    // 3. Add padding
    processedImage = addPadding(processedImage);
    
    // 4. Resize to standard size
    processedImage = resizeImage(processedImage);
    
    return processedImage;
  }

  /// Convert Uint8List to img.Image
  static img.Image? uint8ListToImage(Uint8List data) {
    return img.decodeImage(data);
  }

  /// Convert img.Image to Uint8List
  static Uint8List imageToUint8List(img.Image image, {img.ImageFormat format = img.ImageFormat.png}) {
    switch (format) {
      case img.ImageFormat.png:
        return Uint8List.fromList(img.encodePng(image));
      case img.ImageFormat.jpg:
        return Uint8List.fromList(img.encodeJpg(image));
      default:
        return Uint8List.fromList(img.encodePng(image));
    }
  }

  /// Convert Flutter Image to img.Image
  static Future<img.Image?> uiImageToImage(ui.Image uiImage) async {
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;
    
    final uint8List = byteData.buffer.asUint8List();
    return img.decodeImage(uint8List);
  }

  /// Apply threshold to create binary image
  static img.Image applyThreshold(img.Image image, {int threshold = 128}) {
    final binaryImage = img.Image.from(image);
    
    for (int y = 0; y < binaryImage.height; y++) {
      for (int x = 0; x < binaryImage.width; x++) {
        final pixel = binaryImage.getPixel(x, y);
        final gray = pixel.r; // Assuming grayscale
        
        final binaryValue = gray > threshold ? 255 : 0;
        binaryImage.setPixel(
          x, 
          y, 
          img.ColorRgb8(binaryValue, binaryValue, binaryValue),
        );
      }
    }
    
    return binaryImage;
  }

  /// Enhance contrast of the image
  static img.Image enhanceContrast(img.Image image, {double factor = 1.5}) {
    return img.contrast(image, contrast: factor);
  }

  /// Apply noise reduction
  static img.Image reduceNoise(img.Image image) {
    // Apply median filter for noise reduction
    return img.smooth(image, weight: 1.0);
  }

  /// Get image statistics
  static Map<String, dynamic> getImageStats(img.Image image) {
    int totalPixels = image.width * image.height;
    int darkPixels = 0;
    int lightPixels = 0;
    double totalBrightness = 0;
    
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final gray = pixel.r;
        
        totalBrightness += gray;
        if (gray < 128) {
          darkPixels++;
        } else {
          lightPixels++;
        }
      }
    }
    
    return {
      'width': image.width,
      'height': image.height,
      'totalPixels': totalPixels,
      'darkPixels': darkPixels,
      'lightPixels': lightPixels,
      'avgBrightness': totalBrightness / totalPixels,
      'contentRatio': darkPixels / totalPixels,
    };
  }
}