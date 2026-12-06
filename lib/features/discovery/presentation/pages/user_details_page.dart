
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:skillswap_pro/features/profile/domain/user_model.dart';

class UserDetailsPage extends StatefulWidget {
  final UserModel user;

  const UserDetailsPage({
    super.key,
    required this.user,
  });

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  bool _sending = false;

  Future<void> _sendExchangeRequest() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return;

    if (currentUser.uid == widget.user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You cannot send a request to yourself."),
        ),
      );
      return;
    }

    setState(() => _sending = true);

    try {
      final firestore = FirebaseFirestore.instance;

      // Check for an existing pending request.
      final existing = await firestore
          .collection('exchange_requests')
          .where('senderId', isEqualTo: currentUser.uid)
          .where('receiverId', isEqualTo: widget.user.uid)
          .where('status', isEqualTo: 'pending')
          .get();

      if (existing.docs.isNotEmpty) {
        throw Exception('You have already sent a pending request.');
      }

      await firestore.collection('exchange_requests').add({
        'senderId': currentUser.uid,
        'senderName': currentUser.displayName ??
            currentUser.email ??
            'SkillSwap Member',
        'receiverId': widget.user.uid,
        'receiverName': widget.user.name,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Exchange request sent successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundImage: user.photoUrl.isNotEmpty
                        ? NetworkImage(user.photoUrl)
                        : null,
                    child: user.photoUrl.isEmpty
                        ? const Icon(Icons.person, size: 48)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name.isEmpty
                        ? 'SkillSwap Member'
                        : user.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (user.location.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(user.location),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            if (user.bio.trim().isNotEmpty) ...[
              _buildSectionTitle(context, 'About'),
              const SizedBox(height: 8),
              Text(user.bio),
              const SizedBox(height: 24),
            ],

            _buildSectionTitle(context, 'Skills I Can Teach'),
            const SizedBox(height: 10),
            _buildSkills(
              context,
              user.skillsOffered,
              'No skills added yet.',
            ),

            const SizedBox(height: 26),

            _buildSectionTitle(context, 'Skills I Want to Learn'),
            const SizedBox(height: 10),
            _buildSkills(
              context,
              user.skillsWanted,
              'No learning skills added yet.',
            ),

            if (user.preferredMethod.trim().isNotEmpty) ...[
              const SizedBox(height: 26),
              _buildSectionTitle(
                context,
                'Preferred Learning Method',
              ),
              const SizedBox(height: 8),
              Text(user.preferredMethod),
            ],

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending ? null : _sendExchangeRequest,
                icon: _sending
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.swap_horiz),
                label: Text(
                  _sending
                      ? 'Sending...'
                      : 'Send Exchange Request',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    String title,
  ) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildSkills(
    BuildContext context,
    List<String> skills,
    String emptyMessage,
  ) {
    if (skills.isEmpty) {
      return Text(
        emptyMessage,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.grey,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills.map((skill) {
        return Chip(
          label: Text(skill),
          visualDensity: VisualDensity.compact,
        );
      }).toList(),
    );
  }
}
