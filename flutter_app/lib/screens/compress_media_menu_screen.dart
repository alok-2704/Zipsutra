import 'package:flutter/material.dart';

import 'audio_compress_screen.dart';
import 'compress_media_screen.dart';
import 'pdf_compress_screen.dart';
import 'video_compress_screen.dart';

class CompressMediaMenuScreen extends StatelessWidget {
  const CompressMediaMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<_CompressionFeature> features = [
      _CompressionFeature(
        title: 'Compress Image',
        icon: Icons.image,
        screen: const CompressMediaScreen(),
      ),

      _CompressionFeature(
        title: 'Compress Video',
        icon: Icons.video_file,
        screen: const VideoCompressScreen(),
      ),

      _CompressionFeature(
        title: 'Compress Audio',
        icon: Icons.audio_file,
        screen: const AudioCompressScreen(),
      ),

      _CompressionFeature(
        title: 'Compress PDF',
        icon: Icons.picture_as_pdf,
        screen: const PdfCompressScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compress Media'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          itemCount: features.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemBuilder: (context, index) {
            final feature = features[index];

            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (feature.screen != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => feature.screen!,
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${feature.title} coming soon',
                        ),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Icon(
                        feature.icon,
                        size: 52,
                        color: Theme.of(context)
                            .colorScheme
                            .primary,
                      ),

                      const SizedBox(height: 14),

                      Text(
                        feature.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CompressionFeature {
  final String title;
  final IconData icon;
  final Widget? screen;

  const _CompressionFeature({
    required this.title,
    required this.icon,
    required this.screen,
  });
}