import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

class HandwritingTemplateScreen extends StatefulWidget {
  const HandwritingTemplateScreen({super.key});

  @override
  State<HandwritingTemplateScreen> createState() => _HandwritingTemplateScreenState();
}

class _HandwritingTemplateScreenState extends State<HandwritingTemplateScreen> {
  String _selectedTemplate = 'alphabet';
  
  final Map<String, Map<String, dynamic>> _templates = {
    'alphabet': {
      'title': 'Alphabet Template',
      'subtitle': 'Uppercase and lowercase letters',
      'characters': 'ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz',
      'rows': 4,
      'cols': 13,
    },
    'numbers': {
      'title': 'Numbers Template',
      'subtitle': 'Digits 0-9 with punctuation',
      'characters': '0123456789.,!?;:\'"()-',
      'rows': 3,
      'cols': 7,
    },
    'complete': {
      'title': 'Complete Character Set',
      'subtitle': 'All letters, numbers, and basic punctuation',
      'characters': 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?;:\'"()-',
      'rows': 8,
      'cols': 12,
    },
    'custom': {
      'title': 'Custom Template',
      'subtitle': 'Create your own character set',
      'characters': '',
      'rows': 4,
      'cols': 10,
    },
  };

  final TextEditingController _customTextController = TextEditingController();

  @override
  void dispose() {
    _customTextController.dispose();
    super.dispose();
  }

  Future<void> _generatePrintableTemplate() async {
    final template = _templates[_selectedTemplate]!;
    String characters = _selectedTemplate == 'custom' 
        ? _customTextController.text 
        : template['characters'];
    
    if (characters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter characters for custom template'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Show download dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Template Generated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 16),
            const Text('Your handwriting template is ready!'),
            const SizedBox(height: 8),
            Text(
              'Characters: ${characters.replaceAll('\n', ' ').length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/batch-extraction');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Start Extraction'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Handwriting Templates'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showInstructions,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInstructionCard(),
                  const SizedBox(height: 24),
                  _buildTemplateSelection(),
                  const SizedBox(height: 24),
                  _buildTemplatePreview(),
                ],
              ),
            ),
          ),
          _buildBottomActions(),
        ],
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  'How to Use Templates',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '1. Choose a template below\n'
              '2. Print or display the template on your device\n'
              '3. Write each character clearly in the designated spaces\n'
              '4. Take a photo or scan the completed template\n'
              '5. Use batch extraction to automatically detect all characters',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Template',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._templates.entries.map((entry) {
          final key = entry.key;
          final template = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: RadioListTile<String>(
              title: Text(template['title']),
              subtitle: Text(template['subtitle']),
              value: key,
              groupValue: _selectedTemplate,
              onChanged: (value) {
                setState(() {
                  _selectedTemplate = value!;
                });
              },
              secondary: Icon(_getTemplateIcon(key)),
            ),
          );
        }),
        
        if (_selectedTemplate == 'custom') ...[
          const SizedBox(height: 16),
          TextField(
            controller: _customTextController,
            decoration: const InputDecoration(
              labelText: 'Custom Characters',
              hintText: 'Enter the characters you want to practice',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
            onChanged: (value) => setState(() {}),
          ),
        ],
      ],
    );
  }

  Widget _buildTemplatePreview() {
    final template = _templates[_selectedTemplate]!;
    String characters = _selectedTemplate == 'custom' 
        ? _customTextController.text 
        : template['characters'];
    
    if (characters.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Template Preview',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Grid: ${template['rows']} rows × ${template['cols']} columns',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                _buildGridPreview(characters, template['rows'], template['cols']),
                const SizedBox(height: 16),
                Text(
                  'Total characters: ${characters.replaceAll('\n', '').length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGridPreview(String characters, int rows, int cols) {
    final charList = characters.replaceAll('\n', '').split('');
    
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: List.generate(rows, (row) {
          return Row(
            children: List.generate(cols, (col) {
              final index = row * cols + col;
              final char = index < charList.length ? charList[index] : '';
              
              return Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Center(
                    child: Text(
                      char,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _generatePrintableTemplate,
              icon: const Icon(Icons.print),
              label: const Text('Generate Template'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/batch-extraction'),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Skip to Batch Extraction'),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getTemplateIcon(String key) {
    switch (key) {
      case 'alphabet':
        return Icons.abc;
      case 'numbers':
        return Icons.numbers;
      case 'complete':
        return Icons.grid_view;
      case 'custom':
        return Icons.edit;
      default:
        return Icons.description;
    }
  }

  void _showInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Template Instructions'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'For Best Results:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• Use a black pen or pencil'),
              Text('• Write clearly and consistently'),
              Text('• Keep characters centered in their boxes'),
              Text('• Ensure good lighting when photographing'),
              Text('• Hold camera straight and steady'),
              SizedBox(height: 16),
              Text(
                'Template Types:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• Alphabet: Basic letters A-Z, a-z'),
              Text('• Numbers: Digits 0-9 plus punctuation'),
              Text('• Complete: All characters for full font'),
              Text('• Custom: Your own character selection'),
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
}