
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/user_model.dart';

class ProfileRepository {
  final FirebaseFirestore _firestore;

  ProfileRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _publicProfiles =>
      _firestore.collection('public_profiles');

  // PUBLIC INFORMATION ONLY
  Map<String, dynamic> _publicProfileData(UserModel user) {
    return {
      'uid': user.uid,
      'name': user.name,
      'bio': user.bio,
      'location': user.location,
      'photoUrl': user.photoUrl,
      'skillsOffered': user.skillsOffered,
      'skillsWanted': user.skillsWanted,
      'preferredMethod': user.preferredMethod,
      'occupation': user.occupation,
      'languages': user.languages,
      'interests': user.interests,
      'availability': user.availability,
    };
  }

  // CREATE PROFILE
  Future<void> createProfile(UserModel user) async {
    final batch = _firestore.batch();

    batch.set(_users.doc(user.uid), user.toMap());

    batch.set(
      _publicProfiles.doc(user.uid),
      _publicProfileData(user),
    );

    await batch.commit();
  }

  // GET PRIVATE PROFILE
  Future<UserModel?> getProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return UserModel.fromMap(snapshot.data()!);
  }

  // UPDATE PROFILE
  Future<void> updateProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    final batch = _firestore.batch();

    batch.update(_users.doc(uid), data);

    const publicFields = {
      'name',
      'bio',
      'location',
      'photoUrl',
      'skillsOffered',
      'skillsWanted',
      'preferredMethod',
      'occupation',
      'languages',
      'interests',
      'availability',
    };

    final publicData = Map<String, dynamic>.fromEntries(
      data.entries.where(
        (entry) => publicFields.contains(entry.key),
      ),
    );

    if (publicData.isNotEmpty) {
      batch.set(
        _publicProfiles.doc(uid),
        publicData,
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  // MIGRATE EXISTING USER TO PUBLIC PROFILE
  Future<void> migratePublicProfile(String uid) async {
    final privateSnapshot = await _users.doc(uid).get();

    if (!privateSnapshot.exists || privateSnapshot.data() == null) {
      return;
    }

    final user = UserModel.fromMap(privateSnapshot.data()!);

    await _publicProfiles.doc(uid).set(
      _publicProfileData(user),
      SetOptions(merge: true),
    );
  }

  // DELETE PROFILE
  Future<void> deleteProfile(String uid) async {
    final batch = _firestore.batch();

    batch.delete(_users.doc(uid));
    batch.delete(_publicProfiles.doc(uid));

    await batch.commit();
  }
}
