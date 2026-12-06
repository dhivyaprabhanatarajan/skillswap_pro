
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'package:skillswap_pro/features/profile/data/profile_repository.dart';
import 'package:skillswap_pro/features/profile/domain/user_model.dart';

class EditProfilePage extends StatefulWidget {
  final UserModel profile;

  const EditProfilePage({
    super.key,
    required this.profile,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _locationController;
  late final TextEditingController _offeredController;
  late final TextEditingController _wantedController;

  late final TextEditingController _occupationController;
  late final TextEditingController _languagesController;
  late final TextEditingController _interestsController;
  late final TextEditingController _availabilityController;

  final ImagePicker _picker = ImagePicker();
  final _repository = GetIt.instance<ProfileRepository>();

  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  late String _gender;
  late String _preferredMethod;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.profile.name);
    _bioController = TextEditingController(text: widget.profile.bio);
    _locationController = TextEditingController(text: widget.profile.location);

    _offeredController = TextEditingController(
      text: widget.profile.skillsOffered.join(', '),
    );

    _wantedController = TextEditingController(
      text: widget.profile.skillsWanted.join(', '),
    );

    _occupationController = TextEditingController(
      text: widget.profile.occupation,
    );

    _languagesController = TextEditingController(
      text: widget.profile.languages.join(', '),
    );

    _interestsController = TextEditingController(
      text: widget.profile.interests.join(', '),
    );

    _availabilityController = TextEditingController(
      text: widget.profile.availability,
    );

    const genders = [
      'Male',
      'Female',
      'Other',
      'Prefer not to say',
    ];

    const methods = [
      'Online',
      'Offline',
      'Both',
    ];

    _gender = genders.contains(widget.profile.gender)
        ? widget.profile.gender
        : 'Prefer not to say';

    _preferredMethod = methods.contains(widget.profile.preferredMethod)
        ? widget.profile.preferredMethod
        : 'Online';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _offeredController.dispose();
    _wantedController.dispose();
    _occupationController.dispose();
    _languagesController.dispose();
    _interestsController.dispose();
    _availabilityController.dispose();

    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? helper,
    IconData? icon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      prefixIcon: icon != null ? Icon(icon) : null,
      filled: true,
      fillColor: colors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: colors.primary.withOpacity(0.22),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: colors.primary,
          width: 1.6,
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to select image: $e')),
      );
    }
  }

  Future<String?> _uploadProfilePhoto() async {
    if (_selectedImage == null || _selectedImageBytes == null) {
      return null;
    }

    const cloudName = 'y9qtczu9';
    const uploadPreset = 'skillswap_profile';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = uploadPreset;
    request.fields['folder'] = 'skillswap/profiles';

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        _selectedImageBytes!,
        filename: _selectedImage!.name,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return responseData['secure_url'] as String;
    }

    final errorMessage = responseData is Map
        ? (responseData['error'] is Map
            ? responseData['error']['message']
            : null)
        : null;

    throw Exception(errorMessage ?? 'Cloudinary upload failed');
  }

  List<String> _parseList(String value) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      String? photoUrl;

      if (_selectedImage != null) {
        photoUrl = await _uploadProfilePhoto();
      }

      final updatedData = <String, dynamic>{
        'name': _nameController.text.trim(),
        'bio': _bioController.text.trim(),
        'location': _locationController.text.trim(),
        'gender': _gender,
        'preferredMethod': _preferredMethod,
        'skillsOffered': _parseList(_offeredController.text),
        'skillsWanted': _parseList(_wantedController.text),
        'occupation': _occupationController.text.trim(),
        'languages': _parseList(_languagesController.text),
        'interests': _parseList(_interestsController.text),
        'availability': _availabilityController.text.trim(),
      };

      if (photoUrl != null) {
        updatedData['photoUrl'] = photoUrl;
      }

      await _repository.updateProfile(
        widget.profile.uid,
        updatedData,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-screen doodle background.
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _EditProfileDoodlePainter(colors.primary),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),

          // Scrollable page content stays above the doodles.
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _isSaving ? null : _pickImage,
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 60,
                                  backgroundImage: _selectedImageBytes != null
                                      ? MemoryImage(_selectedImageBytes!)
                                      : widget.profile.photoUrl.isNotEmpty
                                          ? NetworkImage(widget.profile.photoUrl)
                                          : null,
                                  child: _selectedImageBytes == null &&
                                          widget.profile.photoUrl.isEmpty
                                      ? const Icon(Icons.person, size: 60)
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: CircleAvatar(
                                    radius: 19,
                                    backgroundColor: colors.primary,
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: _isSaving ? null : _pickImage,
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Change Profile Photo'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDecoration(
                        label: 'Full Name',
                        icon: Icons.person,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _bioController,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        label: 'About Me',
                        hint: 'Tell others about yourself',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _occupationController,
                      decoration: _inputDecoration(
                        label: 'Occupation',
                        hint: 'Student, Developer, Designer...',
                        icon: Icons.work_outline,
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _locationController,
                      decoration: _inputDecoration(
                        label: 'Location',
                        icon: Icons.location_on,
                      ),
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      decoration: _inputDecoration(label: 'Gender'),
                      items: const [
                        'Male',
                        'Female',
                        'Other',
                        'Prefer not to say',
                      ].map((value) {
                        return DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _gender = value;
                                });
                              }
                            },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _offeredController,
                      decoration: _inputDecoration(
                        label: 'Skills I Offer',
                        hint: 'Flutter, Drawing, UI Design',
                        helper: 'Separate skills with commas',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _wantedController,
                      decoration: _inputDecoration(
                        label: 'Skills I Want to Learn',
                        hint: 'Photography, Cooking, Guitar',
                        helper: 'Separate skills with commas',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _languagesController,
                      decoration: _inputDecoration(
                        label: 'Languages Spoken',
                        hint: 'English, Tamil, Hindi',
                        helper: 'Separate languages with commas',
                        icon: Icons.language,
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _interestsController,
                      decoration: _inputDecoration(
                        label: 'Interests',
                        hint: 'Reading, Music, Sports',
                        helper: 'Separate interests with commas',
                        icon: Icons.favorite_outline,
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _availabilityController,
                      decoration: _inputDecoration(
                        label: 'Availability',
                        hint: 'Weekends, Evenings, Weekdays',
                        helper: 'When are you available for skill exchange?',
                        icon: Icons.access_time,
                      ),
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _preferredMethod,
                      decoration: _inputDecoration(
                        label: 'Preferred Learning Method',
                      ),
                      items: const [
                        'Online',
                        'Offline',
                        'Both',
                      ].map((value) {
                        return DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _preferredMethod = value;
                                });
                              }
                            },
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveProfile,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(
                          _isSaving ? 'Saving...' : 'Save Changes',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================
// EDIT PROFILE DOODLE PAINTER
// =============================================

class _EditProfileDoodlePainter extends CustomPainter {
  final Color color;

  _EditProfileDoodlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final line = Paint()
      ..color = color.withOpacity(0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color.withOpacity(0.055)
      ..style = PaintingStyle.fill;

    final random = math.Random(42);

    const spacing = 125.0;

    final columns = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;

    for (int row = 0; row < rows; row++) {
      for (int column = 0; column < columns; column++) {
        final x = column * spacing + 25;
        final y = row * spacing + 25;

        final offsetX = random.nextDouble() * 28;
        final offsetY = random.nextDouble() * 28;

        canvas.save();
        canvas.translate(x + offsetX, y + offsetY);

        switch ((row + column) % 5) {
          case 0:
            _drawBook(canvas, line, fill);
            break;
          case 1:
            _drawBulb(canvas, line, fill);
            break;
          case 2:
            _drawPencil(canvas, line, fill);
            break;
          case 3:
            _drawStar(canvas, line);
            break;
          case 4:
            _drawChat(canvas, line, fill);
            break;
        }

        canvas.restore();
      }
    }

    final smallDetails = Paint()
      ..color = color.withOpacity(0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    for (int i = 0; i < 45; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = 3 + random.nextDouble() * 4;

      canvas.drawCircle(
        Offset(x, y),
        radius,
        smallDetails,
      );
    }
  }

  void _drawBook(Canvas canvas, Paint line, Paint fill) {
    final path = Path()
      ..moveTo(-24, -17)
      ..quadraticBezierTo(-12, -23, 0, -15)
      ..quadraticBezierTo(12, -23, 24, -17)
      ..lineTo(24, 18)
      ..quadraticBezierTo(12, 10, 0, 19)
      ..quadraticBezierTo(-12, 10, -24, 18)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);

    canvas.drawLine(
      const Offset(0, -15),
      const Offset(0, 19),
      line,
    );

    canvas.drawLine(
      const Offset(-17, -7),
      const Offset(-6, -5),
      line,
    );

    canvas.drawLine(
      const Offset(7, -5),
      const Offset(17, -7),
      line,
    );
  }

  void _drawBulb(Canvas canvas, Paint line, Paint fill) {
    final path = Path()
      ..moveTo(0, -25)
      ..cubicTo(-24, -25, -29, 0, -13, 14)
      ..lineTo(-10, 22)
      ..lineTo(10, 22)
      ..lineTo(13, 14)
      ..cubicTo(29, 0, 24, -25, 0, -25);

    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);

    canvas.drawLine(
      const Offset(-9, 24),
      const Offset(9, 24),
      line,
    );

    canvas.drawLine(
      const Offset(-7, 29),
      const Offset(7, 29),
      line,
    );

    canvas.drawLine(
      const Offset(0, -15),
      const Offset(0, 8),
      line,
    );

    canvas.drawLine(
      const Offset(-7, -5),
      const Offset(0, 8),
      line,
    );

    canvas.drawLine(
      const Offset(7, -5),
      const Offset(0, 8),
      line,
    );

    canvas.drawLine(
      const Offset(0, -34),
      const Offset(0, -42),
      line,
    );

    canvas.drawLine(
      const Offset(-27, -22),
      const Offset(-34, -28),
      line,
    );

    canvas.drawLine(
      const Offset(27, -22),
      const Offset(34, -28),
      line,
    );
  }

  void _drawPencil(Canvas canvas, Paint line, Paint fill) {
    final path = Path()
      ..moveTo(-7, 20)
      ..lineTo(-10, 29)
      ..lineTo(-1, 25)
      ..lineTo(19, -13)
      ..lineTo(13, -17)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);

    canvas.drawLine(
      const Offset(13, -17),
      const Offset(19, -13),
      line,
    );

    canvas.drawLine(
      const Offset(-7, 20),
      const Offset(-1, 25),
      line,
    );
  }

  void _drawStar(Canvas canvas, Paint line) {
    final path = Path()
      ..moveTo(0, -20)
      ..quadraticBezierTo(3, -4, 18, 0)
      ..quadraticBezierTo(3, 4, 0, 20)
      ..quadraticBezierTo(-3, 4, -18, 0)
      ..quadraticBezierTo(-3, -4, 0, -20)
      ..close();

    canvas.drawPath(path, line);
  }

  void _drawChat(Canvas canvas, Paint line, Paint fill) {
    final path = Path()
      ..moveTo(-25, -16)
      ..quadraticBezierTo(-25, -22, -18, -22)
      ..lineTo(18, -22)
      ..quadraticBezierTo(25, -22, 25, -15)
      ..lineTo(25, 10)
      ..quadraticBezierTo(25, 17, 18, 17)
      ..lineTo(-8, 17)
      ..lineTo(-20, 27)
      ..lineTo(-17, 17)
      ..quadraticBezierTo(-25, 17, -25, 10)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);

    for (double x = -10; x <= 10; x += 10) {
      canvas.drawCircle(
        Offset(x, -3),
        2,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _EditProfileDoodlePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
