import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:typed_data';
import 'dart:io';
import '../providers/handwriting_provider.dart';
import '../services/handwriting_renderer_service.dart';
import '../services/document_processor_service.dart';

class DocumentToHandwritingScreen extends StatefulWidget {
  const DocumentToHandwritingScreen({super.key});

  @override
  State<DocumentToHandwritingScreen> createState() => _DocumentToHandwritingScreenState();
}

class _DocumentToHandwritingScreenState extends State<DocumentToHandwritingScreen> {
  String? _selectedFilePath;
  String? _fileName;
  Uint8List? _selectedFileBytes;
  String _extractedText = '';
  bool _isProcessing = false;
  double _processingProgress = 0.0;
  List<Uint8List> _handwrittenPages = [];
  
  // Handwriting settings
  double _fontSize = 16.0;
  double _lineSpacing = 1.5;
  double _marginTop = 50.0;
  double _marginLeft = 50.0;
  double _marginRight = 50.0;
  double _marginBottom = 50.0;
  int _wordsPerLine = 8;
  bool _useRandomVariation = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document to Handwriting'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInstructionsCard(),
            const SizedBox(height: 20),
            _buildFileSelectionCard(),
            const SizedBox(height: 20),
            if (_extractedText.isNotEmpty) _buildTextPreviewCard(),
            const SizedBox(height: 20),
            if (_handwrittenPages.isNotEmpty) _buildResultsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.deepPurple),
                const SizedBox(width: 8),
                const Text(
                  'How it Works',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStep('1', 'Select Document', 'Choose PDF, Word, or text file from your device'),
            _buildStep('2', 'Extract Text', 'App automatically extracts all text content'),
            _buildStep('3', 'Convert to Handwriting', 'Text is rendered in your handwriting style'),
            _buildStep('4', 'Export Result', 'Save as PDF or images to share or print'),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(String number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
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
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileSelectionCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              _selectedFilePath != null ? Icons.check_circle : Icons.file_upload,
              size: 64,
              color: _selectedFilePath != null ? Colors.green : Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              _selectedFilePath != null ? 'File Selected:' : 'Select Document',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (_fileName != null) ...[
              const SizedBox(height: 8),
              Text(
                _fileName!,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Choose File'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (_selectedFilePath != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _processDocument,
                      icon: _isProcessing 
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.transform),
                      label: Text(_isProcessing ? 'Processing...' : 'Convert'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (_isProcessing) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _processingProgress,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTextPreviewCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Extracted Text Preview',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _extractedText,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Words: ${_extractedText.split(' ').length} | Characters: ${_extractedText.length}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Handwritten Pages',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Generated ${_handwrittenPages.length} page(s)',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _handwrittenPages.length,
                itemBuilder: (context, index) {
                  return Container(
                    width: 85,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                            ),
                            child: const Center(
                              child: Icon(Icons.description, size: 32, color: Colors.grey),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text(
                            'Page ${index + 1}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _exportAsPDF,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Export as PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _exportAsImages,
                    icon: const Icon(Icons.image),
                    label: const Text('Export as Images'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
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

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'doc', 'txt'],
        allowMultiple: false,
        withData: true, // Important for web - loads file data
      );

      if (result != null && result.files.single.bytes != null) {
        setState(() {
          _selectedFilePath = result.files.single.name; // Use name as identifier on web
          _fileName = result.files.single.name;
          _selectedFileBytes = result.files.single.bytes!; // Store file bytes
          _extractedText = '';
          _handwrittenPages.clear();
        });
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  Future<void> _processDocument() async {
    if (_selectedFilePath == null) return;

    setState(() {
      _isProcessing = true;
      _processingProgress = 0.0;
    });

    try {
      // Step 1: Extract text from document
      setState(() => _processingProgress = 0.2);
      
      print('Debug: Processing document - fileName: $_fileName, isWeb: $kIsWeb');
      print('Debug: File bytes length: ${_selectedFileBytes?.length ?? 0}');
      print('Debug: File path: $_selectedFilePath');
      
      if (kIsWeb && _selectedFileBytes != null) {
        // Use bytes for web platform
        print('Debug: Using bytes-based extraction for web');
        _extractedText = await DocumentProcessorService.extractTextFromBytes(_selectedFileBytes!, _fileName!);
      } else if (_selectedFilePath != null) {
        // Use file path for mobile/desktop platforms
        print('Debug: Using path-based extraction');
        _extractedText = await DocumentProcessorService.extractText(_selectedFilePath!);
      } else {
        throw Exception('No file selected or file data unavailable');
      }
      
      print('Debug: Extracted text length: ${_extractedText.length}');
      print('Debug: First 100 chars: ${_extractedText.length > 100 ? _extractedText.substring(0, 100) : _extractedText}');
      
      if (_extractedText.isEmpty) {
        throw Exception('No text could be extracted from the document');
      }

      setState(() {
        _processingProgress = 0.4;
      });

      // Step 2: Check if user has handwriting samples
      final provider = Provider.of<HandwritingProvider>(context, listen: false);
      final allSamples = provider.currentDataset?.samples ?? [];
      if (allSamples.isEmpty) {
        _showError('Please collect some handwriting samples first!\n\nGo to the character collection screen to create your handwriting style.');
        return;
      }

      // Step 3: Render text as handwriting
      setState(() => _processingProgress = 0.6);
      
      final pages = await HandwritingRendererService.renderTextToHandwriting(
        text: _extractedText,
        handwritingSamples: allSamples,
        fontSize: _fontSize,
        lineSpacing: _lineSpacing,
        margins: EdgeInsets.only(
          top: _marginTop,
          left: _marginLeft,
          right: _marginRight,
          bottom: _marginBottom,
        ),
        wordsPerLine: _wordsPerLine,
        useRandomVariation: _useRandomVariation,
      );

      setState(() {
        _handwrittenPages = pages;
        _processingProgress = 1.0;
      });

      _showSuccess('Successfully converted document to handwriting!\n${pages.length} pages generated.');

    } catch (e) {
      _showError('Failed to process document: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _exportAsPDF() async {
    if (_handwrittenPages.isEmpty) return;
    
    try {
      // Create PDF document
      final pdf = pw.Document();
      
      for (final pageImage in _handwrittenPages) {
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Center(
                child: pw.Image(
                  pw.MemoryImage(pageImage),
                  fit: pw.BoxFit.contain,
                ),
              );
            },
          ),
        );
      }
      
      // Save PDF
      final bytes = await pdf.save();
      final fileName = 'handwritten_${DateTime.now().millisecondsSinceEpoch}.pdf';
      
      // Use share_plus to save/share the file
      final tempDir = Directory.systemTemp;
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);
      
      _showSuccess('PDF exported successfully! Check your downloads folder.');
      
    } catch (e) {
      _showError('Failed to export PDF: $e');
    }
  }

  Future<void> _exportAsImages() async {
    if (_handwrittenPages.isEmpty) return;
    
    try {
      final tempDir = Directory.systemTemp;
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      
      for (int i = 0; i < _handwrittenPages.length; i++) {
        final fileName = 'handwritten_page_${i + 1}_$timestamp.png';
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsBytes(_handwrittenPages[i]);
      }
      
      _showSuccess('${_handwrittenPages.length} images exported successfully! Check your downloads folder.');
      
    } catch (e) {
      _showError('Failed to export images: $e');
    }
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Handwriting Settings'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSliderSetting(
                  'Font Size',
                  _fontSize,
                  8.0,
                  32.0,
                  (value) => setDialogState(() => _fontSize = value),
                ),
                _buildSliderSetting(
                  'Line Spacing',
                  _lineSpacing,
                  1.0,
                  3.0,
                  (value) => setDialogState(() => _lineSpacing = value),
                ),
                _buildSliderSetting(
                  'Words Per Line',
                  _wordsPerLine.toDouble(),
                  4.0,
                  15.0,
                  (value) => setDialogState(() => _wordsPerLine = value.round()),
                ),
                SwitchListTile(
                  title: const Text('Random Variation'),
                  subtitle: const Text('Add natural handwriting variations'),
                  value: _useRandomVariation,
                  onChanged: (value) => setDialogState(() => _useRandomVariation = value),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderSetting(String label, double value, double min, double max, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${value.toStringAsFixed(1)}'),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) * 2).round(),
          onChanged: onChanged,
        ),
      ],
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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }


}