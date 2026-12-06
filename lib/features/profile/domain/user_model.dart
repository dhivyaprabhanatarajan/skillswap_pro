
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String gender;
  final String bio;
  final String location;
  final String photoUrl;

  final List<String> skillsOffered;
  final List<String> skillsWanted;
  final String preferredMethod;

  // Additional profile information
  final String occupation;
  final List<String> languages;
  final List<String> interests;
  final String availability;

  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.gender = '',
    this.bio = '',
    this.location = '',
    this.photoUrl = '',
    this.skillsOffered = const [],
    this.skillsWanted = const [],
    this.preferredMethod = 'Online',
    this.occupation = '',
    this.languages = const [],
    this.interests = const [],
    this.availability = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'gender': gender,
      'bio': bio,
      'location': location,
      'photoUrl': photoUrl,
      'skillsOffered': skillsOffered,
      'skillsWanted': skillsWanted,
      'preferredMethod': preferredMethod,
      'occupation': occupation,
      'languages': languages,
      'interests': interests,
      'availability': availability,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final timestamp = map['createdAt'];

    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      gender: map['gender'] ?? '',
      bio: map['bio'] ?? '',
      location: map['location'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      skillsOffered: List<String>.from(
        map['skillsOffered'] ?? [],
      ),
      skillsWanted: List<String>.from(
        map['skillsWanted'] ?? [],
      ),
      preferredMethod: map['preferredMethod'] ?? 'Online',
      occupation: map['occupation'] ?? '',
      languages: List<String>.from(
        map['languages'] ?? [],
      ),
      interests: List<String>.from(
        map['interests'] ?? [],
      ),
      availability: map['availability'] ?? '',
      createdAt: timestamp == null
          ? DateTime.now()
          : timestamp.toDate(),
    );
  }
}
