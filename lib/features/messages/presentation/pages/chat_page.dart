
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatPage extends StatefulWidget {
  final String requestId;
  final String otherUserName;

  const ChatPage({
    super.key,
    required this.requestId,
    required this.otherUserName,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController =
      TextEditingController();

  bool _sending = false;

  Future<void> sendMessage() async {
    final user = FirebaseAuth.instance.currentUser;
    final message = _messageController.text.trim();

    if (user == null || message.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      await FirebaseFirestore.instance
          .collection('exchange_requests')
          .doc(widget.requestId)
          .collection('messages')
          .add({
        'senderId': user.uid,
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _messageController.clear();
    } catch (e, stackTrace) {
      debugPrint('MESSAGE SEND ERROR: $e');
      debugPrint('MESSAGE ERROR STACK: $stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  String formatDate(dynamic value) {
    if (value is! Timestamp) return 'Date unavailable';

    final date = value.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String formatTime(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate();
    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:$minute $period';
  }

  String formatMessageDate(DateTime date) {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final messageDay =
        DateTime(date.year, date.month, date.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (messageDay == today) {
      return 'Today';
    }

    if (messageDay == yesterday) {
      return 'Yesterday';
    }

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    final month = months[date.month - 1];

    if (date.year == now.year) {
      return '${date.day} $month';
    }

    return '${date.day} $month ${date.year}';
  }

  bool isDifferentDay(
    Timestamp? previous,
    Timestamp? current,
  ) {
    if (current == null) return false;
    if (previous == null) return true;

    final previousDate = previous.toDate();
    final currentDate = current.toDate();

    return previousDate.year != currentDate.year ||
        previousDate.month != currentDate.month ||
        previousDate.day != currentDate.day;
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first')),
      );
    }

    final requestRef = FirebaseFirestore.instance
        .collection('exchange_requests')
        .doc(widget.requestId);

    final messagesStream = requestRef
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: primary.withOpacity(0.13),
              child: Icon(
                Icons.person_rounded,
                color: primary,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'SkillSwap conversation',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ChatDoodlePainter(primary),
            ),
          ),
          Column(
            children: [
              StreamBuilder<
                  DocumentSnapshot<Map<String, dynamic>>>(
                stream: requestRef.snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  final createdAt = data?['createdAt'];
                  final date = formatDate(createdAt);

                  return Container(
                    margin: const EdgeInsets.fromLTRB(
                      14, 12, 14, 8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface
                          .withOpacity(0.94),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: primary.withOpacity(0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 15,
                          color: primary,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Conversation started • $date',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: messagesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Error: ${snapshot.error}'),
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return Center(
                        child:
                            CircularProgressIndicator(color: primary),
                      );
                    }

                    final messages = snapshot.data?.docs ?? [];

                    if (messages.isEmpty) {
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.all(25),
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface
                                .withOpacity(0.94),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.forum_rounded,
                                size: 42,
                                color: primary,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Start your conversation!',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Share ideas and learn something new.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        15, 8, 15, 16,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final data = messages[index].data();

                        final isMe = data['senderId'] == uid;
                        final text =
                            data['text']?.toString() ?? '';

                        final currentValue = data['createdAt'];
                        final currentTimestamp =
                            currentValue is Timestamp
                                ? currentValue
                                : null;

                        Timestamp? previousTimestamp;

                        if (index > 0) {
                          final previousValue = messages[index - 1]
                              .data()['createdAt'];

                          if (previousValue is Timestamp) {
                            previousTimestamp = previousValue;
                          }
                        }

                        final showDateSeparator = isDifferentDay(
                          previousTimestamp,
                          currentTimestamp,
                        );

                        final time = formatTime(currentValue);

                        return Column(
                          children: [
                            if (showDateSeparator &&
                                currentTimestamp != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface
                                        .withOpacity(0.94),
                                    borderRadius:
                                        BorderRadius.circular(18),
                                    border: Border.all(
                                      color:
                                          primary.withOpacity(0.14),
                                    ),
                                  ),
                                  child: Text(
                                    formatMessageDate(
                                      currentTimestamp.toDate(),
                                    ),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: theme
                                          .colorScheme.onSurface
                                          .withOpacity(0.7),
                                    ),
                                  ),
                                ),
                              ),
                            Align(
                              alignment: isMe
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(
                                  bottom: 7,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width *
                                          0.55,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? primary
                                      : theme.colorScheme.surface,
                                  borderRadius: BorderRadius.only(
                                    topLeft:
                                        const Radius.circular(16),
                                    topRight:
                                        const Radius.circular(16),
                                    bottomLeft:
                                        Radius.circular(isMe ? 16 : 5),
                                    bottomRight:
                                        Radius.circular(isMe ? 5 : 16),
                                  ),
                                  border: isMe
                                      ? null
                                      : Border.all(
                                          color: primary
                                              .withOpacity(0.12),
                                        ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        text,
                                        style: TextStyle(
                                          color: isMe
                                              ? Colors.white
                                              : theme.colorScheme
                                                  .onSurface,
                                          fontSize: 13,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                    if (time.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        time,
                                        style: TextStyle(
                                          color: isMe
                                              ? Colors.white
                                                  .withOpacity(0.75)
                                              : theme.colorScheme
                                                  .onSurface
                                                  .withOpacity(0.5),
                                          fontSize: 9,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  12, 10, 12, 12,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          minLines: 1,
                          maxLines: 4,
                          textCapitalization:
                              TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            filled: true,
                            fillColor: theme.colorScheme
                                .surfaceContainerHighest
                                .withOpacity(0.55),
                            contentPadding:
                                const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(25),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Material(
                        color: primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _sending ? null : sendMessage,
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: Center(
                              child: _sending
                                  ? const SizedBox(
                                      width: 19,
                                      height: 19,
                                      child:
                                          CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.send_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatDoodlePainter extends CustomPainter {
  final Color color;

  _ChatDoodlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    void star(double x, double y, double r) {
      final path = Path();

      for (int i = 0; i < 10; i++) {
        final angle = -math.pi / 2 + i * math.pi / 5;
        final radius = i.isEven ? r : r * 0.42;

        final point = Offset(
          x + math.cos(angle) * radius,
          y + math.sin(angle) * radius,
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

    void book(double x, double y) {
      final path = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 12, y - 7, x + 24, y)
        ..lineTo(x + 24, y + 23)
        ..quadraticBezierTo(x + 12, y + 16, x, y + 23)
        ..close();

      canvas.drawPath(path, paint);
      canvas.drawLine(
        Offset(x + 12, y),
        Offset(x + 12, y + 20),
        paint,
      );
    }

    void bulb(double x, double y) {
      canvas.drawCircle(Offset(x, y), 9, paint);
      canvas.drawLine(
        Offset(x - 5, y + 8),
        Offset(x - 3, y + 14),
        paint,
      );
      canvas.drawLine(
        Offset(x + 5, y + 8),
        Offset(x + 3, y + 14),
        paint,
      );
      canvas.drawLine(
        Offset(x - 3, y + 14),
        Offset(x + 3, y + 14),
        paint,
      );
      canvas.drawLine(
        Offset(x - 2, y + 18),
        Offset(x + 2, y + 18),
        paint,
      );
    }

    void bubble(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 27, 19),
          const Radius.circular(6),
        ),
        paint,
      );

      canvas.drawLine(
        Offset(x + 7, y + 19),
        Offset(x + 5, y + 24),
        paint,
      );
    }

    final random = math.Random(19);

    for (int i = 0; i < 30; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;

      switch (i % 4) {
        case 0:
          star(x, y, 7 + random.nextDouble() * 5);
          break;
        case 1:
          book(x, y);
          break;
        case 2:
          bulb(x, y);
          break;
        case 3:
          bubble(x, y);
          break;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChatDoodlePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
