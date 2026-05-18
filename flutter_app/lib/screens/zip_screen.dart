import 'dart:io';

import 'package:archive/archive.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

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

  // Default save folder if the user doesn't choose one.
  static const String defaultSaveDirectory =
      '/storage/emulated/0/Download/ZipSutra';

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
    final directory = await FilePicker.platform.getDirectoryPath();

    if (directory != null) {
      selectedDirectory = directory;
    }
  }

  Future<void> createZip() async {
    if (selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select files first'),
        ),
      );
      return;
    }

    // Reset defaults each time dialog opens.
    zipNameController.text = 'archive';
    selectedDirectory = null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create ZIP'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: zipNameController,
                      decoration: const InputDecoration(
                        labelText: 'ZIP File Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await pickDirectory();
                          setDialogState(() {});
                        },
                        icon: const Icon(Icons.folder_open),
                        label: const Text('Choose Save Location'),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      selectedDirectory == null
                          ? 'Default: Download/ZipSutra'
                          : 'Save to:\n$selectedDirectory',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await performZipCreation();
                  },
                  child: const Text('Save ZIP'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> performZipCreation() async {
    // Use default directory if user did not choose one.
    selectedDirectory ??= defaultSaveDirectory;

    if (selectedFiles.isEmpty) return;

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

      final encoder = ZipEncoder();
      final zipData = encoder.encode(archive);

      final zipFile = File(zipPath);
      await zipFile.writeAsBytes(zipData);
      await Share.shareXFiles(
  [XFile(zipPath)],
  text: 'ZIP created with ZipSutra',
);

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
                  isCreatingZip ? 'Creating ZIP...' : 'Create ZIP',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}