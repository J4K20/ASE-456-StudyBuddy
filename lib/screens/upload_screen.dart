import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:study_buddy/set_service.dart';

import 'set_viewer.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final TextEditingController _countController = TextEditingController(
    text: '10',
  );
  PlatformFile? _file;
  bool _converting = false;

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (file != null) {
        setState(() {
          _file = file;
        });
      }
    } catch (e) {
      _showError('Could not open the file: $e');
    }
  }

  Future<void> _convert() async {
    final parsed = int.tryParse(_countController.text);
    if (parsed == null) {
      _showError('Enter how many cards you want.');
      return;
    }
    final count = parsed.clamp(1, 20);
    final file = _file!;
    setState(() => _converting = true);
    try {
      final cards = await SetService.convertPdf(
        file.name,
        await file.readAsBytes(),
        count,
      );
      final title = file.name.replaceAll('.pdf', '');
      final setId = await SetService.createSet(title, false, cards);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SetViewerPage(setId: setId, title: title),
        ),
      );
    } catch (e) {
      _showError('Conversion failed: $e');
      if (mounted) setState(() => _converting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI PDF Converter')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.upload_file, size: 64, color: Colors.deepPurple),
              const SizedBox(height: 16),
              const Text(
                'Upload a PDF',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose lecture notes or a PDF to turn into flashcards.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _converting ? null : _pickFile,
                icon: const Icon(Icons.folder_open),
                label: const Text('Choose File'),
              ),
              const SizedBox(height: 8),
              Text(
                _file?.name ?? 'No file selected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _file == null ? Colors.grey : null,
                  fontStyle: _file == null ? FontStyle.italic : null,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _countController,
                  enabled: !_converting,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: 'Number of cards',
                    helperText: 'Between 1 and 20',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _file == null || _converting ? null : _convert,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _converting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Convert'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
