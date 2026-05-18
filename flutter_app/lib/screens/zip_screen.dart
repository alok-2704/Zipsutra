import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class ZipScreen extends StatefulWidget {
  const ZipScreen({super.key});

  @override
  State<ZipScreen> createState() => _ZipScreenState();
}

class _ZipScreenState extends State<ZipScreen> {
  List<PlatformFile> selectedFiles = [];
  bool isCreatingZip = false;

  final TextEditingController zipNameController =
      TextEditingController(text: 'archive');

  String? selectedDirectory;
  bool showSaveOptions = false;

  Future<void> pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
    );

    if (result != null) {
      setState(() {
        selectedFiles = result.files;
      });
    }
  }

  Future<void> pickDirectory() async {
  const downloadsPath = '/storage/emulated/0/Download/ZipSutra';

  final directory = Directory(downloadsPath);

  if (!await directory.exists()) {
    await directory.create(recursive: true);
  }

  setState(() {
    selectedDirectory = directory.path;
  });
}

  Future<void> createZip() async {
    // First click on "Create ZIP" only reveals the save options.
    if (!showSaveOptions) {
      setState(() {
        showSaveOptions = true;
      });
      return;
    }

    if (selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select files first'),
        ),
      );
      return;
    }

    if (selectedDirectory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please choose a save location'),
        ),
      );
      return;
    }

    setState(() {
      isCreatingZip = true;
    });

    try {
      final archive = Archive();

      for (final file in selectedFiles) {
        if (file.path == null) continue;

        final bytes = await File(file.path!).readAsBytes();

        archive.addFile(
          ArchiveFile(
            file.name,
            bytes.length,
            bytes,
          ),
        );
      }

      String zipName = zipNameController.text.trim();

if (zipName.isEmpty) {
  zipName = 'archive';
}

if (!zipName.toLowerCase().endsWith('.zip')) {
  zipName += '.zip';
}

final directory = Directory(selectedDirectory!);

if (!await directory.exists()) {
  await directory.create(recursive: true);
}

final zipPath = '${directory.path}/$zipName';
// Create the folder if it doesn't exist.
if (!await directory.exists()) {
  await directory.create(recursive: true);
}

      final encoder = ZipEncoder();
      final zipData = encoder.encode(archive);

      final zipFile = File(zipPath);
      await zipFile.writeAsBytes(zipData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ZIP saved to:\n$zipPath'),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCreatingZip = false;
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
  void dispose() {
    zipNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create ZIP'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: pickFiles,
              icon: const Icon(Icons.attach_file),
              label: const Text('Select Files'),
            ),
            const SizedBox(height: 20),

            if (showSaveOptions) ...[
              TextField(
                controller: zipNameController,
                decoration: const InputDecoration(
                  labelText: 'ZIP File Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: pickDirectory,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Choose Save Location'),
                ),
              ),

              if (selectedDirectory != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Save to:\n$selectedDirectory',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),

              const SizedBox(height: 16),
            ],

            Expanded(
              child: selectedFiles.isEmpty
                  ? const Center(
                      child: Text('No files selected'),
                    )
                  : ListView.builder(
                      itemCount: selectedFiles.length,
                      itemBuilder: (context, index) {
                        final file = selectedFiles[index];

                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.insert_drive_file),
                            title: Text(file.name),
                            subtitle: Text(
                              formatFileSize(file.size),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isCreatingZip ? null : createZip,
                icon: isCreatingZip
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.folder_zip),
                label: Text(
                  isCreatingZip
                      ? 'Creating ZIP...'
                      : showSaveOptions
                          ? 'Save ZIP'
                          : 'Create ZIP',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}