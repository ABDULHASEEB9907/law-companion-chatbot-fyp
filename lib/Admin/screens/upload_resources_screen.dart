import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../Models/resource_model.dart';
import '../../Services/resource_service.dart';
import 'admin_theme.dart';

class UploadResourcesScreen extends StatefulWidget {
  const UploadResourcesScreen({super.key});

  @override
  State<UploadResourcesScreen> createState() => _UploadResourcesScreenState();
}

class _UploadResourcesScreenState extends State<UploadResourcesScreen> {
  final TextEditingController _nameController = TextEditingController();
  final ResourceService _resourceService = ResourceService();

  PlatformFile? _selectedFile;
  bool _isUploading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;

    setState(() {
      _selectedFile = result.files.first;
    });
  }

  Future<void> _upload() async {
    final name = _nameController.text.trim();
    final file = _selectedFile;

    if (name.isEmpty) {
      _showSnackBar('Please enter a resource name');
      return;
    }

    if (file == null) {
      _showSnackBar('Please choose a file to upload');
      return;
    }

    final bytes = file.bytes;
    if (bytes == null) {
      _showSnackBar('Could not read the selected file');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      await _resourceService.uploadResource(
        name: name,
        fileName: file.name,
        fileBytes: Uint8List.fromList(bytes),
        contentType: file.extension == null
            ? 'application/octet-stream'
            : _contentTypeFor(file.extension!),
      );

      if (!mounted) return;
      _nameController.clear();
      setState(() {
        _selectedFile = null;
      });
      _showSnackBar('Resource uploaded successfully', isError: false);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(e.toString().replaceAll(RegExp(r'\[.*\]'), '').trim());
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  String _contentTypeFor(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';
      default:
        return 'application/octet-stream';
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload a legal resource',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Files you upload here appear on the user Resources screen.',
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 24),
            const Text(
              'Name',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              enabled: !_isUploading,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter resource name',
                hintStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(
                  Icons.title,
                  color: AdminTheme.accent,
                ),
                filled: true,
                fillColor: AdminTheme.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AdminTheme.accent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Upload file',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _isUploading ? null : _pickFile,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: AdminTheme.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, color: AdminTheme.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedFile?.name ?? 'Choose a file',
                        style: TextStyle(
                          color: _selectedFile == null
                              ? Colors.white54
                              : Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(Icons.upload_file, color: Colors.white38),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isUploading ? null : _upload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accent,
                  foregroundColor: AdminTheme.background,
                  disabledBackgroundColor: AdminTheme.accent.withOpacity(0.5),
                  disabledForegroundColor:
                      AdminTheme.background.withOpacity(0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isUploading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AdminTheme.background,
                          ),
                        ),
                      )
                    : const Text(
                        'Upload Resource',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'Uploaded resources',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<List<ResourceModel>>(
              stream: _resourceService.watchResources(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AdminTheme.accent),
                  );
                }

                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Text(
                    'No resources uploaded yet.',
                    style: TextStyle(color: Colors.white60),
                  );
                }

                return Column(
                  children: items
                      .map(
                        (resource) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTheme.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              resource.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              resource.fileName,
                              style: const TextStyle(color: Colors.white60),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              onPressed: () async {
                                try {
                                  await _resourceService
                                      .deleteResource(resource);
                                  if (!mounted) return;
                                  _showSnackBar(
                                    'Resource deleted',
                                    isError: false,
                                  );
                                } catch (e) {
                                  if (!mounted) return;
                                  _showSnackBar(
                                    e
                                        .toString()
                                        .replaceAll(RegExp(r'\[.*\]'), '')
                                        .trim(),
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
