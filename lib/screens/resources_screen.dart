import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Models/resource_model.dart';
import '../Services/resource_service.dart';

class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({super.key});

  IconData _iconForFile(String fileName, String contentType) {
    final lower = '${fileName.toLowerCase()} ${contentType.toLowerCase()}';
    if (lower.contains('pdf')) return Icons.picture_as_pdf;
    if (lower.contains('image') ||
        lower.contains('.png') ||
        lower.contains('.jpg') ||
        lower.contains('.jpeg')) {
      return Icons.image_outlined;
    }
    if (lower.contains('word') ||
        lower.contains('.doc') ||
        lower.contains('.docx')) {
      return Icons.description_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  Future<void> _openResource(BuildContext context, ResourceModel resource) async {
    final uri = Uri.tryParse(resource.fileUrl);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This file cannot be opened.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open this resource.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final resourceService = ResourceService();

    return Scaffold(
      backgroundColor: const Color(0xFF06294A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06294A),
        elevation: 0,
        title: const Text(
          'Legal Resources',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: StreamBuilder<List<ResourceModel>>(
          stream: resourceService.watchResources(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFFF2C94C)),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Unable to load resources.',
                  style: TextStyle(color: Colors.white60),
                ),
              );
            }

            final resources = snapshot.data ?? [];

            if (resources.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'No resources uploaded yet. Check back after an admin adds files.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60, height: 1.4),
                  ),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              children: [
                const Text(
                  'Explore Pakistani Legal Resources',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Access documents uploaded by the Law Companion team.',
                  style: TextStyle(color: Colors.white60, fontSize: 14),
                ),
                const SizedBox(height: 20),
                ...resources.map(
                  (resource) => _ResourceCard(
                    resource: resource,
                    icon: _iconForFile(resource.fileName, resource.contentType),
                    onTap: () => _openResource(context, resource),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({
    required this.resource,
    required this.icon,
    required this.onTap,
  });

  final ResourceModel resource;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0D385E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFFF2C94C).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFFF2C94C), size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resource.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    resource.fileName,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }
}
