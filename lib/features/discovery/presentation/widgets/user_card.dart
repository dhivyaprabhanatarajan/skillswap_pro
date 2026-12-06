
import 'package:flutter/material.dart';
import 'package:skillswap_pro/features/profile/domain/user_model.dart';

class UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;

  const UserCard({
    super.key,
    required this.user,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withOpacity(0.09),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(25),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // Original decorative circles
              Positioned(
                right: -28,
                top: -35,
                child: Container(
                  height: 125,
                  width: 125,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary.withOpacity(0.055),
                  ),
                ),
              ),

              Positioned(
                right: 25,
                bottom: -55,
                child: Container(
                  height: 115,
                  width: 115,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.secondary.withOpacity(0.055),
                  ),
                ),
              ),

              // NEW: Visible doodle decoration inside the card
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _UserCardDoodlePainter(colors.primary),
                  ),
                ),
              ),

              // Original card content
              Padding(
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildProfileImage(colors),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name.isEmpty
                                    ? 'SkillSwap Member'
                                    : user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              if (user.location.trim().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      size: 15,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        user.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: colors.onSurface.withOpacity(0.65),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          height: 34,
                          width: 34,
                          decoration: BoxDecoration(
                            color: colors.primary.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),

                    // Bio
                    if (user.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 17),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.format_quote_rounded,
                            color: colors.primary.withOpacity(0.75),
                            size: 21,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              user.bio,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.45,
                                color: colors.onSurface.withOpacity(0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // Skills section
                    if (user.skillsOffered.isNotEmpty) ...[
                      const SizedBox(height: 17),
                      Divider(
                        height: 1,
                        color: colors.outline.withOpacity(0.15),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            height: 30,
                            width: 30,
                            decoration: BoxDecoration(
                              color: colors.primary.withOpacity(0.09),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 17,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Skills I Can Teach',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${user.skillsOffered.length} skills',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurface.withOpacity(0.55),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user.skillsOffered.take(3).map((skill) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.primary.withOpacity(0.16),
                              ),
                            ),
                            child: Text(
                              skill,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (user.skillsOffered.length > 3) ...[
                        const SizedBox(height: 7),
                        Text(
                          '+ ${user.skillsOffered.length - 3} more skills',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: 14),

                    // Bottom label
                    Row(
                      children: [
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 17,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Explore skill exchange',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.school_outlined,
                          size: 20,
                          color: colors.primary.withOpacity(0.65),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImage(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.primary.withOpacity(0.45),
          width: 1.8,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary.withOpacity(0.08),
        ),
        child: CircleAvatar(
          radius: 30,
          backgroundColor: colors.primary.withOpacity(0.10),
          backgroundImage: user.photoUrl.isNotEmpty
              ? NetworkImage(user.photoUrl)
              : null,
          child: user.photoUrl.isEmpty
              ? Icon(
                  Icons.person_rounded,
                  size: 34,
                  color: colors.primary,
                )
              : null,
        ),
      ),
    );
  }
}

// =============================================
// USER CARD DOODLE PAINTER
// =============================================

class _UserCardDoodlePainter extends CustomPainter {
  final Color color;

  _UserCardDoodlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withOpacity(0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Small star near the right side
    _drawStar(
      canvas,
      Offset(size.width - 25, size.height * 0.30),
      8,
      line,
    );

    // Small book doodle
    canvas.save();
    canvas.translate(size.width - 28, size.height * 0.55);
    canvas.rotate(-0.12);

    final book = Path()
      ..moveTo(-12, -9)
      ..quadraticBezierTo(-6, -13, 0, -8)
      ..quadraticBezierTo(6, -13, 12, -9)
      ..lineTo(12, 10)
      ..quadraticBezierTo(5, 5, 0, 10)
      ..quadraticBezierTo(-5, 5, -12, 10)
      ..close();

    canvas.drawPath(book, line);
    canvas.drawLine(
      const Offset(0, -8),
      const Offset(0, 10),
      line,
    );

    canvas.restore();

    // Small decorative sparkle near bottom-right
    _drawStar(
      canvas,
      Offset(size.width - 23, size.height * 0.82),
      6,
      line,
    );

    // Tiny decorative dots
    canvas.drawCircle(
      Offset(size.width - 48, size.height * 0.39),
      2,
      line,
    );

    canvas.drawCircle(
      Offset(size.width - 48, size.height * 0.76),
      2,
      line,
    );
  }

  void _drawStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + 2,
        center.dy - 2,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + 2,
        center.dy + 2,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - 2,
        center.dy + 2,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - 2,
        center.dy - 2,
        center.dx,
        center.dy - radius,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant _UserCardDoodlePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
