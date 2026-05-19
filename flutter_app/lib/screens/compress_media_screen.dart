import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class CompressMediaScreen extends StatefulWidget {
  const CompressMediaScreen({super.key});

  @override
  State<CompressMediaScreen> createState() => _CompressMediaScreenState();
}

class _CompressMediaScreenState extends State<CompressMediaScreen> {
  PlatformFile? selectedImage;
  File? compressedFile;

  // Used only for FINAL compression when user taps the button.
  bool isCompressing = false;

  // Show the green success card only after final compression.
  bool showCompressionResult = false;

  // Slider value represents how much to compress.
  // Example:
  // 95% = compress heavily
  // 10% = light compression
  double compressionPercent = 50;

  // Debounce timer for live preview generation.
  Timer? _previewDebounce;

  static const String outputDirectory =
      '/storage/emulated/0/Download/ZipSutra/Compressed';

  // ---------------------------------------------------------------------------
  // PICK IMAGE
  // ---------------------------------------------------------------------------
  Future<void> pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        selectedImage = result.files.first;
        compressedFile = null;
        showCompressionResult = false;
        compressionPercent = 50;
      });

      // Generate initial preview
      generatePreview(compressionPercent);
    }
  }

  // ---------------------------------------------------------------------------
  // GET OUTPUT FORMAT
  // ---------------------------------------------------------------------------
  CompressFormat getCompressFormat(String extension) {
    switch (extension.toLowerCase()) {
      case 'png':
        return CompressFormat.png;
      case 'webp':
        return CompressFormat.webp;
      case 'heic':
      case 'heif':
        return CompressFormat.heic;
      case 'jpg':
      case 'jpeg':
      default:
        return CompressFormat.jpeg;
    }
  }

  // ---------------------------------------------------------------------------
  // GENERATE LIVE PREVIEW
  // This creates a temporary compressed image so we can show
  // the EXACT final size below the slider.
  // IMPORTANT: It does NOT set isCompressing.
  // So the "Compress Image" button will not show loading.
  // ---------------------------------------------------------------------------
  Future<void> generatePreview(double value) async {
    if (selectedImage == null || selectedImage!.path == null) {
      return;
    }

    try {
      final originalPath = selectedImage!.path!;
      final extension =
          selectedImage!.name.split('.').last.toLowerCase();

      final tempDir = Directory.systemTemp;
      final previewPath =
          '${tempDir.path}/preview_compressed.$extension';

      int quality = (100 - value).round();
      quality = quality.clamp(5, 100);

      final result =
          await FlutterImageCompress.compressAndGetFile(
        originalPath,
        previewPath,
        quality: quality,
        format: getCompressFormat(extension),
      );

      if (result != null && mounted) {
        setState(() {
          compressedFile = File(result.path);

          // This is only preview data.
          // Do not show the green success card.
          showCompressionResult = false;
        });
      }
    } catch (_) {
      // Ignore preview errors.
      // The universe occasionally shrugs.
    }
  }

  // ---------------------------------------------------------------------------
  // HANDLE SLIDER CHANGES
  // Debounced so compression only starts after the user
  // stops dragging the slider for 400ms.
  // ---------------------------------------------------------------------------
  void onCompressionSliderChanged(double value) {
    setState(() {
      compressionPercent = value;
      showCompressionResult = false;
    });

    _previewDebounce?.cancel();

    _previewDebounce = Timer(
      const Duration(milliseconds: 400),
      () {
        generatePreview(value);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // FINAL COMPRESSION
  // ---------------------------------------------------------------------------
  Future<void> compressImage() async {
    if (selectedImage == null || selectedImage!.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image first'),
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

      final originalPath = selectedImage!.path!;
      final originalName = selectedImage!.name;
      final extension =
          originalName.split('.').last.toLowerCase();

      final outputFileName =
          'compressed_${DateTime.now().millisecondsSinceEpoch}.$extension';

      final outputPath =
          '${directory.path}/$outputFileName';

      int quality = (100 - compressionPercent).round();
      quality = quality.clamp(5, 100);

      final result =
          await FlutterImageCompress.compressAndGetFile(
        originalPath,
        outputPath,
        quality: quality,
        format: getCompressFormat(extension),
      );

      if (result == null) {
        throw Exception('Compression failed');
      }

      setState(() {
        compressedFile = File(result.path);
        showCompressionResult = true;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compressed image saved to:\n${compressedFile!.path}',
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
    final originalSize = selectedImage != null
        ? formatFileSize(selectedImage!.size)
        : null;

    final compressedSize = compressedFile != null
        ? formatFileSize(compressedFile!.lengthSync())
        : null;

    int savedBytes = 0;
    double savedPercent = 0;

    if (selectedImage != null && compressedFile != null) {
      savedBytes =
          selectedImage!.size - compressedFile!.lengthSync();

      if (savedBytes < 0) {
        savedBytes = 0;
      }

      savedPercent =
          (savedBytes / selectedImage!.size) * 100;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compress Image'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // SELECT IMAGE BUTTON
            ElevatedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.image),
              label: const Text('Select Image'),
            ),

            const SizedBox(height: 20),

            // IMAGE INFO CARD
            if (selectedImage != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.photo),
                  title: Text(selectedImage!.name),
                  subtitle: Text(
                    'Original size: $originalSize',
                  ),
                ),
              ),

            // SLIDER SECTION
            if (selectedImage != null) ...[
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

              // EXACT preview size
              if (compressedFile != null)
                Text(
                  '${formatFileSize(selectedImage!.size)} '
                  '→ '
                  '${formatFileSize(compressedFile!.lengthSync())}',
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
                    selectedImage == null || isCompressing
                        ? null
                        : compressImage,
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
                      : 'Compress Image',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}