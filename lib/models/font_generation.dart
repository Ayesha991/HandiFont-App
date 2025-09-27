import 'dart:typed_data';

enum FontGenerationStatus {
  pending,
  processing,
  completed,
  failed;

  bool get isCompleted => this == FontGenerationStatus.completed;
  bool get isProcessing => this == FontGenerationStatus.processing;
  bool get isFailed => this == FontGenerationStatus.failed;
}

class FontGenerationRequest {
  final String id;
  final String datasetId;
  final String fontName;
  final Map<String, dynamic> parameters;
  final DateTime createdAt;
  final FontGenerationStatus status;
  final String? errorMessage;
  final double progress;

  FontGenerationRequest({
    required this.id,
    required this.datasetId,
    required this.fontName,
    this.parameters = const {},
    required this.createdAt,
    this.status = FontGenerationStatus.pending,
    this.errorMessage,
    this.progress = 0.0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'datasetId': datasetId,
      'fontName': fontName,
      'parameters': parameters,
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
      'errorMessage': errorMessage,
      'progress': progress,
    };
  }

  factory FontGenerationRequest.fromJson(Map<String, dynamic> json) {
    return FontGenerationRequest(
      id: json['id'] as String,
      datasetId: json['datasetId'] as String,
      fontName: json['fontName'] as String,
      parameters: json['parameters'] as Map<String, dynamic>? ?? {},
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: FontGenerationStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => FontGenerationStatus.pending,
      ),
      errorMessage: json['errorMessage'] as String?,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
    );
  }

  FontGenerationRequest copyWith({
    String? id,
    String? datasetId,
    String? fontName,
    Map<String, dynamic>? parameters,
    DateTime? createdAt,
    FontGenerationStatus? status,
    String? errorMessage,
    double? progress,
  }) {
    return FontGenerationRequest(
      id: id ?? this.id,
      datasetId: datasetId ?? this.datasetId,
      fontName: fontName ?? this.fontName,
      parameters: parameters ?? this.parameters,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      progress: progress ?? this.progress,
    );
  }
}

class GeneratedFont {
  final String id;
  final String requestId;
  final String fontName;
  final Uint8List fontData;
  final String format; // 'ttf', 'otf', etc.
  final DateTime createdAt;
  final Map<String, dynamic> metadata;
  final List<String> supportedCharacters;

  GeneratedFont({
    required this.id,
    required this.requestId,
    required this.fontName,
    required this.fontData,
    required this.format,
    required this.createdAt,
    this.metadata = const {},
    this.supportedCharacters = const [],
  });

  String get fileName => '$fontName.$format';
  
  int get sizeInBytes => fontData.length;
  
  String get formattedSize {
    if (sizeInBytes < 1024) return '${sizeInBytes}B';
    if (sizeInBytes < 1024 * 1024) return '${(sizeInBytes / 1024).toStringAsFixed(1)}KB';
    return '${(sizeInBytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'requestId': requestId,
      'fontName': fontName,
      'fontData': fontData.toList(),
      'format': format,
      'createdAt': createdAt.toIso8601String(),
      'metadata': metadata,
      'supportedCharacters': supportedCharacters,
    };
  }

  factory GeneratedFont.fromJson(Map<String, dynamic> json) {
    return GeneratedFont(
      id: json['id'] as String,
      requestId: json['requestId'] as String,
      fontName: json['fontName'] as String,
      fontData: Uint8List.fromList((json['fontData'] as List).cast<int>()),
      format: json['format'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      supportedCharacters: (json['supportedCharacters'] as List?)?.cast<String>() ?? [],
    );
  }
}

class FontGenerationResponse {
  final bool success;
  final GeneratedFont? font;
  final String? errorMessage;
  final Map<String, dynamic> metadata;

  FontGenerationResponse({
    required this.success,
    this.font,
    this.errorMessage,
    this.metadata = const {},
  });

  factory FontGenerationResponse.success(GeneratedFont font) {
    return FontGenerationResponse(
      success: true,
      font: font,
    );
  }

  factory FontGenerationResponse.error(String message) {
    return FontGenerationResponse(
      success: false,
      errorMessage: message,
    );
  }

  factory FontGenerationResponse.fromJson(Map<String, dynamic> json) {
    return FontGenerationResponse(
      success: json['success'] as bool,
      font: json['font'] != null 
          ? GeneratedFont.fromJson(json['font'] as Map<String, dynamic>)
          : null,
      errorMessage: json['errorMessage'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'font': font?.toJson(),
      'errorMessage': errorMessage,
      'metadata': metadata,
    };
  }
}