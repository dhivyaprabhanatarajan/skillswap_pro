
import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:skillswap_pro/features/auth/data/auth_service.dart';
import 'package:skillswap_pro/features/profile/data/profile_repository.dart';
import 'package:skillswap_pro/features/skills/data/skill_repository.dart';
import 'package:skillswap_pro/features/discovery/data/discover_repository.dart';

final getIt = GetIt.instance;

void setupDependencies() {
  getIt.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instance,
  );

  getIt.registerLazySingleton<AuthService>(
    () => AuthService(),
  );

  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepository(getIt<FirebaseFirestore>()),
  );

  getIt.registerLazySingleton<SkillRepository>(
    () => SkillRepository(getIt<FirebaseFirestore>()),
  );

  getIt.registerLazySingleton<DiscoverRepository>(
    () => DiscoverRepository(getIt<FirebaseFirestore>()),
  );
}
