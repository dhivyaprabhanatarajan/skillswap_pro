
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:skillswap_pro/features/messages/presentation/pages/chat_page.dart';

class Messages extends StatefulWidget {
  const Messages({super.key});

  @override
  State<Messages> createState() => _MessagesState();
}

class _MessagesState extends State<Messages> {
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  void openChat(
    BuildContext context,
    String requestId,
    String userName,
  ) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => ChatPage(
          requestId: requestId,
          otherUserName: userName,
        ),
      ),
    );
  }

  String formatConversationDate(dynamic value) {
    if (value is! Timestamp) return 'Date unavailable';

    final date = value.toDate();
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final messageDay =
        DateTime(date.year, date.month, date.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final time = '$displayHour:$minute $period';

    if (messageDay == today) {
      return 'Today • $time';
    }

    if (messageDay == yesterday) {
      return 'Yesterday • $time';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = _monthName(date.month);

    if (date.year == now.year) {
      return '$day $month • $time';
    }

    return '$day $month ${date.year} • $time';
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return months[month - 1];
  }

  String formatStartedDate(dynamic value) {
    if (value is! Timestamp) return 'Date unavailable';

    final date = value.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthName(date.month);

    return '$day $month ${date.year}';
  }

  @override
  void dispose() {
    _searchController.dispose();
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

    final requests = FirebaseFirestore.instance
        .collection('exchange_requests');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MessagesDoodlePainter(primary),
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search conversations...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: primary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor:
                        theme.colorScheme.surface.withOpacity(0.94),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(17),
                      borderSide: BorderSide(
                        color: primary.withOpacity(0.12),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(17),
                      borderSide: BorderSide(
                        color: primary.withOpacity(0.13),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(17),
                      borderSide: BorderSide(
                        color: primary.withOpacity(0.65),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: requests
                      .where('receiverId', isEqualTo: uid)
                      .snapshots(),
                  builder: (context, receivedSnapshot) {
                    if (receivedSnapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error: ${receivedSnapshot.error}',
                        ),
                      );
                    }

                    if (receivedSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return Center(
                        child:
                            CircularProgressIndicator(color: primary),
                      );
                    }

                    return StreamBuilder<
                        QuerySnapshot<Map<String, dynamic>>>(
                      stream: requests
                          .where('senderId', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, sentSnapshot) {
                        if (sentSnapshot.hasError) {
                          return Center(
                            child: Text(
                              'Error: ${sentSnapshot.error}',
                            ),
                          );
                        }

                        if (sentSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(
                            child: CircularProgressIndicator(
                              color: primary,
                            ),
                          );
                        }

                        final allRequests = [
                          ...receivedSnapshot.data!.docs,
                          ...sentSnapshot.data!.docs,
                        ];

                        final acceptedRequests =
                            allRequests.where((doc) {
                          return doc.data()['status'] == 'accepted';
                        }).toList();

                        if (acceptedRequests.isEmpty) {
                          return Center(
                            child: Container(
                              margin: const EdgeInsets.all(28),
                              padding: const EdgeInsets.all(25),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface
                                    .withOpacity(0.93),
                                borderRadius:
                                    BorderRadius.circular(22),
                                border: Border.all(
                                  color: primary.withOpacity(0.12),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 45,
                                    color: primary,
                                  ),
                                  const SizedBox(height: 13),
                                  const Text(
                                    'No conversations yet',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Your accepted skill exchanges will appear here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme
                                          .colorScheme.onSurface
                                          .withOpacity(0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final filteredRequests =
                            acceptedRequests.where((doc) {
                          final data = doc.data();
                          final isReceiver =
                              data['receiverId'] == uid;

                          final userName = isReceiver
                              ? data['senderName'] ?? 'Unknown User'
                              : data['receiverName'] ?? 'Unknown User';

                          return userName
                              .toString()
                              .toLowerCase()
                              .contains(_searchQuery);
                        }).toList();

                        if (filteredRequests.isEmpty) {
                          return Center(
                            child: Text(
                              'No conversations found',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.65),
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            14, 2, 14, 20,
                          ),
                          itemCount: filteredRequests.length,
                          itemBuilder: (context, index) {
                            final doc = filteredRequests[index];
                            final data = doc.data();

                            final isReceiver =
                                data['receiverId'] == uid;

                            final userName = isReceiver
                                ? data['senderName'] ?? 'Unknown User'
                                : data['receiverName'] ?? 'Unknown User';

                            final initials = userName
                                .toString()
                                .trim()
                                .split(' ')
                                .where((part) => part.isNotEmpty)
                                .take(2)
                                .map((part) => part[0].toUpperCase())
                                .join();

                            final originalDate = data['createdAt'];

                            return StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>>(
                              stream: requests
                                  .doc(doc.id)
                                  .collection('messages')
                                  .orderBy(
                                    'createdAt',
                                    descending: true,
                                  )
                                  .limit(1)
                                  .snapshots(),
                              builder: (
                                context,
                                messageSnapshot,
                              ) {
                                Timestamp? latestDate;

                                if (messageSnapshot.hasData &&
                                    messageSnapshot
                                        .data!.docs.isNotEmpty) {
                                  final value = messageSnapshot
                                      .data!.docs.first
                                      .data()['createdAt'];

                                  if (value is Timestamp) {
                                    latestDate = value;
                                  }
                                }

                                final dateText = latestDate != null
                                    ? formatConversationDate(latestDate)
                                    : 'Started: ${formatStartedDate(originalDate)}';

                                return Container(
                                  margin: const EdgeInsets.only(
                                    bottom: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface
                                        .withOpacity(0.94),
                                    borderRadius:
                                        BorderRadius.circular(17),
                                    border: Border.all(
                                      color:
                                          primary.withOpacity(0.13),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withOpacity(0.035),
                                        blurRadius: 7,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: InkWell(
                                    borderRadius:
                                        BorderRadius.circular(17),
                                    onTap: () {
                                      openChat(
                                        context,
                                        doc.id,
                                        userName.toString(),
                                      );
                                    },
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 11,
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 23,
                                            backgroundColor: primary
                                                .withOpacity(0.13),
                                            child: Text(
                                              initials.isEmpty
                                                  ? '?'
                                                  : initials,
                                              style: TextStyle(
                                                color: primary,
                                                fontWeight:
                                                    FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment
                                                      .start,
                                              children: [
                                                Text(
                                                  userName.toString(),
                                                  maxLines: 1,
                                                  overflow: TextOverflow
                                                      .ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Tap to continue chatting',
                                                  maxLines: 1,
                                                  overflow: TextOverflow
                                                      .ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: theme
                                                        .colorScheme
                                                        .onSurface
                                                        .withOpacity(0.58),
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .access_time_rounded,
                                                      size: 12,
                                                      color: primary
                                                          .withOpacity(0.8),
                                                    ),
                                                    const SizedBox(
                                                        width: 5),
                                                    Flexible(
                                                      child: Text(
                                                        dateText,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface
                                                              .withOpacity(
                                                                  0.58),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (messageSnapshot.hasError)
                                                  const Text(
                                                    'Could not load latest message date',
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons
                                                .arrow_forward_ios_rounded,
                                            size: 15,
                                            color: primary
                                                .withOpacity(0.75),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessagesDoodlePainter extends CustomPainter {
  final Color color;

  _MessagesDoodlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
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

    void drawPencil(double x, double y) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(-0.65);

      final rect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -17, 8, 34),
        const Radius.circular(2),
      );

      canvas.drawRRect(rect, paint);
      canvas.drawLine(
        const Offset(-4, -17),
        const Offset(0, -24),
        paint,
      );
      canvas.drawLine(
        const Offset(4, -17),
        const Offset(0, -24),
        paint,
      );

      canvas.restore();
    }

    void drawBook(double x, double y) {
      final path = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 12, y - 7, x + 24, y)
        ..lineTo(x + 24, y + 22)
        ..quadraticBezierTo(x + 12, y + 16, x, y + 22)
        ..close();

      canvas.drawPath(path, paint);
      canvas.drawLine(
        Offset(x + 12, y),
        Offset(x + 12, y + 20),
        paint,
      );
    }

    void drawBubble(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 27, 19),
          const Radius.circular(6),
        ),
        paint,
      );

      final tail = Path()
        ..moveTo(x + 7, y + 19)
        ..lineTo(x + 5, y + 24)
        ..lineTo(x + 13, y + 19);

      canvas.drawPath(tail, paint);
    }

    final random = math.Random(27);

    for (int i = 0; i < 32; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;

      switch (i % 4) {
        case 0:
          drawStar(x, y, 7 + random.nextDouble() * 5);
          break;
        case 1:
          drawPencil(x, y);
          break;
        case 2:
          drawBook(x, y);
          break;
        case 3:
          drawBubble(x, y);
          break;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MessagesDoodlePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
