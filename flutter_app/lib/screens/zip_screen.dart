import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:share_plus/share_plus.dart';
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
  bool isPickingFiles = false;

  double zipProgress = 0;

  String currentProcessingFile = '';

  String? selectedDirectory;

  final TextEditingController zipNameController =
      TextEditingController(
    text: 'archive',
  );

  static const String defaultSaveDirectory =
      '/storage/emulated/0/Download/ZipSutra';

  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Future<void> pickFiles() async {
    setState(() {
      isPickingFiles = true;
      selectedFiles = [];
    });

    try {
      final result =
          await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: false,
        withReadStream: false,
        lockParentWindow: true,
      );

      if (result != null) {
        final filteredFiles = result.files
            .where(
              (file) => file.path != null,
            )
            .toList();

        if (!mounted) return;

        setState(() {
          selectedFiles = filteredFiles;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isPickingFiles = false;
        });
      }
    }
  }

  Future<void> pickDirectory() async {
    final directory =
        await FilePicker.platform.getDirectoryPath();

    if (directory != null) {
      setState(() {
        selectedDirectory = directory;
      });
    }
  }

  Future<void> createZip() async {
    if (selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select files first',
          ),
        ),
      );
      return;
    }

    zipNameController.text = 'archive';
    selectedDirectory = null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              title: const Text(
                'Create ZIP',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    TextField(
                      controller:
                          zipNameController,
                      decoration:
                          const InputDecoration(
                        labelText:
                            'ZIP File Name',
                        border:
                            OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    SizedBox(
                      width:
                          double.infinity,
                      child:
                          OutlinedButton.icon(
                        onPressed:
                            () async {
                          await pickDirectory();

                          setDialogState(
                            () {},
                          );
                        },
                        icon: const Icon(
                          Icons.folder_open,
                        ),
                        label: const Text(
                          'Choose Save Location',
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    Text(
                      selectedDirectory ==
                              null
                          ? 'Default: Download/ZipSutra'
                          : 'Save to:\n$selectedDirectory',
                      style:
                          const TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child: const Text(
                    'Cancel',
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(
                      dialogContext,
                    );

                    await performZipCreation();
                  },
                  child: const Text(
                    'Save ZIP',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> performZipCreation() async {
    selectedDirectory ??=
        defaultSaveDirectory;

    if (selectedFiles.isEmpty) return;

    setState(() {
      isCreatingZip = true;
      zipProgress = 0;
    });

    try {
      String zipName =
          zipNameController.text.trim();

      if (zipName.isEmpty) {
        zipName = 'archive';
      }

      if (!zipName
          .toLowerCase()
          .endsWith('.zip')) {
        zipName += '.zip';
      }

      final directory =
          Directory(selectedDirectory!);

      if (!await directory.exists()) {
        await directory.create(
          recursive: true,
        );
      }

      final zipPath =
          '${directory.path}/$zipName';

      final encoder = ZipFileEncoder();

      encoder.create(zipPath);

      final tempDir =
          await getTemporaryDirectory();

      int addedFiles = 0;

      for (int i = 0;
          i < selectedFiles.length;
          i++) {
        final platformFile =
            selectedFiles[i];

        final path =
            platformFile.path;

        if (path == null) {
          debugPrint(
            'Skipped null path',
          );
          continue;
        }
        final String test = "CodeRabbit";

        final originalFile =
            File(path);

        final exists =
            await originalFile.exists();

        if (!exists) {
          debugPrint(
            'File does not exist: $path',
          );
          continue;
        }

        setState(() {
          currentProcessingFile =
              platformFile.name;

          zipProgress =
              (i + 1) /
                  selectedFiles.length;
        });

        // COPY TO TEMP DIRECTORY
        final safeTempFile =
            await originalFile.copy(
          '${tempDir.path}/${platformFile.name}',
        );

        // ADD SAFE FILE
        encoder.addFile(
          safeTempFile,
        );

        debugPrint(
          'Added: ${platformFile.name}',
        );

        addedFiles++;
      }

      encoder.close();

      if (addedFiles == 0) {
        throw Exception(
          'No valid files were added',
        );
      }

      final zipFile =
          File(zipPath);

      final zipExists =
          await zipFile.exists();

      if (!zipExists) {
        throw Exception(
          'ZIP file was not created',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'ZIP created successfully:\n$zipPath',
          ),
          duration:
              const Duration(seconds: 5),
        ),
      );

      await Share.shareXFiles(
        [XFile(zipPath)],
        text:
            'ZIP created with ZipSutra',
      );
    } catch (e) {
      debugPrint(
        'ZIP creation error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCreatingZip = false;
          zipProgress = 0;
          currentProcessingFile =
              '';
        });
      }
    }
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
        title: const Text(
          'Create ZIP',
        ),
      ),
      body: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed:
                  isPickingFiles
                      ? null
                      : pickFiles,
              icon: isPickingFiles
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.attach_file,
                    ),
              label: Text(
                isPickingFiles
                    ? 'Loading Files...'
                    : 'Select Files',
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            Expanded(
              child:
                  selectedFiles.isEmpty
                      ? const Center(
                          child: Text(
                            'No files selected',
                          ),
                        )
                      : ListView.builder(
                          cacheExtent: 0,
                          itemCount:
                              selectedFiles
                                  .length,
                          itemBuilder:
                              (
                                context,
                                index,
                              ) {
                            final file =
                                selectedFiles[
                                    index];

                            return RepaintBoundary(
                              child: Card(
                                child:
                                    ListTile(
                                  dense:
                                      true,
                                  leading:
                                      const Icon(
                                    Icons
                                        .insert_drive_file,
                                  ),
                                  title:
                                      Text(
                                    file.name,
                                    maxLines:
                                        1,
                                    overflow:
                                        TextOverflow
                                            .ellipsis,
                                  ),
                                  subtitle:
                                      Text(
                                    formatFileSize(
                                      file.size,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),

            if (isCreatingZip) ...[
              const SizedBox(
                height: 12,
              ),

              LinearProgressIndicator(
                value: zipProgress,
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                currentProcessingFile
                        .isEmpty
                    ? 'Creating ZIP...'
                    : 'Processing:\n$currentProcessingFile',
                textAlign:
                    TextAlign.center,
              ),
            ],

            const SizedBox(
              height: 16,
            ),

            SizedBox(
              width: double.infinity,
              child:
                  ElevatedButton.icon(
                onPressed:
                    isCreatingZip
                        ? null
                        : createZip,
                icon: isCreatingZip
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.folder_zip,
                      ),
                label: Text(
                  isCreatingZip
                      ? 'Creating ZIP...'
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