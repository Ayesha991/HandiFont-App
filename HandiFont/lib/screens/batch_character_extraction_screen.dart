import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'dart:typed_data';
import '../models/handwriting_sample.dart';
import '../services/character_detection_service.dart';
import '../providers/handwriting_provider.dart';


class BatchCharacterExtractionScreen extends StatefulWidget {
  const BatchCharacterExtractionScreen({super.key});

  @override
  State<BatchCharacterExtractionScreen> createState() => _BatchCharacterExtractionScreenState();
}

class _BatchCharacterExtractionScreenState extends State<BatchCharacterExtractionScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  
  // Extraction settings
  bool _autoDetectCharacters = true;
  bool _useGridLayout = false;
  int _gridRows = 4;
  int _gridCols = 7;
  final TextEditingController _expectedTextController = TextEditingController();
  
  // Results
  List<HandwritingSample> _extractedSamples = [];
  bool _isProcessing = false;

  // Predefined templates
  final List<String> _commonTemplates = [
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    'abcdefghijklmnopqrstuvwxyz',
    '0123456789',
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
    'The quick brown fox jumps over the lazy dog',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initCamera();
    _expectedTextController.text = _commonTemplates[0];
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras!.first,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      // Camera not available - handled in UI
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _expectedTextController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final XFile photo = await _cameraController!.takePicture();
        final Uint8List imageData = await photo.readAsBytes();
        await _processImage(imageData);
      } catch (e) {
        _showError('Failed to capture photo: $e');
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final Uint8List imageData = await image.readAsBytes();
        await _processImage(imageData);
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  Future<void> _processImage(Uint8List imageData) async {
    setState(() {
      _isProcessing = true;
      _extractedSamples.clear();
    });

    try {
      List<HandwritingSample> samples;

      if (_useGridLayout) {
        // Use grid-based extraction
        samples = await CharacterDetectionService.detectGridLayout(
          imageData,
          rows: _gridRows,
          cols: _gridCols,
          expectedCharacters: _expectedTextController.text.trim().isEmpty 
              ? null 
              : _expectedTextController.text.trim(),
        );
      } else if (_autoDetectCharacters) {
        // Auto-detect characters
        samples = await CharacterDetectionService.extractCharactersFromImage(
          imageData,
          autoDetect: true,
        );
      } else {
        // Use expected text template
        samples = await CharacterDetectionService.extractCharactersFromImage(
          imageData,
          expectedText: _expectedTextController.text.trim(),
          autoDetect: false,
        );
      }

      setState(() {
        _extractedSamples = samples;
      });

      if (samples.isNotEmpty) {
        _showSuccess('Extracted ${samples.length} characters successfully!');
      } else {
        _showError('No characters detected. Try adjusting the image or settings.');
      }
    } catch (e) {
      _showError('Failed to process image: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _saveAllSamples() async {
    if (_extractedSamples.isEmpty) return;

    final provider = Provider.of<HandwritingProvider>(context, listen: false);
    
    for (final sample in _extractedSamples) {
      provider.addSample(sample);
    }

    _showSuccess('Saved ${_extractedSamples.length} character samples!');
    
    // Navigate to font generation if dataset is ready
    if (provider.isDatasetReady) {
      final shouldGenerate = await _showGenerateDialog();
      if (shouldGenerate == true) {
        Navigator.pushNamed(context, '/font-generation');
      }
    }
  }

  Future<bool?> _showGenerateDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dataset Complete!'),
        content: const Text(
          'Your dataset now has enough characters for font generation. '
          'Would you like to generate your font now?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Generate Font'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Character Extraction'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.description),
            onPressed: () => Navigator.pushNamed(context, '/templates'),
            tooltip: 'Templates',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.camera_alt), text: 'Capture'),
            Tab(icon: Icon(Icons.tune), text: 'Settings'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCaptureTab(),
                _buildSettingsTab(),
              ],
            ),
          ),
          if (_extractedSamples.isNotEmpty) _buildResultsSection(),
        ],
      ),
    );
  }

  Widget _buildCaptureTab() {
    return Column(
      children: [
        // Instructions
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Text(
                    'Instructions',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '• Write all characters on a single sheet\n'
                '• Use clear, well-spaced handwriting\n'
                '• Ensure good lighting and contrast\n'
                '• Keep the image straight and focused',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/templates'),
                child: Text(
                  '📄 Use our templates for better results',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue[700],
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Camera/Gallery buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _capturePhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('From Gallery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Camera preview or processing indicator
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _isProcessing
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Processing image...'),
                        Text('Detecting and extracting characters'),
                      ],
                    ),
                  )
                : _isCameraInitialized && _cameraController != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CameraPreview(_cameraController!),
                      )
                    : const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'Camera preview will appear here',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detection Method',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          RadioListTile<bool>(
            title: const Text('Auto-detect Characters'),
            subtitle: const Text('Automatically find and extract characters'),
            value: true,
            groupValue: _autoDetectCharacters && !_useGridLayout,
            onChanged: (value) {
              setState(() {
                _autoDetectCharacters = true;
                _useGridLayout = false;
              });
            },
          ),

          RadioListTile<bool>(
            title: const Text('Template-based Extraction'),
            subtitle: const Text('Extract based on expected character sequence'),
            value: false,
            groupValue: _autoDetectCharacters && !_useGridLayout,
            onChanged: (value) {
              setState(() {
                _autoDetectCharacters = false;
                _useGridLayout = false;
              });
            },
          ),

          RadioListTile<bool>(
            title: const Text('Grid Layout'),
            subtitle: const Text('Extract from practice sheet grid'),
            value: true,
            groupValue: _useGridLayout,
            onChanged: (value) {
              setState(() {
                _useGridLayout = value ?? false;
                _autoDetectCharacters = !_useGridLayout;
              });
            },
          ),

          const Divider(height: 32),

          if (!_autoDetectCharacters || _useGridLayout) ...[
            const Text(
              'Expected Characters',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _expectedTextController,
              decoration: const InputDecoration(
                hintText: 'Enter expected character sequence',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            const Text(
              'Common Templates:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _commonTemplates.map((template) {
                return ActionChip(
                  label: Text(
                    template.length > 20 ? '${template.substring(0, 20)}...' : template,
                  ),
                  onPressed: () {
                    setState(() {
                      _expectedTextController.text = template;
                    });
                  },
                );
              }).toList(),
            ),
          ],

          if (_useGridLayout) ...[
            const SizedBox(height: 24),
            const Text(
              'Grid Settings',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rows: $_gridRows'),
                      Slider(
                        value: _gridRows.toDouble(),
                        min: 2,
                        max: 10,
                        divisions: 8,
                        onChanged: (value) {
                          setState(() {
                            _gridRows = value.round();
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Columns: $_gridCols'),
                      Slider(
                        value: _gridCols.toDouble(),
                        min: 3,
                        max: 15,
                        divisions: 12,
                        onChanged: (value) {
                          setState(() {
                            _gridCols = value.round();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Text(
              'Total cells: ${_gridRows * _gridCols}',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Extracted Characters (${_extractedSamples.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton(
                  onPressed: _saveAllSamples,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save All'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _extractedSamples.length,
              itemBuilder: (context, index) {
                final sample = _extractedSamples[index];
                return Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 8, bottom: 16),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Image.memory(
                            sample.imageData,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sample.character,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}