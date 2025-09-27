import 'dart:typed_data';

class HandwritingSample {
  final String id;
  final String character;
  final Uint8List imageData;
  final DateTime createdAt;
  final double confidence;
  final Map<String, dynamic> metadata;

  HandwritingSample({
    required this.id,
    required this.character,
    required this.imageData,
    required this.createdAt,
    this.confidence = 1.0,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'character': character,
      'imageData': imageData.toList(),
      'createdAt': createdAt.toIso8601String(),
      'confidence': confidence,
      'metadata': metadata,
    };
  }

  factory HandwritingSample.fromJson(Map<String, dynamic> json) {
    return HandwritingSample(
      id: json['id'] as String,
      character: json['character'] as String,
      imageData: Uint8List.fromList((json['imageData'] as List).cast<int>()),
      createdAt: DateTime.parse(json['createdAt'] as String),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 1.0,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  HandwritingSample copyWith({
    String? id,
    String? character,
    Uint8List? imageData,
    DateTime? createdAt,
    double? confidence,
    Map<String, dynamic>? metadata,
  }) {
    return HandwritingSample(
      id: id ?? this.id,
      character: character ?? this.character,
      imageData: imageData ?? this.imageData,
      createdAt: createdAt ?? this.createdAt,
      confidence: confidence ?? this.confidence,
      metadata: metadata ?? this.metadata,
    );
  }
}

class HandwritingDataset {
  final String id;
  final String name;
  final List<HandwritingSample> samples;
  final DateTime createdAt;
  final Map<String, List<HandwritingSample>> characterMap;

  HandwritingDataset({
    required this.id,
    required this.name,
    required this.samples,
    required this.createdAt,
  }) : characterMap = _buildCharacterMap(samples);

  static Map<String, List<HandwritingSample>> _buildCharacterMap(
      List<HandwritingSample> samples) {
    final Map<String, List<HandwritingSample>> map = {};
    for (final sample in samples) {
      map.putIfAbsent(sample.character, () => []).add(sample);
    }
    return map;
  }

  List<String> get availableCharacters => characterMap.keys.toList();
  
  int get totalSamples => samples.length;
  
  bool get isComplete {
    // Check if we have samples for all required characters
    const requiredChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return requiredChars.split('').every((char) => characterMap.containsKey(char));
  }

  List<String> get missingCharacters {
    const requiredChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return requiredChars.split('').where((char) => !characterMap.containsKey(char)).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'samples': samples.map((s) => s.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory HandwritingDataset.fromJson(Map<String, dynamic> json) {
    return HandwritingDataset(
      id: json['id'] as String,
      name: json['name'] as String,
      samples: (json['samples'] as List)
          .map((s) => HandwritingSample.fromJson(s as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}