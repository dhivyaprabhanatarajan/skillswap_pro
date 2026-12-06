
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:skillswap_pro/features/messages/presentation/pages/chat_page.dart';

class ExchangesPage extends StatelessWidget {
  const ExchangesPage({super.key});

  Future<void> updateRequest(
    String requestId,
    String status,
  ) async {
    await FirebaseFirestore.instance
        .collection('exchange_requests')
        .doc(requestId)
        .update({'status': status});
  }

  void openChat(
    BuildContext context,
    String requestId,
    String userName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          requestId: requestId,
          otherUserName: userName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login first'),
        ),
      );
    }

    final requests = FirebaseFirestore.instance
        .collection('exchange_requests');

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          title: const Text(
            'Exchanges',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(58),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withOpacity(0.65),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  labelColor: theme.colorScheme.onPrimary,
                  unselectedLabelColor:
                      theme.colorScheme.onSurfaceVariant,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: const [
                    Tab(text: 'Pending'),
                    Tab(text: 'Accepted'),
                    Tab(text: 'Rejected'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ExchangeDoodlePainter(
                    color: primary,
                  ),
                ),
              ),
            ),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: requests
                  .where('receiverId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, receivedSnapshot) {
                if (receivedSnapshot.hasError) {
                  return _errorView(
                    'Error: ${receivedSnapshot.error}',
                  );
                }

                if (receivedSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: requests
                      .where('senderId', isEqualTo: uid)
                      .snapshots(),
                  builder: (context, sentSnapshot) {
                    if (sentSnapshot.hasError) {
                      return _errorView(
                        'Error: ${sentSnapshot.error}',
                      );
                    }

                    if (sentSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final allRequests = [
                      ...receivedSnapshot.data!.docs,
                      ...sentSnapshot.data!.docs,
                    ];

                    return TabBarView(
                      children: [
                        _buildRequestTab(
                          context,
                          allRequests,
                          uid,
                          'pending',
                        ),
                        _buildRequestTab(
                          context,
                          allRequests,
                          uid,
                          'accepted',
                        ),
                        _buildRequestTab(
                          context,
                          allRequests,
                          uid,
                          'rejected',
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildRequestTab(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> allRequests,
    String uid,
    String selectedStatus,
  ) {
    final filteredRequests = allRequests.where((doc) {
      final status =
          (doc.data()['status'] ?? 'pending').toString();
      return status == selectedStatus;
    }).toList();

    if (filteredRequests.isEmpty) {
      return _buildEmptyState(
        context,
        selectedStatus,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: 4,
            right: 4,
            bottom: 16,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _getSectionTitle(selectedStatus),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredRequests.length} ${filteredRequests.length == 1 ? 'request' : 'requests'}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...filteredRequests.map((doc) {
          final data = doc.data();

          final isReceiver = data['receiverId'] == uid;

          final userName = isReceiver
              ? data['senderName'] ?? 'Unknown User'
              : data['receiverName'] ?? 'Unknown User';

          return _buildRequestCard(
            context: context,
            requestId: doc.id,
            userName: userName.toString(),
            status: selectedStatus,
            isReceiver: isReceiver,
          );
        }),
      ],
    );
  }

  String _getSectionTitle(String status) {
    switch (status) {
      case 'pending':
        return 'Waiting for a response';
      case 'accepted':
        return 'Your active exchanges';
      case 'rejected':
        return 'Past requests';
      default:
        return 'Your exchanges';
    }
  }

  Widget _buildRequestCard({
    required BuildContext context,
    required String requestId,
    required String userName,
    required String status,
    required bool isReceiver,
  }) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    final statusColor = _getStatusColor(context, status);
    final initials = userName.trim().isEmpty
        ? '?'
        : userName.trim()[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.96),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: theme.colorScheme.outlineVariant
              .withOpacity(0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.045),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 51,
                  height: 51,
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.11),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: primary,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isReceiver
                            ? 'Sent you an exchange request'
                            : 'You sent an exchange request',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(
                  context,
                  status,
                  statusColor,
                ),
              ],
            ),

            const SizedBox(height: 17),

            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant
                  .withOpacity(0.55),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Icon(
                  _getStatusIcon(status),
                  size: 18,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getStatusDescription(
                      status,
                      isReceiver,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),

            if (status == 'pending' && isReceiver) ...[
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _handleRequestAction(
                          context,
                          requestId,
                          'rejected',
                        );
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                      ),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            theme.colorScheme.error,
                        side: BorderSide(
                          color: theme.colorScheme.error
                              .withOpacity(0.5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        _handleRequestAction(
                          context,
                          requestId,
                          'accepted',
                        );
                      },
                      icon: const Icon(
                        Icons.check_rounded,
                        size: 18,
                      ),
                      label: const Text('Accept'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (status == 'accepted') ...[
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    openChat(
                      context,
                      requestId,
                      userName,
                    );
                  },
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                  ),
                  label: const Text('Open Conversation'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    String status,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getStatusIcon(status),
            size: 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(
    BuildContext context,
    String status,
  ) {
    switch (status) {
      case 'accepted':
        return Colors.green.shade700;
      case 'rejected':
        return Theme.of(context).colorScheme.error;
      default:
        return Colors.orange.shade800;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'accepted':
        return Icons.check_circle_outline_rounded;
      case 'rejected':
        return Icons.cancel_outlined;
      default:
        return Icons.schedule_rounded;
    }
  }

  String _getStatusDescription(
    String status,
    bool isReceiver,
  ) {
    switch (status) {
      case 'accepted':
        return 'Your exchange is accepted. Start chatting!';
      case 'rejected':
        return 'This exchange request was declined.';
      default:
        return isReceiver
            ? 'Review this request and decide whether to accept.'
            : 'Waiting for the other person to respond.';
    }
  }

  Future<void> _handleRequestAction(
    BuildContext context,
    String requestId,
    String status,
  ) async {
    try {
      await updateRequest(requestId, status);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'accepted'
                ? 'Exchange request accepted!'
                : 'Exchange request rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    }
  }

  Widget _buildEmptyState(
    BuildContext context,
    String status,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    IconData icon;
    String title;
    String subtitle;

    switch (status) {
      case 'accepted':
        icon = Icons.handshake_outlined;
        title = 'No active exchanges yet';
        subtitle =
            'Once someone accepts an exchange request, your conversations will appear here.';
        break;
      case 'rejected':
        icon = Icons.inbox_outlined;
        title = 'No rejected requests';
        subtitle =
            'Requests that are declined will appear here.';
        break;
      default:
        icon = Icons.hourglass_empty_rounded;
        title = 'No pending requests';
        subtitle =
            'When you send or receive an exchange request, it will appear here.';
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.09),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: primary,
                size: 49,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// MIXED SKILLSWAP DOODLE BACKGROUND
// ------------------------------------------------------------

class _ExchangeDoodlePainter extends CustomPainter {
  final Color color;

  _ExchangeDoodlePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(82);

    final outline = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final detail = Paint()
      ..color = color.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final doodleCount =
        ((size.width * size.height) / 9500).round().clamp(20, 100);

    for (int i = 0; i < doodleCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final scale = 0.45 + random.nextDouble() * 0.55;
      final rotation = (random.nextDouble() - 0.5) * 1.0;
      final type = random.nextInt(9);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);
      canvas.scale(scale);

      switch (type) {
        case 0:
          _drawBook(canvas, outline, detail);
          break;
        case 1:
          _drawBulb(canvas, outline, detail);
          break;
        case 2:
          _drawPencil(canvas, outline, detail);
          break;
        case 3:
          _drawChat(canvas, outline, detail);
          break;
        case 4:
          _drawCap(canvas, outline, detail);
          break;
        case 5:
          _drawLaptop(canvas, outline, detail);
          break;
        case 6:
          _drawStar(canvas, outline);
          break;
        case 7:
          _drawClock(canvas, outline, detail);
          break;
        case 8:
          _drawPaperPlane(canvas, outline, detail);
          break;
      }

      canvas.restore();
    }
  }

  void _drawBook(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final left = Path()
      ..moveTo(-28, -19)
      ..quadraticBezierTo(-13, -26, 0, -17)
      ..lineTo(0, 19)
      ..quadraticBezierTo(-15, 12, -28, 19)
      ..close();

    final right = Path()
      ..moveTo(0, -17)
      ..quadraticBezierTo(15, -26, 28, -19)
      ..lineTo(28, 19)
      ..quadraticBezierTo(15, 12, 0, 19)
      ..close();

    canvas.drawPath(left, outline);
    canvas.drawPath(right, outline);

    canvas.drawLine(
      const Offset(0, -17),
      const Offset(0, 19),
      detail,
    );

    canvas.drawLine(
      const Offset(-22, -7),
      const Offset(-7, -10),
      detail,
    );

    canvas.drawLine(
      const Offset(7, -10),
      const Offset(22, -7),
      detail,
    );
  }

  void _drawBulb(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-12, 11)
      ..cubicTo(-32, -9, -22, -28, 0, -28)
      ..cubicTo(22, -28, 32, -9, 12, 11)
      ..lineTo(8, 20)
      ..lineTo(-8, 20)
      ..close();

    canvas.drawPath(path, outline);

    canvas.drawLine(
      const Offset(-8, 25),
      const Offset(8, 25),
      outline,
    );

    canvas.drawLine(
      const Offset(-6, 30),
      const Offset(6, 30),
      outline,
    );

    canvas.drawLine(
      const Offset(0, -36),
      const Offset(0, -43),
      detail,
    );

    canvas.drawLine(
      const Offset(-30, -27),
      const Offset(-36, -33),
      detail,
    );

    canvas.drawLine(
      const Offset(30, -27),
      const Offset(36, -33),
      detail,
    );
  }

  void _drawPencil(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-7, -25)
      ..lineTo(7, -25)
      ..lineTo(7, 22)
      ..lineTo(0, 33)
      ..lineTo(-7, 22)
      ..close();

    canvas.drawPath(path, outline);

    canvas.drawLine(
      const Offset(-7, -17),
      const Offset(7, -17),
      detail,
    );

    canvas.drawLine(
      const Offset(-7, 19),
      const Offset(7, 19),
      detail,
    );
  }

  void _drawChat(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-27, -18)
      ..quadraticBezierTo(-27, -24, -20, -24)
      ..lineTo(20, -24)
      ..quadraticBezierTo(27, -24, 27, -18)
      ..lineTo(27, 9)
      ..quadraticBezierTo(27, 16, 20, 16)
      ..lineTo(0, 16)
      ..lineTo(-12, 26)
      ..lineTo(-9, 16)
      ..lineTo(-20, 16)
      ..quadraticBezierTo(-27, 16, -27, 9)
      ..close();

    canvas.drawPath(path, outline);

    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(-11 + i * 11, -4),
        2,
        detail,
      );
    }
  }

  void _drawCap(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-30, -5)
      ..lineTo(0, -20)
      ..lineTo(30, -5)
      ..lineTo(0, 10)
      ..close();

    canvas.drawPath(path, outline);

    canvas.drawLine(
      const Offset(-18, 2),
      const Offset(-18, 19),
      outline,
    );

    canvas.drawLine(
      const Offset(18, 2),
      const Offset(18, 19),
      outline,
    );

    canvas.drawLine(
      const Offset(-18, 19),
      const Offset(18, 19),
      detail,
    );

    canvas.drawLine(
      const Offset(30, -5),
      const Offset(30, 18),
      detail,
    );

    canvas.drawCircle(
      const Offset(30, 21),
      3,
      detail,
    );
  }

  void _drawLaptop(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final screen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-24, -23, 48, 35),
      const Radius.circular(5),
    );

    canvas.drawRRect(screen, outline);

    canvas.drawLine(
      const Offset(-16, -14),
      const Offset(16, -14),
      detail,
    );

    final base = Path()
      ..moveTo(-30, 18)
      ..lineTo(30, 18)
      ..lineTo(22, 26)
      ..lineTo(-22, 26)
      ..close();

    canvas.drawPath(base, outline);
  }

  void _drawStar(
    Canvas canvas,
    Paint outline,
  ) {
    final path = Path();

    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? 24.0 : 10.0;
      final angle = -math.pi / 2 + i * math.pi / 5;

      final point = Offset(
        radius * math.cos(angle),
        radius * math.sin(angle),
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    path.close();
    canvas.drawPath(path, outline);
  }

  void _drawClock(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    canvas.drawCircle(
      Offset.zero,
      24,
      outline,
    );

    canvas.drawLine(
      const Offset(0, 0),
      const Offset(0, -14),
      detail,
    );

    canvas.drawLine(
      const Offset(0, 0),
      const Offset(12, 7),
      detail,
    );

    canvas.drawCircle(
      Offset.zero,
      2,
      outline,
    );
  }

  void _drawPaperPlane(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-29, -11)
      ..lineTo(32, -24)
      ..lineTo(8, 26)
      ..lineTo(0, 5)
      ..close();

    canvas.drawPath(path, outline);

    canvas.drawLine(
      const Offset(0, 5),
      const Offset(32, -24),
      detail,
    );
  }

  @override
  bool shouldRepaint(
    covariant _ExchangeDoodlePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
