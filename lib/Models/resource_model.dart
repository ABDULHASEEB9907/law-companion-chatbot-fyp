import 'package:cloud_firestore/cloud_firestore.dart';

class ResourceModel {
  final String id;
  final String name;
  final String fileName;
  final String fileUrl;
  final String storagePath;
  final String contentType;
  final String uploadedBy;
  final DateTime? uploadedAt;

  ResourceModel({
    required this.id,
    required this.name,
    required this.fileName,
    required this.fileUrl,
    required this.storagePath,
    required this.contentType,
    required this.uploadedBy,
    this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'contentType': contentType,
      'uploadedBy': uploadedBy,
      'uploadedAt': uploadedAt,
    };
  }

  factory ResourceModel.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};
    return ResourceModel(
      id: doc.id,
      name: map['name'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      storagePath: map['storagePath'] ?? '',
      contentType: map['contentType'] ?? '',
      uploadedBy: map['uploadedBy'] ?? '',
      uploadedAt: (map['uploadedAt'] as Timestamp?)?.toDate(),
    );
  }
}
