import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class ExtractZipScreen extends StatefulWidget {
  const ExtractZipScreen({super.key});

  @override
  State<ExtractZipScreen> createState() => _ExtractZipScreenState();
}

class _ExtractZipScreenState extends State<ExtractZipScreen> {
  PlatformFile? selectedZip;
  bool isExtracting = false;

  static const String defaultExtractDirectory =
      '/storage/emulated/0/Download/ZipSutra/Extracted';

  Future<void> pickZipFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        selectedZip = result.files.first;
      });
    }
  }

  Future<void> extractZip() async {
    if (selectedZip == null || selectedZip!.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a ZIP file first'),
        ),
      );
      return;
    }

    setState(() {
      isExtracting = true;
    });

    try {
      final bytes = await File(selectedZip!.path!).readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      final outputDir = Directory(defaultExtractDirectory);

      if (!await outputDir.exists()) {
        await outputDir.create(recursive: true);
      }

      for (final file in archive) {
        final filename = file.name;
        final outputPath = '${outputDir.path}/$filename';

        if (file.isFile) {
          final outFile = File(outputPath);
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(file.content as List<int>);
        } else {
          await Directory(outputPath).create(recursive: true);
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Extracted to:\n${outputDir.path}',
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isExtracting = false;
        });
      }
    }
  }

  String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Extract ZIP'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: pickZipFile,
              icon: const Icon(Icons.archive),
              label: const Text('Select ZIP File'),
            ),
            const SizedBox(height: 20),

            if (selectedZip != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.folder_zip),
                  title: Text(selectedZip!.name),
                  subtitle: Text(
                    formatFileSize(selectedZip!.size),
                  ),
                ),
              )
            else
              const Expanded(
                child: Center(
                  child: Text('No ZIP file selected'),
                ),
              ),

            if (selectedZip != null) const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isExtracting ? null : extractZip,
                icon: isExtracting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.unarchive),
                label: Text(
                  isExtracting
                      ? 'Extracting...'
                      : 'Extract ZIP',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}