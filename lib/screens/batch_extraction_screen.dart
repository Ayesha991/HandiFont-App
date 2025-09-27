import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'dart:typed_data';
import '../providers/handwriting_provider.dart';
import '../models/handwriting_sample.dart';
import '../models/extracted_character.dart';
import '../services/character_extraction_service.dart';

class BatchExtractionScreen extends StatefulWidget {
  const BatchExtractionScreen({super.key});

  @override
  State<BatchExtractionScreen> createState() => _BatchExtractionScreenState();
}

class _BatchExtractionScreenState extends State<BatchExtractionScreen> {
  final ImagePicker _picker = ImagePicker();
  
  Uint8List? _selectedImage;
  List<ExtractedCharacter> _extractedCharacters = [];
  bool _isProcessing = false;
  double _processingProgress = 0.0;
  
  // Extraction settings
  int _gridRows = 6;
  int _gridCols = 13;
  bool _useAutoDetection = true;
  bool _useContourDetection = true; // Default to smart contour detection
  double _confidenceThreshold = 0.1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Character Extraction'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelpDialog,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInstructionsCard(),
            const SizedBox(height: 20),
            _buildImageSelectionCard(),
            if (_selectedImage != null) ...[
              const SizedBox(height: 20),
              _buildProcessingCard(),
            ],
            if (_extractedCharacters.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildResultsCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  'How to Use Batch Extraction',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInstructionStep(
              '1',
              'Write Your Characters',
              'Write letters and numbers clearly on white paper with good spacing',
              Icons.edit,
            ),
            _buildInstructionStep(
              '2',
              'Take a Photo',
              'Use good lighting and make sure all characters are visible',
              Icons.camera_alt,
            ),
            _buildInstructionStep(
              '3',
              'Automatic Detection',
              'The app will automatically find and extract your handwritten characters',
              Icons.auto_awesome,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/templates'),
                    icon: const Icon(Icons.download),
                    label: const Text('Download Template'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showTipsDialog,
                    icon: const Icon(Icons.tips_and_updates),
                    label: const Text('Tips & Tricks'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionStep(String number, String title, String description, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.deepPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: Colors.deepPurple),
                    const SizedBox(width: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSelectionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Your Handwriting Sample',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (_selectedImage == null) ...[
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!, width: 2, style: BorderStyle.solid),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No image selected',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                height: 300,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _selectedImage!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('From Gallery'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Character Extraction',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (_isProcessing) ...[
              const Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _processingProgress),
              const SizedBox(height: 8),
              Center(
                child: Text('Processing... ${(_processingProgress * 100).toInt()}%'),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Detection Method: ${_useContourDetection ? "Smart Contour" : "Grid-based"}'),
                        Text('Grid Size: $_gridRows × $_gridCols'),
                        Text('Auto-detection: ${_useAutoDetection ? "ON" : "OFF"}'),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _processImage,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Extract Characters'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Extracted Characters (${_extractedCharacters.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/font-generation'),
                  icon: const Icon(Icons.font_download),
                  label: const Text('Generate Font'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _extractedCharacters.length,
                itemBuilder: (context, index) {
                  final char = _extractedCharacters[index];
                  return _buildCharacterPreview(char);
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Quality Stats:',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            _buildQualityStats(),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterPreview(ExtractedCharacter character) {
    final qualityColor = character.confidence > 0.7 
        ? Colors.green 
        : character.confidence > 0.4 
            ? Colors.orange 
            : Colors.red;

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 8),
      child: Card(
        child: Column(
          children: [
            Container(
              height: 60,
              width: 60,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: qualityColor, width: 2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Image.memory(
                character.imageData,
                fit: BoxFit.contain,
              ),
            ),
            Text(
              character.character,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${(character.confidence * 100).toInt()}%',
              style: TextStyle(
                fontSize: 10,
                color: qualityColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityStats() {
    final highQuality = _extractedCharacters.where((c) => c.confidence > 0.7).length;
    final mediumQuality = _extractedCharacters.where((c) => c.confidence > 0.4 && c.confidence <= 0.7).length;
    final lowQuality = _extractedCharacters.where((c) => c.confidence <= 0.4).length;

    return Row(
      children: [
        _buildQualityStat('High', highQuality, Colors.green),
        const SizedBox(width: 16),
        _buildQualityStat('Medium', mediumQuality, Colors.orange),
        const SizedBox(width: 16),
        _buildQualityStat('Low', lowQuality, Colors.red),
      ],
    );
  }

  Widget _buildQualityStat(String label, int count, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 4),
        Text('$label: $count'),
      ],
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedImage = bytes;
          _extractedCharacters.clear();
        });
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  Future<void> _processImage() async {
    if (_selectedImage == null) return;

    setState(() {
      _isProcessing = true;
      _extractedCharacters.clear();
      _processingProgress = 0.0;
    });

    try {
      // Show progress
      setState(() => _processingProgress = 0.1);

      // Auto-detect grid structure if needed
      final image = img.decodeImage(_selectedImage!);
      if (image != null && _useAutoDetection) {
        final gridInfo = CharacterExtractionService.detectGridStructure(image);
        _gridRows = gridInfo['rows']!;
        _gridCols = gridInfo['cols']!;
      }

      setState(() => _processingProgress = 0.3);

      // Try different extraction methods
      List<ExtractedCharacter> characters;
      
      if (_useContourDetection) {
        // Use automatic contour-based detection (no expected characters needed)
        characters = await CharacterExtractionService.detectCharactersAutomatically(
          _selectedImage!,
        );
      } else {
        // Use grid-based extraction
        characters = await CharacterExtractionService.extractCharacters(
          _selectedImage!,
          gridRows: _gridRows,
          gridCols: _gridCols,
        );
      }

      setState(() => _processingProgress = 0.7);

      // If contour detection found nothing, try grid method as fallback
      if (characters.isEmpty && _useContourDetection) {
        setState(() => _processingProgress = 0.6);
        
        // Try grid-based extraction as fallback
        characters = await CharacterExtractionService.extractCharacters(
          _selectedImage!,
          gridRows: 4, // Smaller grid for fallback
          gridCols: 8,
        );
      }

      // Filter out low-quality characters
      final validCharacters = characters
          .where((char) => CharacterExtractionService.isValidCharacter(char))
          .where((char) => char.confidence >= _confidenceThreshold)
          .toList();

      setState(() => _processingProgress = 0.9);

      // Add to provider
      final provider = Provider.of<HandwritingProvider>(context, listen: false);
      int addedCount = 0;
      
      for (final char in validCharacters) {
        final sample = HandwritingSample(
          id: DateTime.now().millisecondsSinceEpoch.toString() + char.character + addedCount.toString(),
          character: char.character,
          imageData: char.imageData,
          createdAt: DateTime.now(),
          confidence: char.confidence,
          metadata: {
            'extraction_method': _useContourDetection ? 'contour' : 'grid',
            'grid_rows': _gridRows,
            'grid_cols': _gridCols,
            'bounding_box': {
              'x': char.boundingBox.left,
              'y': char.boundingBox.top,
              'width': char.boundingBox.width,
              'height': char.boundingBox.height,
            },
            'auto_detected': _useAutoDetection,
          },
        );
        provider.addSample(sample);
        addedCount++;
      }

      setState(() {
        _extractedCharacters = validCharacters;
        _processingProgress = 1.0;
      });

      if (validCharacters.isEmpty) {
        _showError('No characters could be detected!\n\nTips to improve detection:\n'
            '• Use black pen or pencil on white paper\n'
            '• Write characters larger and darker\n'
            '• Ensure good lighting without shadows\n'
            '• Make sure characters are well-spaced\n'
            '• Try adjusting the settings (gear icon)');
      } else {
        _showSuccess('Successfully extracted ${validCharacters.length} characters!\n'
            '${characters.length - validCharacters.length} low-quality characters were filtered out.');
        
        // Auto-navigate to font generation if we have enough characters
        if (provider.isDatasetReady) {
          _showSuccessDialog(validCharacters.length);
        }
      }
      
    } catch (e) {
      _showError('Failed to extract characters: $e\n\nTips:\n'
          '• Ensure good lighting and contrast\n'
          '• Try different detection methods\n'
          '• Adjust grid settings manually');
    } finally {
      setState(() => _isProcessing = false);
    }
  }



  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Extraction Settings'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Auto-detect Grid'),
                subtitle: const Text('Automatically detect grid structure'),
                value: _useAutoDetection,
                onChanged: (value) {
                  setDialogState(() => _useAutoDetection = value);
                },
              ),
              SwitchListTile(
                title: const Text('Smart Contour Detection'),
                subtitle: const Text('Use advanced contour detection'),
                value: _useContourDetection,
                onChanged: (value) {
                  setDialogState(() => _useContourDetection = value);
                },
              ),
              if (!_useAutoDetection) ...[
                ListTile(
                  title: Text('Grid Rows: $_gridRows'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          if (_gridRows > 1) {
                            setDialogState(() => _gridRows--);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          setDialogState(() => _gridRows++);
                        },
                      ),
                    ],
                  ),
                ),
                ListTile(
                  title: Text('Grid Columns: $_gridCols'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          if (_gridCols > 1) {
                            setDialogState(() => _gridCols--);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          setDialogState(() => _gridCols++);
                        },
                      ),
                    ],
                  ),
                ),
              ],
              ListTile(
                title: const Text('Quality Threshold'),
                subtitle: Slider(
                  value: _confidenceThreshold,
                  min: 0.0,
                  max: 1.0,
                  divisions: 10,
                  label: '${(_confidenceThreshold * 100).toInt()}%',
                  onChanged: (value) {
                    setDialogState(() => _confidenceThreshold = value);
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {}); // Update main UI
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help & Tips'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'For Best Results:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• Use white paper with black/dark ink'),
              Text('• Ensure even lighting without shadows'),
              Text('• Keep characters well-spaced in grid'),
              Text('• Write clearly and consistently'),
              Text('• Take photo straight-on (not angled)'),
              SizedBox(height: 16),
              Text(
                'Troubleshooting:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• If extraction fails, try Smart Contour Detection'),
              Text('• Adjust grid settings if characters are misaligned'),
              Text('• Lower quality threshold to include more characters'),
              Text('• Use better lighting or higher contrast'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showTipsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pro Tips'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📝 Writing Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• Write each character in the center of its cell'),
              Text('• Use consistent letter size and slant'),
              Text('• Don\'t let characters touch grid lines'),
              SizedBox(height: 12),
              Text('📷 Photo Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• Use good natural light or bright room lighting'),
              Text('• Hold camera steady and straight'),
              Text('• Fill the frame with your writing sample'),
              Text('• Avoid reflections and shadows'),
              SizedBox(height: 12),
              Text('⚙️ Settings Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• Try Smart Contour Detection for irregular layouts'),
              Text('• Use Auto-detect for standard grid formats'),
              Text('• Lower quality threshold if characters are missing'),
              Text('• Manually adjust grid if auto-detection fails'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Thanks!'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(int characterCount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🎉 Extraction Complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Successfully extracted $characterCount characters!'),
            const SizedBox(height: 16),
            const Text('Your dataset is now ready for font generation.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue Editing'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/font-generation');
            },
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
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}