import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AudioCompressScreen extends StatefulWidget {
  const AudioCompressScreen({super.key});

  @override
  State<AudioCompressScreen> createState() =>
      _AudioCompressScreenState();
}

class _AudioCompressScreenState
    extends State<AudioCompressScreen> {
  PlatformFile? selectedAudio;
  File? compressedAudio;

  bool isCompressing = false;
  bool showCompressionResult = false;

  double compressionPercent = 50;

  static const String outputDirectory =
      '/storage/emulated/0/Download/ZipSutra/CompressedAudio';

  // ---------------------------------------------------------------------------
  // PICK AUDIO
  // ---------------------------------------------------------------------------
  Future<void> pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
  type: FileType.audio,
);

    if (result != null &&
        result.files.isNotEmpty) {
      setState(() {
        selectedAudio = result.files.first;
        compressedAudio = null;
        showCompressionResult = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // GET BITRATE FROM SLIDER
  // ---------------------------------------------------------------------------
  String getBitrate() {
    if (compressionPercent >= 90) {
      return '64k';
    } else if (compressionPercent >= 70) {
      return '96k';
    } else if (compressionPercent >= 50) {
      return '128k';
    } else if (compressionPercent >= 30) {
      return '192k';
    } else {
      return '256k';
    }
  }

  // ---------------------------------------------------------------------------
  // COMPRESS AUDIO
  // ---------------------------------------------------------------------------
  Future<void> compressAudio() async {
    if (selectedAudio == null ||
        selectedAudio!.path == null) {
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

      final inputPath = selectedAudio!.path!;

      final extension =
          inputPath.split('.').last;

      final outputPath =
          '${directory.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.$extension';

      final bitrate = getBitrate();

      final command =
          '-i "$inputPath" -b:a $bitrate "$outputPath"';

      await FFmpegKit.execute(command);

      final outputFile = File(outputPath);

      if (!await outputFile.exists()) {
        throw Exception(
          'Compressed file not created',
        );
      }

      setState(() {
        compressedAudio = outputFile;
        showCompressionResult = true;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compressed audio saved to:\n$outputPath',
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
    } else if (bytes <
        1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024))
          .toStringAsFixed(2)} MB';
    } else {
      return '${(bytes /
              (1024 * 1024 * 1024))
          .toStringAsFixed(2)} GB';
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final originalSize =
        selectedAudio != null
            ? formatFileSize(
                selectedAudio!.size)
            : null;

    final compressedSize =
        compressedAudio != null
            ? formatFileSize(
                compressedAudio!
                    .lengthSync())
            : null;

    int savedBytes = 0;
    double savedPercent = 0;

    if (selectedAudio != null &&
        compressedAudio != null) {
      savedBytes =
          selectedAudio!.size -
              compressedAudio!
                  .lengthSync();

      if (savedBytes < 0) {
        savedBytes = 0;
      }

      savedPercent =
          (savedBytes /
                  selectedAudio!.size) *
              100;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Compress Audio',
        ),
      ),
      body: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: pickAudio,
              icon:
                  const Icon(Icons.audio_file),
              label:
                  const Text('Select Audio'),
            ),

            const SizedBox(height: 20),

            // AUDIO INFO
            if (selectedAudio != null)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.music_note,
                  ),
                  title: Text(
                    selectedAudio!.name,
                  ),
                  subtitle: Text(
                    'Original size: $originalSize',
                  ),
                ),
              ),

            // SLIDER
            if (selectedAudio != null) ...[
              const SizedBox(height: 20),

              Text(
                'Compression: '
                '${compressionPercent.toStringAsFixed(0)}%',
                style:
                    const TextStyle(
                  fontSize: 18,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),

              Slider(
                value:
                    compressionPercent,
                min: 1,
                max: 95,
                divisions: 94,
                label:
                    '${compressionPercent.toStringAsFixed(0)}%',
                onChanged: (value) {
                  setState(() {
                    compressionPercent =
                        value;
                  });
                },
              ),

              const SizedBox(height: 10),

              Text(
                'Bitrate: ${getBitrate()}',
                style: TextStyle(
                  color:
                      Colors.grey.shade700,
                  fontWeight:
                      FontWeight.w500,
                ),
              ),
            ],

            const SizedBox(height: 20),

            // RESULT CARD
            if (compressedAudio != null &&
                showCompressionResult)
              Card(
                color:
                    Colors.green.shade50,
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

            // BUTTON
            SizedBox(
              width: double.infinity,
              child:
                  ElevatedButton.icon(
                onPressed:
                    selectedAudio ==
                                null ||
                            isCompressing
                        ? null
                        : compressAudio,
                icon: isCompressing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.compress,
                      ),
                label: Text(
                  isCompressing
                      ? 'Compressing...'
                      : 'Compress Audio',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}