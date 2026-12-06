
import 'dart:convert';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'package:skillswap_pro/features/skills/domain/skill_model.dart';
import 'package:skillswap_pro/features/skills/data/skill_repository.dart';

class MySkillsPage extends StatefulWidget {
  const MySkillsPage({super.key});

  @override
  State<MySkillsPage> createState() => _MySkillsPageState();
}

class _MySkillsPageState extends State<MySkillsPage> {
  final SkillRepository _repository =
      GetIt.instance<SkillRepository>();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _syncOldSkills();
  }

  Future<void> _syncOldSkills() async {
    final uid = _uid;
    debugPrint('CURRENT AUTH UID: $uid');
    if (uid == null) return;

    try {
      await _repository.syncLegacySkills(uid);
    } catch (e) {
      debugPrint('Skill sync error: $e');
    }
  }

  Future<void> _openSkillForm({
    SkillModel? skill,
    String defaultType = 'offered',
  }) async {
    final result = await showDialog<SkillModel>(
      context: context,
      builder: (context) => SkillFormDialog(
        skill: skill,
        initialType: defaultType,
      ),
    );

    final uid = _uid;

    if (result == null || uid == null) return;

    try {
      if (skill == null) {
        await _repository.addSkill(uid, result);
      } else {
        await _repository.updateSkill(uid, result);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            skill == null
                ? 'Skill added successfully'
                : 'Skill updated successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteSkill(SkillModel skill) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Text('Delete skill?'),
        content: Text(
          'Do you want to delete "${skill.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    final uid = _uid;

    if (confirm != true || uid == null) return;

    try {
      await _repository.deleteSkill(uid, skill);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete skill: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to view your skills.'),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          title: const Text(
            'My Skills',
            style: TextStyle(
              fontWeight: FontWeight.w700,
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
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelColor: theme.colorScheme.onPrimary,
                  unselectedLabelColor:
                      theme.colorScheme.onSurfaceVariant,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(text: 'I Can Teach'),
                    Tab(text: 'I Want to Learn'),
                  ],
                ),
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            _openSkillForm(defaultType: 'offered');
          },
          elevation: 3,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Add Skill',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SkillSwapDoodlePainter(
                    color: primary,
                  ),
                ),
              ),
            ),
            StreamBuilder<List<SkillModel>>(
              stream: _repository.getSkills(uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load skills. Please try again.',
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final skills = snapshot.data ?? [];

                return TabBarView(
                  children: [
                    _buildSkillList(
                      skills
                          .where((s) => s.type == 'offered')
                          .toList(),
                      'You have not added any teaching skills yet.',
                      'Share what you know with the community.',
                      Icons.lightbulb_outline_rounded,
                      'offered',
                    ),
                    _buildSkillList(
                      skills
                          .where((s) => s.type == 'wanted')
                          .toList(),
                      'You have not added any learning goals yet.',
                      'Discover something new and grow your skills.',
                      Icons.auto_stories_rounded,
                      'wanted',
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillList(
    List<SkillModel> skills,
    String emptyMessage,
    String subtitle,
    IconData emptyIcon,
    String type,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (skills.isEmpty) {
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
                  emptyIcon,
                  size: 52,
                  color: primary,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () {
                  _openSkillForm(defaultType: type);
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add a Skill'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: 4,
            right: 4,
            bottom: 14,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  type == 'offered'
                      ? 'Your teaching skills'
                      : 'Your learning goals',
                  style: theme.textTheme.titleMedium?.copyWith(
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
                  color: primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${skills.length} ${skills.length == 1 ? 'skill' : 'skills'}',
                  style: TextStyle(
                    color: primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...skills.map(_buildSkillCard),
      ],
    );
  }

  Widget _buildSkillCard(SkillModel skill) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMedia(skill),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 3),
                  Text(
                    skill.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (skill.description.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      skill.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.45,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _buildTag(
                        skill.level,
                        Icons.trending_up_rounded,
                        primary,
                      ),
                      if (skill.mediaUrl.isNotEmpty)
                        _buildTag(
                          skill.mediaType == 'video'
                              ? 'Video'
                              : 'Image',
                          skill.mediaType == 'video'
                              ? Icons.videocam_outlined
                              : Icons.image_outlined,
                          primary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 34,
              height: 34,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _openSkillForm(skill: skill);
                  } else if (value == 'delete') {
                    _deleteSkill(skill);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 19),
                        SizedBox(width: 10),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(
    String label,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedia(SkillModel skill) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    if (skill.mediaUrl.isEmpty) {
      return Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          color: primary.withOpacity(0.10),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 34,
          color: primary,
        ),
      );
    }

    if (skill.mediaType == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.network(
          skill.mediaUrl,
          width: 82,
          height: 82,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                Icons.broken_image_outlined,
                color: primary,
                size: 30,
              ),
            );
          },
        ),
      );
    }

    return Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: primary.withOpacity(0.10),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        Icons.play_circle_fill_rounded,
        size: 40,
        color: primary,
      ),
    );
  }
}

// ------------------------------------------------------------
// SKILL FORM DIALOG
// ------------------------------------------------------------

class SkillFormDialog extends StatefulWidget {
  final SkillModel? skill;
  final String initialType;

  const SkillFormDialog({
    super.key,
    this.skill,
    this.initialType = 'offered',
  });

  @override
  State<SkillFormDialog> createState() =>
      _SkillFormDialogState();
}

class _SkillFormDialogState extends State<SkillFormDialog> {
  static const String _cloudName = 'y9qtczu9';
  static const String _uploadPreset = 'skillswap_profile';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _level = 'Beginner';
  String _type = 'offered';
  String _mediaUrl = '';
  String _mediaType = '';

  XFile? _selectedFile;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _type = widget.initialType;

    final skill = widget.skill;

    if (skill != null) {
      _nameController.text = skill.name;
      _descriptionController.text = skill.description;
      _level = skill.level;
      _type = skill.type;
      _mediaUrl = skill.mediaUrl;
      _mediaType = skill.mediaType;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (file != null && mounted) {
      setState(() {
        _selectedFile = file;
        _mediaType = 'image';
      });
    }
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );

    if (file != null && mounted) {
      setState(() {
        _selectedFile = file;
        _mediaType = 'video';
      });
    }
  }

  Future<String> _uploadMedia(
    XFile file,
    String type,
  ) async {
    final resourceType =
        type == 'video' ? 'video' : 'image';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = 'skillswap/skills'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          await file.readAsBytes(),
          filename: file.name,
        ),
      );

    final streamedResponse = await request.send();
    final response =
        await http.Response.fromStream(streamedResponse);

    final responseData = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      final errorMessage = responseData is Map
          ? (responseData['error'] is Map
              ? responseData['error']['message']
              : null)
          : null;

      throw Exception(
        errorMessage ?? 'Media upload failed',
      );
    }

    return responseData['secure_url'] as String;
  }

  Future<void> _saveSkill() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      var finalMediaUrl = _mediaUrl;

      if (_selectedFile != null) {
        finalMediaUrl = await _uploadMedia(
          _selectedFile!,
          _mediaType,
        );
      }

      final skill = SkillModel(
        id: widget.skill?.id ??
            DateTime.now()
                .microsecondsSinceEpoch
                .toString(),
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        level: _level,
        type: _type,
        mediaUrl: finalMediaUrl,
        mediaType: finalMediaUrl.isEmpty ? '' : _mediaType,
        createdAt:
            widget.skill?.createdAt ?? DateTime.now(),
      );

      if (!mounted) return;

      Navigator.pop(context, skill);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildFormLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest
          .withOpacity(0.35),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withOpacity(0.5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        widget.skill == null
                            ? Icons.add_rounded
                            : Icons.edit_rounded,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.skill == null
                                ? 'Add a Skill'
                                : 'Edit Skill',
                            style: theme.textTheme.titleLarge
                                ?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Share your knowledge and grow together.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                _buildFormLabel('Skill name'),
                TextFormField(
                  controller: _nameController,
                  decoration: _inputDecoration(
                    'e.g. Flutter Development',
                    Icons.lightbulb_outline_rounded,
                  ),
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Please enter a skill name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                _buildFormLabel('Description'),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    'Tell others about this skill (optional)',
                    Icons.notes_rounded,
                  ),
                ),

                const SizedBox(height: 18),

                _buildFormLabel('Skill category'),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: _inputDecoration(
                    'Choose category',
                    Icons.category_outlined,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'offered',
                      child: Text('I Can Teach'),
                    ),
                    DropdownMenuItem(
                      value: 'wanted',
                      child: Text('I Want to Learn'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _type = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 18),

                _buildFormLabel('Skill level'),
                DropdownButtonFormField<String>(
                  initialValue: _level,
                  decoration: _inputDecoration(
                    'Choose your level',
                    Icons.trending_up_rounded,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Beginner',
                      child: Text('Beginner'),
                    ),
                    DropdownMenuItem(
                      value: 'Intermediate',
                      child: Text('Intermediate'),
                    ),
                    DropdownMenuItem(
                      value: 'Advanced',
                      child: Text('Advanced'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _level = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 22),

                _buildFormLabel('Skill image or video (optional)'),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _isSaving ? null : _pickImage,
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('Image'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _isSaving ? null : _pickVideo,
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Video'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (_selectedFile != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _mediaType == 'video'
                              ? Icons.video_file_outlined
                              : Icons.image_outlined,
                          color: primary,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            _selectedFile!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _selectedFile = null;
                                    _mediaType = _mediaUrl.isEmpty
                                        ? ''
                                        : _mediaType;
                                  });
                                },
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ] else if (_mediaUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 19,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Existing $_mediaType attached',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _mediaUrl = '';
                                    _mediaType = '';
                                    _selectedFile = null;
                                  });
                                },
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 26),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed:
                            _isSaving ? null : _saveSkill,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                widget.skill == null
                                    ? 'Add Skill'
                                    : 'Save Changes',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// MIXED SKILLSWAP DOODLE WALLPAPER
// ------------------------------------------------------------

class _Doodle {
  final double x;
  final double y;
  final double size;
  final double rotation;
  final int type;

  const _Doodle(
    this.x,
    this.y,
    this.size,
    this.rotation,
    this.type,
  );
}

class _SkillSwapDoodlePainter extends CustomPainter {
  final Color color;

  _SkillSwapDoodlePainter({required this.color});

  static const List<_Doodle> _doodles = [
    _Doodle(0.08, 0.06, 0.85, -0.18, 0),
    _Doodle(0.48, 0.04, 0.75, 0.22, 6),
    _Doodle(0.86, 0.10, 0.90, -0.12, 1),
    _Doodle(0.28, 0.17, 0.65, 0.32, 4),
    _Doodle(0.70, 0.22, 0.80, -0.30, 2),
    _Doodle(0.10, 0.30, 0.75, 0.20, 7),
    _Doodle(0.48, 0.32, 0.90, -0.22, 3),
    _Doodle(0.91, 0.38, 0.65, 0.15, 5),
    _Doodle(0.28, 0.44, 0.90, -0.35, 8),
    _Doodle(0.66, 0.49, 0.70, 0.25, 9),
    _Doodle(0.06, 0.56, 0.85, -0.25, 3),
    _Doodle(0.43, 0.61, 0.70, 0.32, 1),
    _Doodle(0.83, 0.62, 0.90, -0.18, 6),
    _Doodle(0.22, 0.72, 0.75, 0.20, 5),
    _Doodle(0.59, 0.77, 0.90, -0.28, 0),
    _Doodle(0.94, 0.82, 0.70, 0.30, 4),
    _Doodle(0.09, 0.91, 0.80, -0.15, 2),
    _Doodle(0.39, 0.94, 0.65, 0.25, 7),
    _Doodle(0.72, 0.93, 0.85, -0.22, 8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = color.withOpacity(0.17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final detail = Paint()
      ..color = color.withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color.withOpacity(0.035)
      ..style = PaintingStyle.fill;

    final random = math.Random(28);

    // Scattered positions are generated from a fixed seed.
    // This gives a natural mixed arrangement without
    // repeating horizontal rows.
    final items = <_Doodle>[
      ..._doodles,
      for (int i = 0; i < 45; i++)
        _Doodle(
          random.nextDouble(),
          random.nextDouble(),
          0.35 + random.nextDouble() * 0.45,
          (random.nextDouble() - 0.5) * 0.9,
          random.nextInt(10),
        ),
    ];

    for (final doodle in items) {
      final x = doodle.x * size.width;
      final y = doodle.y * size.height;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(doodle.rotation);
      canvas.scale(doodle.size);

      switch (doodle.type) {
        case 0:
          _drawBook(canvas, outline, detail, fill);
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
          _drawTrophy(canvas, outline, detail);
          break;
        case 9:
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
    Paint fill,
  ) {
    final left = Path()
      ..moveTo(-30, -20)
      ..quadraticBezierTo(-15, -27, 0, -18)
      ..lineTo(0, 20)
      ..quadraticBezierTo(-16, 12, -30, 20)
      ..close();

    final right = Path()
      ..moveTo(0, -18)
      ..quadraticBezierTo(15, -27, 30, -20)
      ..lineTo(30, 20)
      ..quadraticBezierTo(15, 12, 0, 20)
      ..close();

    canvas.drawPath(left, fill);
    canvas.drawPath(right, fill);
    canvas.drawPath(left, outline);
    canvas.drawPath(right, outline);

    canvas.drawLine(
      const Offset(0, -18),
      const Offset(0, 20),
      detail,
    );

    canvas.drawLine(
      const Offset(-23, -9),
      const Offset(-8, -12),
      detail,
    );

    canvas.drawLine(
      const Offset(8, -12),
      const Offset(23, -9),
      detail,
    );

    canvas.drawLine(
      const Offset(-23, -1),
      const Offset(-8, -4),
      detail,
    );

    canvas.drawLine(
      const Offset(8, -4),
      const Offset(23, -1),
      detail,
    );
  }

  void _drawBulb(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-13, 12)
      ..cubicTo(-34, -8, -22, -29, 0, -29)
      ..cubicTo(22, -29, 34, -8, 13, 12)
      ..lineTo(9, 20)
      ..lineTo(-9, 20)
      ..close();

    canvas.drawPath(path, outline);

    canvas.drawLine(
      const Offset(-9, 25),
      const Offset(9, 25),
      outline,
    );

    canvas.drawLine(
      const Offset(-7, 30),
      const Offset(7, 30),
      outline,
    );

    canvas.drawLine(
      const Offset(0, -37),
      const Offset(0, -45),
      detail,
    );

    canvas.drawLine(
      const Offset(-30, -28),
      const Offset(-37, -34),
      detail,
    );

    canvas.drawLine(
      const Offset(30, -28),
      const Offset(37, -34),
      detail,
    );

    canvas.drawLine(
      const Offset(-26, 0),
      const Offset(-35, 0),
      detail,
    );

    canvas.drawLine(
      const Offset(26, 0),
      const Offset(35, 0),
      detail,
    );
  }

  void _drawPencil(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final body = Path()
      ..moveTo(-8, -25)
      ..lineTo(8, -25)
      ..lineTo(8, 23)
      ..lineTo(0, 34)
      ..lineTo(-8, 23)
      ..close();

    canvas.drawPath(body, outline);

    canvas.drawLine(
      const Offset(-8, -17),
      const Offset(8, -17),
      detail,
    );

    canvas.drawLine(
      const Offset(-8, 20),
      const Offset(8, 20),
      detail,
    );

    canvas.drawLine(
      const Offset(-3, -25),
      const Offset(-3, 20),
      detail,
    );
  }

  void _drawChat(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final path = Path()
      ..moveTo(-28, -18)
      ..quadraticBezierTo(-28, -25, -20, -25)
      ..lineTo(20, -25)
      ..quadraticBezierTo(28, -25, 28, -18)
      ..lineTo(28, 9)
      ..quadraticBezierTo(28, 17, 20, 17)
      ..lineTo(0, 17)
      ..lineTo(-12, 28)
      ..lineTo(-9, 17)
      ..lineTo(-20, 17)
      ..quadraticBezierTo(-28, 17, -28, 9)
      ..close();

    canvas.drawPath(path, outline);

    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(-12 + i * 12, -4),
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
    final top = Path()
      ..moveTo(-32, -5)
      ..lineTo(0, -21)
      ..lineTo(32, -5)
      ..lineTo(0, 11)
      ..close();

    canvas.drawPath(top, outline);

    final base = Path()
      ..moveTo(-19, 2)
      ..lineTo(-19, 20)
      ..quadraticBezierTo(0, 33, 19, 20)
      ..lineTo(19, 2);

    canvas.drawPath(base, outline);

    canvas.drawLine(
      const Offset(32, -5),
      const Offset(32, 20),
      detail,
    );

    canvas.drawCircle(
      const Offset(32, 23),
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
      const Rect.fromLTWH(-25, -24, 50, 36),
      const Radius.circular(5),
    );

    canvas.drawRRect(screen, outline);

    canvas.drawLine(
      const Offset(-17, -16),
      const Offset(17, -16),
      detail,
    );

    canvas.drawLine(
      const Offset(-17, -8),
      const Offset(7, -8),
      detail,
    );

    final base = Path()
      ..moveTo(-31, 19)
      ..lineTo(31, 19)
      ..lineTo(23, 27)
      ..lineTo(-23, 27)
      ..close();

    canvas.drawPath(base, outline);

    canvas.drawLine(
      const Offset(-8, 22),
      const Offset(8, 22),
      detail,
    );
  }

  void _drawStar(
    Canvas canvas,
    Paint outline,
  ) {
    final path = Path();

    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? 25.0 : 10.0;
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
      25,
      outline,
    );

    canvas.drawLine(
      const Offset(0, 0),
      const Offset(0, -15),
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

    canvas.drawLine(
      const Offset(-9, -34),
      const Offset(9, -34),
      detail,
    );
  }

  void _drawTrophy(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final cup = Path()
      ..moveTo(-18, -24)
      ..lineTo(18, -24)
      ..lineTo(15, 2)
      ..quadraticBezierTo(0, 23, -15, 2)
      ..close();

    canvas.drawPath(cup, outline);

    canvas.drawArc(
      const Rect.fromLTWH(-30, -23, 18, 28),
      -math.pi / 2,
      math.pi,
      false,
      outline,
    );

    canvas.drawArc(
      const Rect.fromLTWH(12, -23, 18, 28),
      -math.pi / 2,
      -math.pi,
      false,
      outline,
    );

    canvas.drawLine(
      const Offset(0, 13),
      const Offset(0, 28),
      detail,
    );

    canvas.drawLine(
      const Offset(-13, 29),
      const Offset(13, 29),
      outline,
    );

    canvas.drawLine(
      const Offset(-9, 34),
      const Offset(9, 34),
      detail,
    );

    canvas.drawCircle(
      const Offset(0, -9),
      5,
      detail,
    );
  }

  void _drawPaperPlane(
    Canvas canvas,
    Paint outline,
    Paint detail,
  ) {
    final plane = Path()
      ..moveTo(-30, -12)
      ..lineTo(33, -25)
      ..lineTo(8, 27)
      ..lineTo(0, 5)
      ..close();

    canvas.drawPath(plane, outline);

    canvas.drawLine(
      const Offset(0, 5),
      const Offset(33, -25),
      detail,
    );

    canvas.drawLine(
      const Offset(0, 5),
      const Offset(-4, 19),
      detail,
    );
  }

  @override
  bool shouldRepaint(
    covariant _SkillSwapDoodlePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
