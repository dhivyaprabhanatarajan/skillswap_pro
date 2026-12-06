
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/skill_model.dart';

class SkillRepository {
  final FirebaseFirestore _firestore;

  SkillRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> _skills(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('skills');
  }

  DocumentReference<Map<String, dynamic>> _userRef(String uid) {
    return _firestore.collection('users').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _publicProfileRef(
    String uid,
  ) {
    return _firestore.collection('public_profiles').doc(uid);
  }

  // GET ALL SKILLS
  Stream<List<SkillModel>> getSkills(String uid) {
    return _skills(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => SkillModel.fromMap(doc.data()))
              .toList(),
        );
  }

  // ADD SKILL
  Future<void> addSkill(String uid, SkillModel skill) async {
    final userRef = _userRef(uid);
    final publicRef = _publicProfileRef(uid);
    final skillRef = _skills(uid).doc(skill.id);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw Exception('User profile not found');
      }

      final data = userSnapshot.data()!;

      final field = skill.type == 'offered'
          ? 'skillsOffered'
          : 'skillsWanted';

      final names = List<String>.from(data[field] ?? []);

      if (!names.contains(skill.name)) {
        names.add(skill.name);
      }

      transaction.set(skillRef, skill.toMap());

      transaction.update(userRef, {
        field: names,
      });

      // Update public profile only for offered skills.
      if (skill.type == 'offered') {
        transaction.set(
          publicRef,
          {
            'uid': uid,
            'skillsOffered': names,
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  // UPDATE SKILL
  Future<void> updateSkill(
    String uid,
    SkillModel skill,
  ) async {
    final userRef = _userRef(uid);
    final publicRef = _publicProfileRef(uid);
    final skillRef = _skills(uid).doc(skill.id);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final oldSkillSnapshot = await transaction.get(skillRef);

      if (!userSnapshot.exists || !oldSkillSnapshot.exists) {
        throw Exception('Skill not found');
      }

      final data = userSnapshot.data()!;

      final oldSkill = SkillModel.fromMap(
        oldSkillSnapshot.data()!,
      );

      final oldField = oldSkill.type == 'offered'
          ? 'skillsOffered'
          : 'skillsWanted';

      final newField = skill.type == 'offered'
          ? 'skillsOffered'
          : 'skillsWanted';

      final offered = List<String>.from(
        data['skillsOffered'] ?? [],
      );

      final wanted = List<String>.from(
        data['skillsWanted'] ?? [],
      );

      final oldList =
          oldField == 'skillsOffered' ? offered : wanted;

      final newList =
          newField == 'skillsOffered' ? offered : wanted;

      oldList.remove(oldSkill.name);

      if (!newList.contains(skill.name)) {
        newList.add(skill.name);
      }

      transaction.update(userRef, {
        'skillsOffered': offered,
        'skillsWanted': wanted,
      });

      transaction.set(skillRef, skill.toMap());

      // Keep public offered skills synchronized.
      transaction.set(
        publicRef,
        {
          'uid': uid,
          'skillsOffered': offered,
        },
        SetOptions(merge: true),
      );
    });
  }

  // DELETE SKILL
  Future<void> deleteSkill(
    String uid,
    SkillModel skill,
  ) async {
    final userRef = _userRef(uid);
    final publicRef = _publicProfileRef(uid);
    final skillRef = _skills(uid).doc(skill.id);

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);

      if (!userSnapshot.exists) {
        throw Exception('User profile not found');
      }

      final data = userSnapshot.data()!;

      final field = skill.type == 'offered'
          ? 'skillsOffered'
          : 'skillsWanted';

      final names = List<String>.from(data[field] ?? []);

      names.remove(skill.name);

      transaction.update(userRef, {
        field: names,
      });

      transaction.delete(skillRef);

      // Update public profile when an offered skill is deleted.
      if (skill.type == 'offered') {
        transaction.set(
          publicRef,
          {
            'uid': uid,
            'skillsOffered': names,
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  // MIGRATE OLD SIGNUP SKILLS
  Future<void> syncLegacySkills(String uid) async {
    final userSnapshot = await _userRef(uid).get();

    if (!userSnapshot.exists) return;

    final data = userSnapshot.data()!;

    final existingSnapshot = await _skills(uid).get();

    final existingOffered = existingSnapshot.docs
        .where((doc) => doc.data()['type'] == 'offered')
        .map((doc) => doc.data()['name'] as String)
        .toSet();

    final existingWanted = existingSnapshot.docs
        .where((doc) => doc.data()['type'] == 'wanted')
        .map((doc) => doc.data()['name'] as String)
        .toSet();

    final offered = List<String>.from(
      data['skillsOffered'] ?? [],
    );

    final wanted = List<String>.from(
      data['skillsWanted'] ?? [],
    );

    final batch = _firestore.batch();

    for (final name in offered) {
      if (existingOffered.contains(name)) continue;

      final id = 'legacy_offered_${name.hashCode}';

      final skill = SkillModel(
        id: id,
        name: name,
        type: 'offered',
        createdAt: DateTime.now(),
      );

      batch.set(_skills(uid).doc(id), skill.toMap());
    }

    for (final name in wanted) {
      if (existingWanted.contains(name)) continue;

      final id = 'legacy_wanted_${name.hashCode}';

      final skill = SkillModel(
        id: id,
        name: name,
        type: 'wanted',
        createdAt: DateTime.now(),
      );

      batch.set(_skills(uid).doc(id), skill.toMap());
    }

    await batch.commit();
  }
}
