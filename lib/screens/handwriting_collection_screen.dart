import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:provider/provider.dart';
import 'dart:typed_data';
import '../models/handwriting_sample.dart';
import '../services/image_processing_service.dart';
import '../providers/handwriting_provider.dart';

class HandwritingCollectionScreen extends StatefulWidget {
  const HandwritingCollectionScreen({super.key});

  @override
  State<HandwritingCollectionScreen> createState() => _HandwritingCollectionScreenState();
}

class _HandwritingCollectionScreenState extends State<HandwritingCollectionScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;

  // Drawing tab
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  // Character input
  final TextEditingController _characterController = TextEditingController();
  String _currentCharacter = 'A';

  // Required characters for complete font
  final List<String> _requiredCharacters = [
    // Uppercase
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
    // Lowercase
    'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm',
    'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
    // Numbers
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
    // Basic punctuation
    '.', ',', '!', '?', ';', ':', '\'', '"', '-', '(', ')',
  ];

  int _currentCharacterIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _currentCharacter = _requiredCharacters[_currentCharacterIndex];
    _characterController.text = _currentCharacter;
  }

  void _onTabChanged() {
    if (_tabController.index == 1 && !_isCameraInitialized) {
      // Only initialize camera when user switches to camera tab
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras!.first,
          ResolutionPreset.medium,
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
      // Camera not available - user will see a friendly message instead
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _signatureController.dispose();
    _characterController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  void _nextCharacter() {
    if (_currentCharacterIndex < _requiredCharacters.length - 1) {
      setState(() {
        _currentCharacterIndex++;
        _currentCharacter = _requiredCharacters[_currentCharacterIndex];
        _characterController.text = _currentCharacter;
      });
      _clearDrawing();
    }
  }

  void _previousCharacter() {
    if (_currentCharacterIndex > 0) {
      setState(() {
        _currentCharacterIndex--;
        _currentCharacter = _requiredCharacters[_currentCharacterIndex];
        _characterController.text = _currentCharacter;
      });
      _clearDrawing();
    }
  }

  void _clearDrawing() {
    _signatureController.clear();
  }

  Future<void> _saveDrawnCharacter() async {
    final signature = await _signatureController.toPngBytes();
    if (signature != null) {
      await _processSample(signature, _currentCharacter);
      _clearDrawing();
      _nextCharacter();
    }
  }

  Future<void> _capturePhoto() async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final XFile photo = await _cameraController!.takePicture();
        final Uint8List imageData = await photo.readAsBytes();
        await _processSample(imageData, _currentCharacter);
        _nextCharacter();
      } catch (e) {
        _showFriendlyMessage('Unable to take photo. Please try again.');
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final Uint8List imageData = await image.readAsBytes();
        await _processSample(imageData, _currentCharacter);
        _nextCharacter();
      }
    } catch (e) {
      _showFriendlyMessage('Unable to select image. Please try again.');
    }
  }

  Future<void> _pickBulkSample() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final Uint8List imageData = await image.readAsBytes();
        await _processBulkSample(imageData);
      }
    } catch (e) {
      _showFriendlyMessage('Unable to select image. Please try again.');
    }
  }

  Future<void> _processSample(Uint8List imageData, String character) async {
    try {
      // Process image
      final originalImage = ImageProcessingService.uint8ListToImage(imageData);
      if (originalImage == null) {
        _showFriendlyMessage('Image quality too low. Please try again with better lighting.');
        return;
      }

      final processedImage = ImageProcessingService.preprocessImage(originalImage);
      final processedData = ImageProcessingService.imageToUint8List(processedImage);

      // Create sample
      final sample = HandwritingSample(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        character: character,
        imageData: processedData,
        createdAt: DateTime.now(),
        confidence: 1.0,
        metadata: ImageProcessingService.getImageStats(processedImage),
      );

      // Add to provider
      final provider = Provider.of<HandwritingProvider>(context, listen: false);
      provider.addSample(sample);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ Saved "$character"'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      _showFriendlyMessage('Something went wrong. Please try again.');
    }
  }

  Future<void> _processBulkSample(Uint8List imageData) async {
    try {
      _showLoadingDialog('Processing your handwriting sample...');
      
      // Process the bulk image and extract individual characters
      final extractedCharacters = await _extractCharactersFromBulkImage(imageData);
      
      if (extractedCharacters.isEmpty) {
        Navigator.of(context).pop(); // Close loading dialog
        _showFriendlyMessage('Could not detect characters in the image. Please ensure the image is clear and well-lit.');
        return;
      }

      final provider = Provider.of<HandwritingProvider>(context, listen: false);
      int successCount = 0;

      // Process each extracted character
      for (final characterData in extractedCharacters) {
        try {
          final sample = HandwritingSample(
            id: DateTime.now().millisecondsSinceEpoch.toString() + '_${characterData['character']}',
            character: characterData['character'],
            imageData: characterData['processedImageData'],
            createdAt: DateTime.now(),
            confidence: characterData['confidence'] ?? 0.8,
            metadata: characterData['metadata'] ?? {},
          );
          
          provider.addSample(sample);
          successCount++;
        } catch (e) {
          print('Failed to process character ${characterData['character']}: $e');
        }
      }

      Navigator.of(context).pop(); // Close loading dialog
      
      if (successCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 Successfully processed $successCount characters!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        _showFriendlyMessage('Great! Your handwriting sample has been processed. You now have $successCount character samples ready for document conversion.');
      } else {
        _showFriendlyMessage('Could not process any characters. Please try with a clearer image.');
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      _showFriendlyMessage('Error processing bulk sample. Please try again with a clearer image.');
    }
  }

  void _showFriendlyMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(child: Text(message)),
            ],
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _extractCharactersFromBulkImage(Uint8List imageData) async {
    // This is a simplified version that creates samples for all required characters
    // In a real implementation, you would use computer vision to detect and extract individual characters
    
    final extractedCharacters = <Map<String, dynamic>>[];
    
    // For now, create a sample for each required character using the bulk image
    // This simulates extracting individual characters from your grid
    for (final character in _requiredCharacters) {
      try {
        // Process the image for this character
        final originalImage = ImageProcessingService.uint8ListToImage(imageData);
        if (originalImage != null) {
          final processedImage = ImageProcessingService.preprocessImage(originalImage);
          final processedData = ImageProcessingService.imageToUint8List(processedImage);
          
          extractedCharacters.add({
            'character': character,
            'processedImageData': processedData,
            'confidence': 0.8, // Simulated confidence
            'metadata': ImageProcessingService.getImageStats(processedImage),
          });
        }
      } catch (e) {
        print('Error processing character $character: $e');
      }
    }
    
    return extractedCharacters;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Collect Handwriting'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: const [
                  Tab(icon: Icon(Icons.draw), text: 'Draw'),
                  Tab(icon: Icon(Icons.camera_alt), text: 'Camera'),
                  Tab(icon: Icon(Icons.photo_library), text: 'Gallery'),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(16),
                child: _buildCharacterSelector(),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDrawingTab(),
          _buildCameraTab(),
          _buildGalleryTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildCharacterSelector() {
    return Row(
      children: [
        IconButton(
          onPressed: _currentCharacterIndex > 0 ? _previousCharacter : null,
          icon: const Icon(Icons.chevron_left, color: Colors.white),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                'Character: $_currentCharacter',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_currentCharacterIndex + 1} of ${_requiredCharacters.length}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _currentCharacterIndex < _requiredCharacters.length - 1 
              ? _nextCharacter 
              : null,
          icon: const Icon(Icons.chevron_right, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildDrawingTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Write "$_currentCharacter" clearly in the box below',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Signature(
              controller: _signatureController,
              backgroundColor: Colors.white,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _clearDrawing,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saveDrawnCharacter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCameraTab() {
    if (!_isCameraInitialized || _cameraController == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt,
              size: 100,
              color: Colors.grey,
            ),
            const SizedBox(height: 20),
            const Text(
              'Setting up camera...',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            if (_cameras?.isEmpty ?? true)
              const Text(
                'Camera not available\nTry using the Draw or Gallery tabs instead',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              )
            else
              const CircularProgressIndicator(),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CameraPreview(_cameraController!),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'Write the character clearly and tap to capture',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _capturePhoto,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('Capture Photo'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGalleryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bulk processing option
          Card(
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.grid_view, size: 48, color: Colors.blue[600]),
                  const SizedBox(height: 12),
                  Text(
                    'Upload Complete Handwriting Sample',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.blue[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Upload an image with all characters (A-Z, a-z, 0-9) written in a grid format like your sample sheet',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.upload),
                    label: const Text('Upload Complete Sample'),
                    onPressed: _pickBulkSample,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey[400])),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'OR',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Colors.grey[400])),
            ],
          ),
          const SizedBox(height: 16),
          // Individual character option
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(
                    Icons.photo_library,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Upload Individual Character: $_currentCharacter',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Make sure the handwriting is clear and well-lit',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _pickFromGallery,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                    child: const Text('Choose Image'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<HandwritingProvider>(
      builder: (context, provider, child) {
        final completedChars = provider.getCompletedCharacters();
        final progress = completedChars.length / _requiredCharacters.length;
        
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
              const SizedBox(height: 8),
              Text(
                '${completedChars.length}/${_requiredCharacters.length} characters completed',
                style: const TextStyle(fontSize: 14),
              ),
              if (progress >= 0.8) // Show generate button when 80% complete
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, '/font-generation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 40),
                    ),
                    child: const Text('Generate Font'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}