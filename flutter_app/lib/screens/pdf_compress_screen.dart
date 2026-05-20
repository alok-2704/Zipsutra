import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class PdfCompressScreen extends StatefulWidget {
  const PdfCompressScreen({super.key});

  @override
  State<PdfCompressScreen> createState() => _PdfCompressScreenState();
}

class _PdfCompressScreenState extends State<PdfCompressScreen> {
  PlatformFile? selectedPdf;
  File? compressedFile;

  bool isCompressing = false;
  bool showCompressionResult = false;

  // Slider value = how much compression to apply.
  // 95% => maximum compression
  // 10% => light compression
  double compressionPercent = 50;

  Timer? _previewDebounce;

  static const String outputDirectory =
      '/storage/emulated/0/Download/ZipSutra/CompressedPDFs';

  // ---------------------------------------------------------------------------
  // PICK PDF
  // ---------------------------------------------------------------------------
  Future<void> pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        selectedPdf = result.files.first;
        compressedFile = null;
        showCompressionResult = false;
        compressionPercent = 50;
      });

      // Generate preview immediately
      await generatePreview(compressionPercent);
    }
  }

  // ---------------------------------------------------------------------------
  // COMPRESS PDF USING PYTHON BACKEND
  // ---------------------------------------------------------------------------
  Future<File?> compressPdfToPath(String outputPath) async {
    if (selectedPdf == null || selectedPdf!.path == null) {
      return null;
    }

    try {
      // Project structure:
      // E:\Zipsutra\
      // ├── python_backend\
      // │   └── compress_pdf.py
      // └── flutter_app\
      //
      // Flutter runs inside flutter_app.
      // Directory.current.parent = E:\Zipsutra

      final projectRoot = Directory.current.parent.path;

      final scriptPath = 'E:/Zipsutra/python_backend/compress_pdf.py';

      // Verify script exists
      if (!await File(scriptPath).exists()) {
        debugPrint('Python script not found: $scriptPath');
        return null;
      }

      final process = await Process.run(
  'python',
  [
    scriptPath,
    selectedPdf!.path!,
    outputPath,
    compressionPercent.round().toString(),
  ],
);
      debugPrint('Exit Code: ${process.exitCode}');
      debugPrint('STDOUT: ${process.stdout}');
      debugPrint('STDERR: ${process.stderr}');

      if (process.exitCode != 0) {
        return null;
      }

      final outputFile = File(outputPath);

      if (await outputFile.exists()) {
        return outputFile;
      }

      return null;
    } catch (e) {
      debugPrint('PDF compression error: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // GENERATE LIVE PREVIEW
  // ---------------------------------------------------------------------------
  Future<void> generatePreview(double value) async {
    if (selectedPdf == null) return;

    try {
      final tempDir = Directory.systemTemp;
      final previewPath =
          '${tempDir.path}/preview_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final result = await compressPdfToPath(previewPath);

      if (result != null && mounted) {
        setState(() {
          compressedFile = result;
          showCompressionResult = false;
        });
      }
    } catch (_) {
      // Ignore preview errors.
      // Sometimes software stares into the void and says nothing.
    }
  }

  // ---------------------------------------------------------------------------
  // HANDLE SLIDER CHANGE
  // ---------------------------------------------------------------------------
  void onCompressionSliderChanged(double value) {
    setState(() {
      compressionPercent = value;
      showCompressionResult = false;
    });

    _previewDebounce?.cancel();

    _previewDebounce = Timer(
      const Duration(milliseconds: 500),
      () {
        generatePreview(value);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // FINAL COMPRESSION
  // ---------------------------------------------------------------------------
  Future<void> compressPdf() async {
    if (selectedPdf == null || selectedPdf!.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a PDF first'),
        ),
      );
      return;
    }

    setState(() {
      isCompressing = true;
    });

    try {
      final directory = Directory(outputDirectory);

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final outputPath =
          '${directory.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final result = await compressPdfToPath(outputPath);

      if (result == null) {
        throw Exception('Compression failed');
      }

      setState(() {
        compressedFile = result;
        showCompressionResult = true;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compressed PDF saved to:\n${result.path}',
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
          isCompressing = false;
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
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
  }

  // ---------------------------------------------------------------------------
  // CLEANUP
  // ---------------------------------------------------------------------------
  @override
  void dispose() {
    _previewDebounce?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final originalSize = selectedPdf != null
        ? formatFileSize(selectedPdf!.size)
        : null;

    final compressedSize = compressedFile != null
        ? formatFileSize(compressedFile!.lengthSync())
        : null;

    int savedBytes = 0;
    double savedPercent = 0;

    if (selectedPdf != null && compressedFile != null) {
      savedBytes =
          selectedPdf!.size - compressedFile!.lengthSync();

      if (savedBytes < 0) {
        savedBytes = 0;
      }

      savedPercent =
          (savedBytes / selectedPdf!.size) * 100;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compress PDF'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // SELECT PDF BUTTON
            ElevatedButton.icon(
              onPressed: pickPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Select PDF'),
            ),

            const SizedBox(height: 20),

            // PDF INFO CARD
            if (selectedPdf != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf),
                  title: Text(selectedPdf!.name),
                  subtitle: Text(
                    'Original size: $originalSize',
                  ),
                ),
              ),

            // SLIDER SECTION
            if (selectedPdf != null) ...[
              const SizedBox(height: 20),

              Text(
                'Compression: '
                '${compressionPercent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              Slider(
                value: compressionPercent,
                min: 1,
                max: 95,
                divisions: 94,
                label:
                    '${compressionPercent.toStringAsFixed(0)}%',
                onChanged: onCompressionSliderChanged,
              ),

              const SizedBox(height: 8),

              // EXACT PREVIEW SIZE
              if (compressedFile != null)
                Text(
                  '${formatFileSize(selectedPdf!.size)} '
                  '→ '
                  '${formatFileSize(
                    compressedFile!.lengthSync(),
                  )}',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
            ],

            const SizedBox(height: 20),

            // SUCCESS CARD
            if (compressedFile != null &&
                showCompressionResult)
              Card(
                color: Colors.green.shade50,
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                  ),
                  title: const Text(
                    'Compression Complete',
                  ),
                  subtitle: Text(
                    'Original: $originalSize\n'
                    'Compressed: $compressedSize\n'
                    'Saved: ${formatFileSize(savedBytes)} '
                    '(${savedPercent.toStringAsFixed(1)}%)',
                  ),
                ),
              ),

            const Spacer(),

            // COMPRESS BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    selectedPdf == null || isCompressing
                        ? null
                        : compressPdf,
                icon: isCompressing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.compress),
                label: Text(
                  isCompressing
                      ? 'Compressing...'
                      : 'Compress PDF',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}