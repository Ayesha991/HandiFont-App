import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import '../providers/handwriting_provider.dart';
import '../models/font_generation.dart';

class FontPreviewScreen extends StatefulWidget {
  final String? requestId;
  final GeneratedFont? font;

  const FontPreviewScreen({
    super.key,
    this.requestId,
    this.font,
  });

  @override
  State<FontPreviewScreen> createState() => _FontPreviewScreenState();
}

class _FontPreviewScreenState extends State<FontPreviewScreen> {
  final TextEditingController _previewController = TextEditingController();
  GeneratedFont? _currentFont;
  double _fontSize = 24.0;
  Color _textColor = Colors.black;
  
  final List<String> _sampleTexts = [
    'The quick brown fox jumps over the lazy dog',
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    'abcdefghijklmnopqrstuvwxyz',
    '0123456789',
    'Hello World! How are you today?',
    'Lorem ipsum dolor sit amet, consectetur adipiscing elit.',
    'My handwriting is now a digital font!',
    'This is a sample of my custom handwritten font.',
  ];

  @override
  void initState() {
    super.initState();
    _previewController.text = _sampleTexts[0];
    _loadFont();
  }

  void _loadFont() {
    final provider = Provider.of<HandwritingProvider>(context, listen: false);
    
    if (widget.font != null) {
      _currentFont = widget.font;
    } else if (widget.requestId != null) {
      // Find font by request ID
      _currentFont = provider.savedFonts
          .where((font) => font.requestId == widget.requestId)
          .firstOrNull;
    }
    
    if (_currentFont == null && provider.savedFonts.isNotEmpty) {
      _currentFont = provider.savedFonts.first;
    }
  }

  @override
  void dispose() {
    _previewController.dispose();
    super.dispose();
  }

  Future<void> _saveFont() async {
    if (_currentFont == null) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final fontFile = File('${directory.path}/${_currentFont!.fileName}');
      await fontFile.writeAsBytes(_currentFont!.fontData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Font saved to ${fontFile.path}'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'Open',
              textColor: Colors.white,
              onPressed: () => OpenFile.open(fontFile.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save font: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareFont() async {
    if (_currentFont == null) return;

    try {
      final directory = await getTemporaryDirectory();
      final fontFile = File('${directory.path}/${_currentFont!.fileName}');
      await fontFile.writeAsBytes(_currentFont!.fontData);

      await Share.shareXFiles(
        [XFile(fontFile.path)],
        text: 'Check out my custom handwriting font: ${_currentFont!.fontName}',
        subject: 'Custom Handwriting Font',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share font: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportAsPng() async {
    if (_currentFont == null) return;

    try {
      // TODO: Implement PNG export of preview text
      // This would require rendering the text with the custom font to an image
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PNG export feature coming soon!'),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export PNG: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showFontDetails() {
    if (_currentFont == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Font Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Name', _currentFont!.fontName),
            _buildDetailRow('Format', _currentFont!.format.toUpperCase()),
            _buildDetailRow('Size', _currentFont!.formattedSize),
            _buildDetailRow('Created', _formatDate(_currentFont!.createdAt)),
            _buildDetailRow('Characters', '${_currentFont!.supportedCharacters.length}'),
            if (_currentFont!.supportedCharacters.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Supported Characters:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                _currentFont!.supportedCharacters.join(' '),
                style: const TextStyle(fontSize: 12),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentFont?.fontName ?? 'Font Preview'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showFontDetails,
            tooltip: 'Font Details',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'save':
                  _saveFont();
                  break;
                case 'share':
                  _shareFont();
                  break;
                case 'export_png':
                  _exportAsPng();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'save',
                child: ListTile(
                  leading: Icon(Icons.save),
                  title: Text('Save Font'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'share',
                child: ListTile(
                  leading: Icon(Icons.share),
                  title: Text('Share Font'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export_png',
                child: ListTile(
                  leading: Icon(Icons.image),
                  title: Text('Export as PNG'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: _currentFont == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.font_download, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No font available for preview',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                _buildControlPanel(),
                Expanded(child: _buildPreviewArea()),
                _buildSampleTexts(),
              ],
            ),
      bottomNavigationBar: _currentFont != null ? _buildBottomActions() : null,
    );
  }

  Widget _buildControlPanel() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _previewController,
              decoration: const InputDecoration(
                labelText: 'Preview Text',
                hintText: 'Type text to preview with your font',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
              onChanged: (value) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Font Size: ${_fontSize.toInt()}'),
                      Slider(
                        value: _fontSize,
                        min: 12,
                        max: 72,
                        divisions: 60,
                        onChanged: (value) => setState(() => _fontSize = value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () => _showColorPicker(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _textColor,
                    minimumSize: const Size(60, 40),
                  ),
                  child: const Text(
                    'Color',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewArea() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Text(
          _previewController.text.isEmpty ? 'Type something to preview...' : _previewController.text,
          style: TextStyle(
            // Note: In a real implementation, you would load and use the custom font
            // For now, we'll use a handwriting-like font as placeholder
            fontFamily: 'Cursive',
            fontSize: _fontSize,
            color: _textColor,
            height: 1.5,
          ),
          textAlign: TextAlign.left,
        ),
      ),
    );
  }

  Widget _buildSampleTexts() {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sample Texts:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _sampleTexts.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(
                      _sampleTexts[index].length > 30
                          ? '${_sampleTexts[index].substring(0, 30)}...'
                          : _sampleTexts[index],
                    ),
                    onPressed: () {
                      _previewController.text = _sampleTexts[index];
                      setState(() {});
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _saveFont,
              icon: const Icon(Icons.save),
              label: const Text('Save Font'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _shareFont,
              icon: const Icon(Icons.share),
              label: const Text('Share'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Text Color'),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: _textColor,
            onColorChanged: (color) => setState(() => _textColor = color),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

// Simple color picker widget
class BlockPicker extends StatelessWidget {
  final Color pickerColor;
  final ValueChanged<Color> onColorChanged;

  const BlockPicker({
    super.key,
    required this.pickerColor,
    required this.onColorChanged,
  });

  @override
  Widget build(BuildContext context) {
    const colors = [
      Colors.black,
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.lightBlue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.lightGreen,
      Colors.lime,
      Colors.yellow,
      Colors.amber,
      Colors.orange,
      Colors.deepOrange,
      Colors.brown,
      Colors.grey,
      Colors.blueGrey,
    ];

    return Wrap(
      children: colors.map((color) {
        return GestureDetector(
          onTap: () => onColorChanged(color),
          child: Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: pickerColor == color ? Colors.white : Colors.transparent,
                width: 3,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}