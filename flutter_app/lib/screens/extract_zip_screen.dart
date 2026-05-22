import 'dart:io';

import 'package:archive/archive.dart';
import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class ExtractZipScreen extends StatefulWidget {
  const ExtractZipScreen({super.key});

  @override
  State<ExtractZipScreen> createState() =>
      _ExtractZipScreenState();
}

class _ExtractZipScreenState
    extends State<ExtractZipScreen> {
  PlatformFile? selectedZip;

  bool isExtracting = false;

  double extractionProgress = 0;

  String currentFile = '';

  static const String defaultExtractDirectory =
      '/storage/emulated/0/Download/ZipSutra/Extracted';

  // ---------------------------------------------------------------------------
  // PICK ZIP FILE
  // ---------------------------------------------------------------------------
  Future<void> pickZipFile() async {
    final result =
        await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result != null &&
        result.files.isNotEmpty) {
      setState(() {
        selectedZip = result.files.first;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // EXTRACT ZIP 
  Future<void> extractZip() async {
    if (selectedZip == null ||
        selectedZip!.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a ZIP file first',
          ),
        ),
      );
      return;
    }

    setState(() {
      isExtracting = true;
      extractionProgress = 0;
      currentFile = 'Preparing extraction...';
    });

    try {
      final zipPath = selectedZip!.path!;

      final inputStream =
          InputFileStream(zipPath);

   final archive = ZipDecoder().decodeStream(
  inputStream,
);;

      final outputDir = Directory(
        defaultExtractDirectory,
      );

      if (!await outputDir.exists()) {
        await outputDir.create(
          recursive: true,
        );
      }

      final totalFiles = archive.length;

      int extractedFiles = 0;

      for (final file in archive) {
        final filename = file.name;

        final outputPath =
            '${outputDir.path}/$filename';

        setState(() {
          currentFile = filename;

          extractionProgress =
              extractedFiles / totalFiles;
        });

        if (file.isFile) {
          final outputFile =
              File(outputPath);

          await outputFile.parent.create(
            recursive: true,
          );

          final outputStream =
              OutputFileStream(outputPath);

          file.writeContent(outputStream);

          await outputStream.close();
        } else {
          await Directory(outputPath)
              .create(
            recursive: true,
          );
        }

        extractedFiles++;
      }

      await inputStream.close();

      setState(() {
        extractionProgress = 1;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ZIP extracted successfully\n\n'
            'Saved to:\n${outputDir.path}',
          ),
          duration: const Duration(
            seconds: 5,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Extraction failed:\n$e',
          ),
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

  // ---------------------------------------------------------------------------
  // FORMAT FILE SIZE
  // ---------------------------------------------------------------------------
  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }

    if (bytes <
        1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Extract ZIP'),
      ),
      body: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            // SELECT ZIP BUTTON
            ElevatedButton.icon(
              onPressed:
                  isExtracting
                      ? null
                      : pickZipFile,
              icon: const Icon(
                Icons.archive,
              ),
              label: const Text(
                'Select ZIP File',
              ),
            ),

            const SizedBox(height: 20),

            // ZIP INFO CARD
            if (selectedZip != null)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.folder_zip,
                    size: 40,
                  ),
                  title: Text(
                    selectedZip!.name,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                  ),
                  subtitle: Text(
                    'Size: ${formatFileSize(selectedZip!.size)}',
                  ),
                ),
              ),

            // EMPTY STATE
            if (selectedZip == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'No ZIP file selected',
                    style: TextStyle(
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

            // EXTRACTION PROGRESS
            if (isExtracting) ...[
              const SizedBox(height: 30),

              LinearProgressIndicator(
                value:
                    extractionProgress,
                minHeight: 8,
              ),

              const SizedBox(height: 12),

              Text(
                '${(extractionProgress * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                currentFile,
                maxLines: 2,
                overflow:
                    TextOverflow
                        .ellipsis,
                textAlign:
                    TextAlign.center,
                style: TextStyle(
                  color:
                      Colors.grey.shade700,
                ),
              ),
            ],

            const Spacer(),

            // EXTRACT BUTTON
            SizedBox(
              width: double.infinity,
              child:
                  ElevatedButton.icon(
                onPressed:
                    selectedZip ==
                                null ||
                            isExtracting
                        ? null
                        : extractZip,
                icon: isExtracting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.unarchive,
                      ),
                label: Text(
                  isExtracting
                      ? 'Extracting ZIP...'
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