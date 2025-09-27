import 'dart:typed_data';
import 'dart:math';

class ExtractedCharacter {
  final String character;
  final Uint8List imageData;
  final Rectangle<double> boundingBox;
  final double confidence;
  final Map<String, dynamic> metadata;

  ExtractedCharacter({
    required this.character,
    required this.imageData,
    required this.boundingBox,
    required this.confidence,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'character': character,
      'imageData': imageData.toList(),
      'boundingBox': {
        'left': boundingBox.left,
        'top': boundingBox.top,
        'width': boundingBox.width,
        'height': boundingBox.height,
      },
      'confidence': confidence,
      'metadata': metadata,
    };
  }

  factory ExtractedCharacter.fromJson(Map<String, dynamic> json) {
    final boundingBoxData = json['boundingBox'] as Map<String, dynamic>;
    
    return ExtractedCharacter(
      character: json['character'] as String,
      imageData: Uint8List.fromList((json['imageData'] as List).cast<int>()),
      boundingBox: Rectangle<double>(
        (boundingBoxData['left'] as num).toDouble(),
        (boundingBoxData['top'] as num).toDouble(),
        (boundingBoxData['width'] as num).toDouble(),
        (boundingBoxData['height'] as num).toDouble(),
      ),
      confidence: (json['confidence'] as num).toDouble(),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  ExtractedCharacter copyWith({
    String? character,
    Uint8List? imageData,
    Rectangle<double>? boundingBox,
    double? confidence,
    Map<String, dynamic>? metadata,
  }) {
    return ExtractedCharacter(
      character: character ?? this.character,
      imageData: imageData ?? this.imageData,
      boundingBox: boundingBox ?? this.boundingBox,
      confidence: confidence ?? this.confidence,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  String toString() {
    return 'ExtractedCharacter(character: $character, confidence: $confidence, bounds: $boundingBox)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExtractedCharacter &&
        other.character == character &&
        other.confidence == confidence &&
        other.boundingBox == boundingBox;
  }

  @override
  int get hashCode {
    return character.hashCode ^
        confidence.hashCode ^
        boundingBox.hashCode;
  }

  /// Check if this character extraction has acceptable quality
  bool get isHighQuality => confidence > 0.7;
  
  /// Check if this character extraction has medium quality
  bool get isMediumQuality => confidence > 0.4 && confidence <= 0.7;
  
  /// Check if this character extraction has low quality
  bool get isLowQuality => confidence <= 0.4;
  
  /// Get quality description
  String get qualityDescription {
    if (isHighQuality) return 'High';
    if (isMediumQuality) return 'Medium';
    return 'Low';
  }
  
  /// Get the area of the bounding box
  double get area => boundingBox.width * boundingBox.height;
  
  /// Get the aspect ratio of the character
  double get aspectRatio => boundingBox.width / boundingBox.height;
  
  /// Check if the character has reasonable dimensions
  bool get hasReasonableDimensions {
    return boundingBox.width > 5 && 
           boundingBox.height > 5 && 
           aspectRatio > 0.2 && 
           aspectRatio < 5.0;
  }
}