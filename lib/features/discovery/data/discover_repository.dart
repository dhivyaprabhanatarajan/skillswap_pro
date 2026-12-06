
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:skillswap_pro/features/profile/domain/user_model.dart';

class DiscoverRepository {
  final FirebaseFirestore _firestore;

  DiscoverRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> get _publicProfiles =>
      _firestore.collection('public_profiles');

  // GET ALL PUBLIC PROFILES EXCEPT CURRENT USER
  Future<List<UserModel>> getUsers(String currentUid) async {
    try {
      final snapshot = await _publicProfiles.get();

      final users = snapshot.docs
          .where((doc) => doc.id != currentUid)
          .map((doc) {
        final data = doc.data();

        final user = UserModel.fromMap({
          ...data,
          'uid': doc.id,
        });

        // DEBUG INFORMATION
        debugPrint('------------------------------');
        debugPrint('USER: ${user.name}');
        debugPrint('SKILLS OFFERED: ${user.skillsOffered}');
        debugPrint('SKILLS WANTED: ${user.skillsWanted}');
        debugPrint('------------------------------');

        return user;
      }).toList();

      return users;
    } catch (e) {
      debugPrint('DiscoverRepository getUsers error: $e');
      rethrow;
    }
  }

  // SEARCH USERS BY NAME OR SKILLS
  Future<List<UserModel>> searchUsers({
    required String currentUid,
    required String query,
  }) async {
    try {
      final snapshot = await _publicProfiles.get();

      final searchQuery = query.trim().toLowerCase();

      final users = snapshot.docs
          .where((doc) => doc.id != currentUid)
          .map((doc) {
        return UserModel.fromMap({
          ...doc.data(),
          'uid': doc.id,
        });
      }).toList();

      if (searchQuery.isEmpty) {
        return users;
      }

      return users.where((user) {
        final nameMatches =
            user.name.toLowerCase().contains(searchQuery);

        final offeredMatches = user.skillsOffered.any(
          (skill) => skill.toLowerCase().contains(searchQuery),
        );

        final wantedMatches = user.skillsWanted.any(
          (skill) => skill.toLowerCase().contains(searchQuery),
        );

        return nameMatches || offeredMatches || wantedMatches;
      }).toList();
    } catch (e) {
      debugPrint('DiscoverRepository searchUsers error: $e');
      rethrow;
    }
  }

  // GET ONE PUBLIC PROFILE
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final snapshot = await _publicProfiles.doc(uid).get();

      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }

      final user = UserModel.fromMap({
        ...snapshot.data()!,
        'uid': snapshot.id,
      });

      debugPrint('PROFILE: ${user.name}');
      debugPrint('SKILLS WANTED: ${user.skillsWanted}');

      return user;
    } catch (e) {
      debugPrint('DiscoverRepository getUserProfile error: $e');
      rethrow;
    }
  }
}
