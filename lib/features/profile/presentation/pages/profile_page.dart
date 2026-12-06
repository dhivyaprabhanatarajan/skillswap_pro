import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'package:skillswap_pro/features/auth/data/auth_service.dart';
import 'package:skillswap_pro/features/profile/data/profile_repository.dart';
import 'package:skillswap_pro/features/profile/domain/user_model.dart';
import 'package:skillswap_pro/features/profile/presentation/pages/edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _repository = GetIt.instance<ProfileRepository>();

  late Future<UserModel?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    final user = FirebaseAuth.instance.currentUser;

    _profileFuture = user == null
        ? Future.value(null)
        : _loadAndMigrateProfile(user.uid);
  }

  Future<UserModel?> _loadAndMigrateProfile(String uid) async {
    final profile = await _repository.getProfile(uid);

    if (profile != null) {
      await _repository.migratePublicProfile(uid);
    }

    return profile;
  }

  Future<void> _openEditProfile(UserModel profile) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfilePage(profile: profile),
      ),
    );

    if (!mounted) return;

    if (updated == true) {
      setState(() {
        _loadProfile();
      });
    }
  }

  Future<void> _logout() async {
    try {
      await GetIt.instance<AuthService>().logout();

      if (mounted) {
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Logout failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in again'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ProfileDoodlePainter(primary),
            ),
          ),
          FutureBuilder<UserModel?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: primary),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading profile: ${snapshot.error}',
                  ),
                );
              }

              final profile = snapshot.data;

              if (profile == null) {
                return const Center(
                  child: Text('Profile not found in Firestore'),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: primary.withOpacity(0.18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.045),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 55,
                            backgroundColor: primary.withOpacity(0.12),
                            backgroundImage: profile.photoUrl.isNotEmpty
                                ? NetworkImage(profile.photoUrl)
                                : null,
                            child: profile.photoUrl.isEmpty
                                ? Icon(
                                    Icons.person_rounded,
                                    size: 55,
                                    color: primary,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            profile.name,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            profile.email,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface
                                  .withOpacity(0.65),
                            ),
                          ),
                          if (profile.occupation.isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                profile.occupation,
                                style: TextStyle(
                                  color: primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    _buildSection(
                      'About Me',
                      profile.bio.isEmpty
                          ? 'No bio added yet'
                          : profile.bio,
                      Icons.person_outline_rounded,
                    ),

                    _buildSection(
                      'Occupation',
                      profile.occupation.isEmpty
                          ? 'Not specified'
                          : profile.occupation,
                      Icons.work_outline_rounded,
                    ),

                    _buildSection(
                      'Gender',
                      profile.gender.isEmpty
                          ? 'Not specified'
                          : profile.gender,
                      Icons.person_rounded,
                    ),

                    _buildSection(
                      'Location',
                      profile.location.isEmpty
                          ? 'Not specified'
                          : profile.location,
                      Icons.location_on_outlined,
                    ),

                    _buildSection(
                      'Languages Spoken',
                      profile.languages.isEmpty
                          ? 'Not specified'
                          : profile.languages.join(', '),
                      Icons.language_rounded,
                    ),

                    _buildSection(
                      'Interests',
                      profile.interests.isEmpty
                          ? 'Not specified'
                          : profile.interests.join(', '),
                      Icons.favorite_outline_rounded,
                    ),

                    _buildSection(
                      'Availability',
                      profile.availability.isEmpty
                          ? 'Not specified'
                          : profile.availability,
                      Icons.access_time_rounded,
                    ),

                    _buildSection(
                      'Preferred Method',
                      profile.preferredMethod,
                      Icons.devices_rounded,
                    ),

                    const SizedBox(height: 8),

                    _buildSection(
                      'Skills I Offer',
                      profile.skillsOffered.isEmpty
                          ? 'No skills added'
                          : profile.skillsOffered.join(', '),
                      Icons.lightbulb_outline_rounded,
                    ),

                    _buildSection(
                      'Skills I Want to Learn',
                      profile.skillsWanted.isEmpty
                          ? 'No skills added'
                          : profile.skillsWanted.join(', '),
                      Icons.school_outlined,
                    ),

                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _openEditProfile(profile),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text(
                          'Edit Profile',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Logout',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    String title,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: primary.withOpacity(0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: primary,
            size: 21,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: theme.colorScheme.onSurface.withOpacity(0.75),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileDoodlePainter extends CustomPainter {
  final Color color;

  _ProfileDoodlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.27)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void drawStar(double x, double y, double radius) {
      final path = Path();

      for (int i = 0; i < 10; i++) {
        final angle = -math.pi / 2 + i * math.pi / 5;
        final r = i.isEven ? radius : radius * 0.42;

        final point = Offset(
          x + math.cos(angle) * r,
          y + math.sin(angle) * r,
        );

        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }

      path.close();
      canvas.drawPath(path, paint);
    }

    void drawHeadphones(double x, double y) {
      final path = Path()
        ..moveTo(x - 11, y + 2)
        ..lineTo(x - 11, y - 5)
        ..quadraticBezierTo(x, y - 22, x + 11, y - 5)
        ..lineTo(x + 11, y + 2);

      canvas.drawPath(path, paint);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x - 11, y + 5),
            width: 6,
            height: 12,
          ),
          const Radius.circular(3),
        ),
        paint,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x + 11, y + 5),
            width: 6,
            height: 12,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
    }

    void drawCamera(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y),
            width: 29,
            height: 20,
          ),
          const Radius.circular(4),
        ),
        paint,
      );

      canvas.drawCircle(Offset(x, y), 6, paint);

      final top = Path()
        ..moveTo(x - 8, y - 10)
        ..lineTo(x - 4, y - 15)
        ..lineTo(x + 5, y - 15)
        ..lineTo(x + 8, y - 10);

      canvas.drawPath(top, paint);
    }

    void drawCoffee(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 10, y - 8, 19, 19),
          const Radius.circular(3),
        ),
        paint,
      );

      canvas.drawArc(
        Rect.fromLTWH(x + 6, y - 5, 10, 12),
        -math.pi / 2,
        math.pi,
        false,
        paint,
      );

      canvas.drawLine(
        Offset(x - 7, y + 14),
        Offset(x + 9, y + 14),
        paint,
      );

      canvas.drawArc(
        Rect.fromLTWH(x - 6, y - 20, 7, 11),
        math.pi / 2,
        -math.pi,
        false,
        paint,
      );

      canvas.drawArc(
        Rect.fromLTWH(x + 1, y - 20, 7, 11),
        math.pi / 2,
        -math.pi,
        false,
        paint,
      );
    }

    void drawLaptop(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y - 3),
            width: 27,
            height: 19,
          ),
          const Radius.circular(2),
        ),
        paint,
      );

      canvas.drawLine(
        Offset(x - 17, y + 9),
        Offset(x + 17, y + 9),
        paint,
      );

      canvas.drawLine(
        Offset(x - 17, y + 9),
        Offset(x - 13, y + 12),
        paint,
      );

      canvas.drawLine(
        Offset(x + 17, y + 9),
        Offset(x + 13, y + 12),
        paint,
      );
    }

    void drawGlasses(double x, double y) {
      canvas.drawCircle(Offset(x - 9, y), 7, paint);
      canvas.drawCircle(Offset(x + 9, y), 7, paint);

      canvas.drawLine(
        Offset(x - 2, y),
        Offset(x + 2, y),
        paint,
      );

      canvas.drawLine(
        Offset(x - 16, y - 2),
        Offset(x - 21, y - 5),
        paint,
      );

      canvas.drawLine(
        Offset(x + 16, y - 2),
        Offset(x + 21, y - 5),
        paint,
      );
    }

    void drawMusicNote(double x, double y) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x - 4, y + 10),
          width: 9,
          height: 6,
        ),
        paint,
      );

      canvas.drawLine(
        Offset(x, y + 9),
        Offset(x, y - 13),
        paint,
      );

      canvas.drawLine(
        Offset(x, y - 13),
        Offset(x + 13, y - 9),
        paint,
      );

      canvas.drawLine(
        Offset(x + 13, y - 9),
        Offset(x + 13, y + 4),
        paint,
      );

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + 9, y + 5),
          width: 9,
          height: 6,
        ),
        paint,
      );
    }

    void drawBall(double x, double y) {
      canvas.drawCircle(Offset(x, y), 12, paint);

      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(x, y),
          radius: 9,
        ),
        0,
        math.pi,
        false,
        paint,
      );

      canvas.drawLine(
        Offset(x - 9, y - 7),
        Offset(x + 9, y + 7),
        paint,
      );
    }

    final random = math.Random(42);

    for (int i = 0; i < 48; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;

      switch (i % 8) {
        case 0:
          drawStar(x, y, 7 + random.nextDouble() * 5);
          break;
        case 1:
          drawHeadphones(x, y);
          break;
        case 2:
          drawCamera(x, y);
          break;
        case 3:
          drawCoffee(x, y);
          break;
        case 4:
          drawLaptop(x, y);
          break;
        case 5:
          drawGlasses(x, y);
          break;
        case 6:
          drawMusicNote(x, y);
          break;
        case 7:
          drawBall(x, y);
          break;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ProfileDoodlePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}