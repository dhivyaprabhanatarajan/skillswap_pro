
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

import 'package:skillswap_pro/features/profile/domain/user_model.dart';
import 'package:skillswap_pro/features/discovery/data/discover_repository.dart';
import 'package:skillswap_pro/features/discovery/presentation/pages/user_details_page.dart';
import 'package:skillswap_pro/features/discovery/presentation/widgets/discover_search_bar.dart';
import 'package:skillswap_pro/features/discovery/presentation/widgets/user_card.dart';

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final DiscoverRepository _repository =
      GetIt.instance<DiscoverRepository>();

  final TextEditingController _searchController =
      TextEditingController();

  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];

  bool _isLoading = true;
  String? _error;

  String _selectedMethod = 'All';
  String _selectedLocation = '';

  bool get _isSearching =>
      _searchController.text.trim().isNotEmpty;

  bool get _hasActiveFilters =>
      _selectedMethod != 'All' ||
      _selectedLocation.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        if (!mounted) return;

        setState(() {
          _error = 'Please log in to discover users.';
          _isLoading = false;
        });
        return;
      }

      final users = await _repository.getUsers(currentUser.uid);

      if (!mounted) return;

      setState(() {
        _allUsers = users
            .where((user) => user.name.trim().isNotEmpty)
            .toList();
        _isLoading = false;
        _error = null;
      });

      _applyFilters();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load users. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final query = _searchController.text.trim().toLowerCase();
    final location = _selectedLocation.trim().toLowerCase();

    final results = _allUsers.where((user) {
      final nameMatches = user.name.toLowerCase().contains(query);

      final offeredMatches = user.skillsOffered.any(
        (skill) => skill.toLowerCase().contains(query),
      );

      final wantedMatches = user.skillsWanted.any(
        (skill) => skill.toLowerCase().contains(query),
      );

      final searchMatches = query.isEmpty ||
          nameMatches ||
          offeredMatches ||
          wantedMatches;

      final locationMatches = location.isEmpty ||
          user.location.toLowerCase().contains(location);

      final methodMatches = _selectedMethod == 'All' ||
          user.preferredMethod == _selectedMethod;

      return searchMatches && locationMatches && methodMatches;
    }).toList();

    if (!mounted) return;

    setState(() {
      _filteredUsers = results;
    });
  }

  Future<void> _showFilters() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        return _DiscoverFilterSheet(
          initialMethod: _selectedMethod,
          initialLocation: _selectedLocation,
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      _selectedMethod = result['method'] ?? 'All';
      _selectedLocation = result['location'] ?? '';
    });

    _applyFilters();
  }

  void _clearFilters() {
    setState(() {
      _selectedMethod = 'All';
      _selectedLocation = '';
    });

    _applyFilters();
  }

  void _refreshUsers() {
    _searchController.clear();

    setState(() {
      _selectedMethod = 'All';
      _selectedLocation = '';
      _isLoading = true;
      _error = null;
    });

    _loadUsers();
  }

  void _openUserDetails(UserModel user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserDetailsPage(user: user),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Discover',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _refreshUsers,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            _buildBackgroundDoodles(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeBanner(context),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: DiscoverSearchBar(
                          controller: _searchController,
                          onChanged: (_) => _applyFilters(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _buildFilterButton(context),
                    ],
                  ),

                  if (_hasActiveFilters) ...[
                    const SizedBox(height: 12),
                    _buildActiveFilters(context),
                  ],

                  const SizedBox(height: 22),

                  Row(
                    children: [
                      Text(
                        _isSearching
                            ? 'Search Results'
                            : 'People to Explore',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (!_isLoading && _error == null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withOpacity(0.09),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_filteredUsers.length} found',
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: _buildContent(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =============================================
  // REPEATING SKILLSWAP DOODLE WALLPAPER
  // =============================================

  Widget _buildBackgroundDoodles(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _SkillSwapDoodlePainter(
            Theme.of(context).colorScheme.primary,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 2,
            top: -8,
            child: Transform.rotate(
              angle: 0.18,
              child: Icon(
                Icons.lightbulb_outline_rounded,
                size: 45,
                color: colors.onPrimaryContainer.withOpacity(0.42),
              ),
            ),
          ),
          Positioned(
            right: 45,
            bottom: -10,
            child: Icon(
              Icons.menu_book_rounded,
              size: 38,
              color: colors.onPrimaryContainer.withOpacity(0.38),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discover. Connect. Learn.',
                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Find people, share your skills and learn something new.',
                      style: TextStyle(
                        color: colors.onPrimaryContainer.withOpacity(0.8),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: colors.onPrimaryContainer.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.groups_rounded,
                  size: 32,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.primary.withOpacity(0.09),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: _showFilters,
        borderRadius: BorderRadius.circular(15),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.tune_rounded,
                color: colors.primary,
                size: 25,
              ),
              if (_hasActiveFilters)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilters(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (_selectedMethod != 'All')
          _filterChip(colors, Icons.laptop_rounded, _selectedMethod),
        if (_selectedLocation.isNotEmpty)
          _filterChip(
            colors,
            Icons.location_on_outlined,
            _selectedLocation,
          ),
        TextButton(
          onPressed: _clearFilters,
          child: const Text('Clear all'),
        ),
      ],
    );
  }

  Widget _filterChip(
    ColorScheme colors,
    IconData icon,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: colors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.primary.withOpacity(0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return _buildEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Something went wrong',
        message: _error!,
        action: ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _isLoading = true;
              _error = null;
            });
            _loadUsers();
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Try Again'),
        ),
      );
    }

    if (_filteredUsers.isEmpty) {
      return _buildEmptyState(
        icon: Icons.people_outline_rounded,
        title: _allUsers.isEmpty
            ? 'No users yet'
            : 'No matches found',
        message: _allUsers.isEmpty
            ? 'Invite someone to join SkillSwap and start learning together!'
            : 'Try another search or adjust your filters.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: _filteredUsers.length,
      itemBuilder: (context, index) {
        final user = _filteredUsers[index];

        if (_isSearching) {
          final colors = Theme.of(context).colorScheme;

          return Card(
            color: colors.surface,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: colors.outline.withOpacity(0.15),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 5,
              ),
              leading: CircleAvatar(
                backgroundColor: colors.primary.withOpacity(0.1),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: colors.primary,
                ),
              ),
              title: Text(
                user.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
              ),
              onTap: () => _openUserDetails(user),
            ),
          );
        }

        return UserCard(
          user: user,
          onTap: () => _openUserDetails(user),
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: colors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 42,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface.withOpacity(0.65),
                height: 1.5,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================
// SKILLSWAP REPEATING DOODLE PAINTER
// =============================================

class _SkillSwapDoodlePainter extends CustomPainter {
  final Color color;

  _SkillSwapDoodlePainter(this.color);

  static const double tileSize = 190;

  Paint get _line => Paint()
    ..color = color.withOpacity(0.23)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint get _fill => Paint()
    ..color = color.withOpacity(0.035)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / tileSize).ceil() + 2;
    final rows = (size.height / tileSize).ceil() + 2;

    for (int row = -1; row < rows; row++) {
      for (int column = -1; column < columns; column++) {
        canvas.save();

        final offsetX = row.isEven ? 0.0 : tileSize / 2;

        canvas.translate(
          column * tileSize - offsetX,
          row * tileSize,
        );

        _drawTile(canvas, row, column);

        canvas.restore();
      }
    }
  }

  void _drawTile(Canvas canvas, int row, int column) {
    final variant = (row.abs() + column.abs()) % 3;

    if (variant == 0) {
      _place(canvas, 42, 42, -0.12, 0.72, _book);
      _place(canvas, 143, 40, 0.35, 0.72, _pencil);
      _place(canvas, 94, 135, -0.12, 0.72, _bulb);
      _place(canvas, 35, 151, 0.08, 0.62, _star);
    } else if (variant == 1) {
      _place(canvas, 48, 45, 0.15, 0.72, _chat);
      _place(canvas, 145, 55, -0.25, 0.70, _book);
      _place(canvas, 92, 143, 0.12, 0.70, _cap);
      _place(canvas, 160, 145, 0.0, 0.58, _star);
    } else {
      _place(canvas, 43, 50, -0.2, 0.72, _bulb);
      _place(canvas, 143, 43, 0.25, 0.70, _pencil);
      _place(canvas, 92, 140, -0.12, 0.70, _chat);
      _place(canvas, 160, 145, 0.0, 0.62, _star);
    }

    final details = Paint()
      ..color = color.withOpacity(0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
      const Offset(94, 25),
      2,
      details,
    );

    canvas.drawCircle(
      const Offset(18, 103),
      2,
      details,
    );

    canvas.drawLine(
      const Offset(145, 103),
      const Offset(151, 98),
      details,
    );

    canvas.drawLine(
      const Offset(153, 108),
      const Offset(160, 103),
      details,
    );

    canvas.drawCircle(
      const Offset(85, 180),
      1.8,
      details,
    );
  }

  void _place(
    Canvas canvas,
    double x,
    double y,
    double angle,
    double scale,
    void Function(Canvas) draw,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.scale(scale);
    draw(canvas);
    canvas.restore();
  }

  void _book(Canvas canvas) {
    final path = Path()
      ..moveTo(-25, -17)
      ..quadraticBezierTo(-12, -24, 0, -15)
      ..quadraticBezierTo(12, -24, 25, -17)
      ..lineTo(25, 18)
      ..quadraticBezierTo(12, 10, 0, 19)
      ..quadraticBezierTo(-12, 10, -25, 18)
      ..close();

    canvas.drawPath(path, _fill);
    canvas.drawPath(path, _line);

    canvas.drawLine(
      const Offset(0, -15),
      const Offset(0, 19),
      _line,
    );

    canvas.drawLine(
      const Offset(-18, -7),
      const Offset(-7, -5),
      _line,
    );

    canvas.drawLine(
      const Offset(8, -5),
      const Offset(18, -7),
      _line,
    );
  }

  void _pencil(Canvas canvas) {
    final path = Path()
      ..moveTo(-7, 20)
      ..lineTo(-10, 29)
      ..lineTo(-1, 25)
      ..lineTo(19, -13)
      ..lineTo(13, -17)
      ..close();

    canvas.drawPath(path, _fill);
    canvas.drawPath(path, _line);

    canvas.drawLine(
      const Offset(13, -17),
      const Offset(19, -13),
      _line,
    );

    canvas.drawLine(
      const Offset(-7, 20),
      const Offset(-1, 25),
      _line,
    );
  }

  void _bulb(Canvas canvas) {
    final path = Path()
      ..moveTo(0, -25)
      ..cubicTo(-24, -25, -29, 0, -13, 14)
      ..lineTo(-10, 23)
      ..lineTo(10, 23)
      ..lineTo(13, 14)
      ..cubicTo(29, 0, 24, -25, 0, -25);

    canvas.drawPath(path, _fill);
    canvas.drawPath(path, _line);

    canvas.drawLine(
      const Offset(-9, 24),
      const Offset(9, 24),
      _line,
    );

    canvas.drawLine(
      const Offset(-7, 29),
      const Offset(7, 29),
      _line,
    );

    canvas.drawLine(
      const Offset(0, -15),
      const Offset(0, 8),
      _line,
    );

    canvas.drawLine(
      const Offset(-7, -5),
      const Offset(0, 8),
      _line,
    );

    canvas.drawLine(
      const Offset(7, -5),
      const Offset(0, 8),
      _line,
    );

    canvas.drawLine(
      const Offset(-27, -22),
      const Offset(-33, -28),
      _line,
    );

    canvas.drawLine(
      const Offset(27, -22),
      const Offset(33, -28),
      _line,
    );

    canvas.drawLine(
      const Offset(0, -34),
      const Offset(0, -41),
      _line,
    );
  }

  void _chat(Canvas canvas) {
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
      ..lineTo(-18, 17)
      ..quadraticBezierTo(-25, 17, -25, 10)
      ..close();

    canvas.drawPath(path, _fill);
    canvas.drawPath(path, _line);

    for (double x = -10; x <= 10; x += 10) {
      canvas.drawCircle(
        Offset(x, -3),
        1.8,
        _line,
      );
    }
  }

  void _cap(Canvas canvas) {
    final path = Path()
      ..moveTo(-29, -5)
      ..lineTo(0, -20)
      ..lineTo(29, -5)
      ..lineTo(0, 10)
      ..close();

    canvas.drawPath(path, _fill);
    canvas.drawPath(path, _line);

    final base = Path()
      ..moveTo(-18, 3)
      ..lineTo(-18, 15)
      ..quadraticBezierTo(0, 27, 18, 15)
      ..lineTo(18, 3);

    canvas.drawPath(base, _line);

    canvas.drawLine(
      const Offset(29, -5),
      const Offset(29, 15),
      _line,
    );

    canvas.drawCircle(
      const Offset(29, 18),
      2.5,
      _line,
    );
  }

  void _star(Canvas canvas) {
    final path = Path()
      ..moveTo(0, -15)
      ..quadraticBezierTo(2, -3, 14, 0)
      ..quadraticBezierTo(2, 3, 0, 15)
      ..quadraticBezierTo(-2, 3, -14, 0)
      ..quadraticBezierTo(-2, -3, 0, -15)
      ..close();

    canvas.drawPath(path, _line);
  }

  @override
  bool shouldRepaint(
    covariant _SkillSwapDoodlePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}

// =============================================
// DISCOVER FILTER BOTTOM SHEET
// =============================================

class _DiscoverFilterSheet extends StatefulWidget {
  final String initialMethod;
  final String initialLocation;

  const _DiscoverFilterSheet({
    required this.initialMethod,
    required this.initialLocation,
  });

  @override
  State<_DiscoverFilterSheet> createState() =>
      _DiscoverFilterSheetState();
}

class _DiscoverFilterSheetState
    extends State<_DiscoverFilterSheet> {
  late String _method;
  late TextEditingController _locationController;

  @override
  void initState() {
    super.initState();

    _method = widget.initialMethod;

    _locationController = TextEditingController(
      text: widget.initialLocation,
    );
  }

  void _apply() {
    Navigator.pop(context, {
      'method': _method,
      'location': _locationController.text.trim(),
    });
  }

  void _clear() {
    Navigator.pop(context, {
      'method': 'All',
      'location': '',
    });
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Discover Filters',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Preferred Learning Method',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 9),

          DropdownButtonFormField<String>(
            value: _method,
            decoration: InputDecoration(
              filled: true,
              fillColor: colors.primary.withOpacity(0.035),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.outline.withOpacity(0.25),
                ),
              ),
              prefixIcon: const Icon(Icons.laptop_rounded),
            ),
            items: const [
              DropdownMenuItem(
                value: 'All',
                child: Text('All Methods'),
              ),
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
              if (value == null) return;
              setState(() => _method = value);
            },
          ),

          const SizedBox(height: 20),

          const Text(
            'Location',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 9),

          TextField(
            controller: _locationController,
            decoration: InputDecoration(
              hintText: 'Enter city or location',
              prefixIcon: const Icon(
                Icons.location_on_outlined,
              ),
              filled: true,
              fillColor: colors.primary.withOpacity(0.035),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.outline.withOpacity(0.25),
                ),
              ),
            ),
          ),

          const SizedBox(height: 25),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _clear,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _apply,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
