import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../providers/handwriting_provider.dart';
import '../models/font_generation.dart';

class FontGenerationScreen extends StatefulWidget {
  const FontGenerationScreen({super.key});

  @override
  State<FontGenerationScreen> createState() => _FontGenerationScreenState();
}

class _FontGenerationScreenState extends State<FontGenerationScreen> {
  final TextEditingController _fontNameController = TextEditingController();
  bool _enhanceQuality = true;
  bool _styleTransfer = true;
  String _selectedModel = 'few_shot_font_generation';
  
  final List<Map<String, String>> _availableModels = [
    {
      'id': 'few_shot_font_generation',
      'name': 'Few-Shot Font Generation',
      'description': 'Fast generation from few samples'
    },
    {
      'id': 'deep_font',
      'name': 'DeepFont Style Transfer',
      'description': 'High-quality style transfer'
    },
    {
      'id': 'sketch_rnn',
      'name': 'SketchRNN',
      'description': 'Vector-based handwriting synthesis'
    },
  ];

  @override
  void initState() {
    super.initState();
    _fontNameController.text = 'MyHandwritingFont_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _fontNameController.dispose();
    super.dispose();
  }

  Future<void> _generateFont() async {
    if (_fontNameController.text.trim().isEmpty) {
      _showError('Please enter a font name');
      return;
    }

    final provider = Provider.of<HandwritingProvider>(context, listen: false);
    
    if (!provider.isDatasetReady) {
      _showError('Dataset is not ready. Please collect more handwriting samples.');
      return;
    }

    final parameters = {
      'model_type': _selectedModel,
      'enhance_quality': _enhanceQuality,
      'style_transfer': _styleTransfer,
      'output_format': 'ttf',
    };

    await provider.generateFont(_fontNameController.text.trim(), parameters: parameters);
    
    if (provider.error != null) {
      _showError(provider.error!);
    } else {
      _showSuccess('Font generation started! Check the progress below.');
    }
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
        title: const Text('Generate Font'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Consumer<HandwritingProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDatasetStatus(provider),
                const SizedBox(height: 24),
                _buildFontConfiguration(),
                const SizedBox(height: 24),
                _buildGenerationButton(provider),
                const SizedBox(height: 24),
                _buildGenerationHistory(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDatasetStatus(HandwritingProvider provider) {
    final stats = provider.getDatasetStats();
    final isReady = provider.isDatasetReady;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isReady ? Icons.check_circle : Icons.warning,
                  color: isReady ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  'Dataset Status',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStatRow('Total Samples', '${stats['totalSamples']}'),
            _buildStatRow('Completed Characters', '${stats['completedCharacters']}'),
            _buildStatRow('Missing Characters', '${stats['missingCharacters']}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: stats['completionPercentage'] / 100,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                isReady ? Colors.green : Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${stats['completionPercentage'].toStringAsFixed(1)}% Complete',
              style: TextStyle(
                color: isReady ? Colors.green : Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (!isReady) ...[
              const SizedBox(height: 8),
              Text(
                'Collect more samples to improve font quality. Minimum 80% completion recommended.',
                style: TextStyle(
                  color: Colors.orange[700],
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildFontConfiguration() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Font Configuration',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _fontNameController,
              decoration: const InputDecoration(
                labelText: 'Font Name',
                hintText: 'Enter a unique name for your font',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Generation Model',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._availableModels.map((model) => RadioListTile<String>(
              title: Text(model['name']!),
              subtitle: Text(model['description']!),
              value: model['id']!,
              groupValue: _selectedModel,
              onChanged: (value) {
                setState(() {
                  _selectedModel = value!;
                });
              },
            )),
            const SizedBox(height: 16),
            Text(
              'Options',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SwitchListTile(
              title: const Text('Enhanced Quality'),
              subtitle: const Text('Apply quality enhancement (slower)'),
              value: _enhanceQuality,
              onChanged: (value) {
                setState(() {
                  _enhanceQuality = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Style Transfer'),
              subtitle: const Text('Apply advanced style transfer'),
              value: _styleTransfer,
              onChanged: (value) {
                setState(() {
                  _styleTransfer = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerationButton(HandwritingProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: provider.isLoading ? null : _generateFont,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.purple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey,
        ),
        child: provider.isLoading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('Generating...'),
                ],
              )
            : const Text(
                'Generate Font',
                style: TextStyle(fontSize: 16),
              ),
      ),
    );
  }

  Widget _buildGenerationHistory(HandwritingProvider provider) {
    if (provider.generationHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generation History',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ...provider.generationHistory.map((request) => _buildHistoryItem(request, provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(FontGenerationRequest request, HandwritingProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: _buildStatusIcon(request.status),
        title: Text(request.fontName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Created: ${_formatDate(request.createdAt)}'),
            if (request.status == FontGenerationStatus.processing) ...[
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: request.progress,
                backgroundColor: Colors.grey[300],
              ),
              Text('${(request.progress * 100).toInt()}% complete'),
            ],
            if (request.errorMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                request.errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (request.status == FontGenerationStatus.processing)
              IconButton(
                icon: const Icon(Icons.cancel),
                onPressed: () => provider.cancelGeneration(request.id),
                tooltip: 'Cancel',
              ),
            if (request.status == FontGenerationStatus.completed)
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => _downloadFont(request.id),
                tooltip: 'Download',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon(FontGenerationStatus status) {
    switch (status) {
      case FontGenerationStatus.pending:
        return const Icon(Icons.schedule, color: Colors.orange);
      case FontGenerationStatus.processing:
        return const SpinKitRing(
          color: Colors.blue,
          size: 24,
          lineWidth: 3,
        );
      case FontGenerationStatus.completed:
        return const Icon(Icons.check_circle, color: Colors.green);
      case FontGenerationStatus.failed:
        return const Icon(Icons.error, color: Colors.red);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _downloadFont(String requestId) {
    Navigator.pushNamed(
      context,
      '/font-preview',
      arguments: {'requestId': requestId},
    );
  }
}