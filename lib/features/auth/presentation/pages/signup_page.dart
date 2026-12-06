
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/auth_service.dart';
import '../../../profile/data/profile_repository.dart';
import '../../../profile/domain/user_model.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _skillsOfferedController = TextEditingController();
  final _skillsWantedController = TextEditingController();

  final _authService = GetIt.instance<AuthService>();
  final _profileRepository = GetIt.instance<ProfileRepository>();

  String _gender = 'Prefer not to say';
  String _preferredMethod = 'Online';

  bool _isLoading = false;
  bool _obscurePassword = true;

  List<String> _parseSkills(String value) {
    return value
        .split(',')
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // CREATE FIREBASE ACCOUNT
      final credential = await _authService.signUpWithEmail(
        _emailController.text.trim(),
        _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Account creation failed.');
      }

      // CREATE USER PROFILE
      final userModel = UserModel(
        uid: user.uid,
        name: _nameController.text.trim(),
        email: user.email ?? _emailController.text.trim(),
        gender: _gender,
        skillsOffered: _parseSkills(
          _skillsOfferedController.text,
        ),
        skillsWanted: _parseSkills(
          _skillsWantedController.text,
        ),
        preferredMethod: _preferredMethod,
        createdAt: DateTime.now(),
      );

      // SAVE PROFILE TO FIRESTORE
      await _profileRepository.createProfile(userModel);

      if (mounted) {
        context.go('/discover');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Signup failed'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _skillsOfferedController.dispose();
    _skillsWantedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Join SkillSwap',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Learn something new. Share what you know.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 30),

                // NAME
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter your name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // EMAIL
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // PASSWORD
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // CONFIRM PASSWORD
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // GENDER
                DropdownButtonFormField<String>(
                  initialValue: _gender,
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Male',
                      child: Text('Male'),
                    ),
                    DropdownMenuItem(
                      value: 'Female',
                      child: Text('Female'),
                    ),
                    DropdownMenuItem(
                      value: 'Other',
                      child: Text('Other'),
                    ),
                    DropdownMenuItem(
                      value: 'Prefer not to say',
                      child: Text('Prefer not to say'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _gender = value);
                    }
                  },
                ),

                const SizedBox(height: 16),

                // SKILLS OFFERED
                TextFormField(
                  controller: _skillsOfferedController,
                  decoration: const InputDecoration(
                    labelText: 'Skills Offered',
                    hintText: 'Flutter, Python, Photoshop',
                    helperText: 'Separate multiple skills with commas',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter at least one skill you can teach';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // SKILLS WANTED
                TextFormField(
                  controller: _skillsWantedController,
                  decoration: const InputDecoration(
                    labelText: 'Skills Wanted',
                    hintText: 'UI Design, Java, Photography',
                    helperText: 'Separate multiple skills with commas',
                    prefixIcon: Icon(Icons.lightbulb_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter at least one skill you want to learn';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // PREFERRED METHOD
                DropdownButtonFormField<String>(
                  initialValue: _preferredMethod,
                  decoration: const InputDecoration(
                    labelText: 'Preferred Exchange Method',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Online',
                      child: Text('Online'),
                    ),
                    DropdownMenuItem(
                      value: 'Offline',
                      child: Text('Offline'),
                    ),
                    DropdownMenuItem(
                      value: 'Both',
                      child: Text('Both'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _preferredMethod = value);
                    }
                  },
                ),

                const SizedBox(height: 30),

                // SIGNUP BUTTON
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _signup,
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Create Account'),
                  ),
                ),

                const SizedBox(height: 16),

                TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text(
                    'Already have an account? Login',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
