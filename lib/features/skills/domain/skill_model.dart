
import 'package:cloud_firestore/cloud_firestore.dart';

class SkillModel {
  final String id;
  final String name;
  final String description;
  final String level;
  final String type;
  final String mediaUrl;
  final String mediaType;
  final DateTime createdAt;

  const SkillModel({
    required this.id,
    required this.name,
    this.description = '',
    this.level = 'Beginner',
    required this.type,
    this.mediaUrl = '',
    this.mediaType = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'level': level,
      'type': type,
      'mediaUrl': mediaUrl,
      'mediaType': mediaType,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory SkillModel.fromMap(Map<String, dynamic> map) {
    final timestamp = map['createdAt'];

    return SkillModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      level: map['level'] ?? 'Beginner',
      type: map['type'] ?? 'offered',
      mediaUrl: map['mediaUrl'] ?? '',
      mediaType: map['mediaType'] ?? '',
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : DateTime.now(),
    );
  }
}
