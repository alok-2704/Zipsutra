import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_compress/video_compress.dart';

class VideoCompressScreen extends StatefulWidget {
  const VideoCompressScreen({super.key});

  @override
  State<VideoCompressScreen> createState() => _VideoCompressScreenState();
}

class _VideoCompressScreenState extends State<VideoCompressScreen> {
  PlatformFile? selectedVideo;
  File? compressedFile;

  bool isCompressing = false;
  bool showCompressionResult = false;

  /// Slider value represents "how much to compress".
  /// Example:
  /// 95% => very high compression
  /// 10% => light compression
  double compressionPercent = 50;

  static const String outputDirectory =
      '/storage/emulated/0/Download/ZipSutra/CompressedVideos';

  // ---------------------------------------------------------------------------
  // PICK VIDEO
  // ---------------------------------------------------------------------------
  Future<void> pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'mp4',
        'mkv',
        'mov',
        'avi',
        'wmv',
        'flv',
        'webm',
        'm4v',
        '3gp',
        'mpeg',
        'mpg',
        'ts',
        'mts',
        'm2ts',
        'vob',
        'ogv',
      ],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        selectedVideo = result.files.first;
        compressedFile = null;
        showCompressionResult = false;
        compressionPercent = 50;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // MAP SLIDER VALUE TO VIDEO QUALITY
  // ---------------------------------------------------------------------------
  VideoQuality getVideoQuality() {
    if (compressionPercent <= 20) {
      return VideoQuality.DefaultQuality;
    } else if (compressionPercent <= 40) {
      return VideoQuality.MediumQuality;
    } else if (compressionPercent <= 70) {
      return VideoQuality.LowQuality;
    } else {
      return VideoQuality.Res640x480Quality;
    }
  }

  // ---------------------------------------------------------------------------
  // ESTIMATE COMPRESSED SIZE
  // ---------------------------------------------------------------------------
  int getEstimatedCompressedSize() {
    if (selectedVideo == null) return 0;

    final originalSize = selectedVideo!.size;

    // If slider = 80%, then roughly 20% of original size remains.
    final estimatedSize =
        (originalSize * (100 - compressionPercent) / 100).round();

    return estimatedSize.clamp(1, originalSize);
  }

  // ---------------------------------------------------------------------------
  // COMPRESS VIDEO
  // ---------------------------------------------------------------------------
  Future<void> compressVideo() async {
    if (selectedVideo == null || selectedVideo!.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a video first'),
        ),
      );
      return;
    }

    setState(() {
      isCompressing = true;
      showCompressionResult = false;
    });

    try {
      // Clear previous cache
      await VideoCompress.deleteAllCache();

      // Compress the video
      final info = await VideoCompress.compressVideo(
        selectedVideo!.path!,
        quality: getVideoQuality(),
        deleteOrigin: false,
      );

      if (info == null || info.file == null) {
        throw Exception('Compression failed');
      }

      // Create output directory if needed
      final directory = Directory(outputDirectory);

      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      // Preserve original extension
      final extension =
          selectedVideo!.name.split('.').last.toLowerCase();

      final outputPath =
          '${directory.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.$extension';

      // Copy compressed file to final location
      final savedFile = await info.file!.copy(outputPath);

      setState(() {
        compressedFile = savedFile;
        showCompressionResult = true;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compressed video saved to:\n${savedFile.path}',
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
      // Clear cache after compression
      await VideoCompress.deleteAllCache();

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
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final originalSize = selectedVideo != null
        ? formatFileSize(selectedVideo!.size)
        : null;

    final compressedSize = compressedFile != null
        ? formatFileSize(compressedFile!.lengthSync())
        : null;

    int savedBytes = 0;
    double savedPercent = 0;

    if (selectedVideo != null && compressedFile != null) {
      savedBytes =
          selectedVideo!.size - compressedFile!.lengthSync();

      if (savedBytes < 0) {
        savedBytes = 0;
      }

      savedPercent =
          (savedBytes / selectedVideo!.size) * 100;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compress Video'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ---------------------------------------------------------------
            // SELECT VIDEO BUTTON
            // ---------------------------------------------------------------
            ElevatedButton.icon(
              onPressed: pickVideo,
              icon: const Icon(Icons.video_file),
              label: const Text('Select Video'),
            ),

            const SizedBox(height: 20),

            // ---------------------------------------------------------------
            // SELECTED VIDEO CARD
            // ---------------------------------------------------------------
            if (selectedVideo != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.movie),
                  title: Text(selectedVideo!.name),
                  subtitle: Text(
                    'Original size: $originalSize',
                  ),
                ),
              ),

            // ---------------------------------------------------------------
            // SLIDER SECTION
            // ---------------------------------------------------------------
            if (selectedVideo != null) ...[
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
                onChanged: (value) {
                  setState(() {
                    compressionPercent = value;
                    showCompressionResult = false;
                  });
                },
              ),

              const SizedBox(height: 8),

              Text(
                '${formatFileSize(selectedVideo!.size)} '
                '→ '
                '${formatFileSize(getEstimatedCompressedSize())}',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],

            const SizedBox(height: 20),

            // ---------------------------------------------------------------
            // SUCCESS CARD
            // ---------------------------------------------------------------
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

            // ---------------------------------------------------------------
            // COMPRESS BUTTON
            // ---------------------------------------------------------------
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    isCompressing || selectedVideo == null
                        ? null
                        : compressVideo,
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
                      : 'Compress Video',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}