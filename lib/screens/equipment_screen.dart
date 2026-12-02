import 'package:flutter/material.dart';
import '../models/equipment_model.dart';
import '../services/auth_manager.dart';
import '../services/equipment_service.dart';
import '../widgets/mentara_bottom_nav.dart';
import 'my_requests_screen.dart';
import 'notifications_screen.dart';
import 'role_selection_screen.dart';

class EquipmentScreen extends StatefulWidget {
  const EquipmentScreen({super.key});

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      bottomNavigationBar: MentaraBottomNav(
        currentIndex: 2, // Equipment is active
        onTap: _onBottomNavTap,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Equipment',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: Color(0xFF1A2E26),
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Tools for employee access',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF2E7D5B),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Notification bell with dot
                ],
              ),

              const SizedBox(height: 28),

              // Menu items
              _buildMenuItem(
                icon: Icons.local_laundry_service_outlined,
                iconBg: const Color(0xFFEEF2F0),
                iconColor: const Color(0xFF4A6157),
                title: 'Facility equipment',
                subtitle: 'Browse available equipment',
                subtitleColor: const Color(0xFF2E7D5B),
                onTap: () => _openFacilityEquipment(),
              ),

              const SizedBox(height: 10),

              _buildMenuItem(
                icon: Icons.warning_amber_rounded,
                iconBg: const Color(0xFFFDF5EC),
                iconColor: const Color(0xFFB8722E),
                title: 'Rejected requests',
                subtitle: 'View reasons and next steps',
                subtitleColor: const Color(0xFFB8722E),
                onTap: () => _openRejectedRequests(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Color subtitleColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8ECE9), width: 1.0),
          ),
          child: Row(
            children: [
              // Icon box
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 14),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A2E26),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              // Chevron
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0xFFB0BDB6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFacilityEquipment() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const FacilityEquipmentScreen()));
  }

  void _openRejectedRequests() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RejectedRequestsScreen()));
  }

  void _onBottomNavTap(int index) {
    if (index == 2) return; // already here
    if (index == 0) {
      Navigator.of(context).pop();
    } else if (index == 1) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const MyRequestsScreen()));
    } else if (index == 3) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
    } else if (index == 4) {
      _showProfileSheet();
    }
  }

  void _showProfileSheet() {
    final user = AuthManager.instance.currentUser;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF2E7D5B),
                      child: Text(
                        user?.name.isNotEmpty == true
                            ? user!.name[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Employee',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A2E26),
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF7D8E87),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      await AuthManager.instance.signOut();
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const RoleSelectionScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Sign Out'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Facility Equipment Browse Screen
// ─────────────────────────────────────────────────────────────────────────────

class FacilityEquipmentScreen extends StatefulWidget {
  const FacilityEquipmentScreen({super.key});

  @override
  State<FacilityEquipmentScreen> createState() =>
      _FacilityEquipmentScreenState();
}

class _FacilityEquipmentScreenState extends State<FacilityEquipmentScreen> {
  final EquipmentService _equipmentService = EquipmentServiceImpl();
  final TextEditingController _searchController = TextEditingController();

  List<EquipmentModel> _allEquipment = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'HVAC',
    'Elevators',
    'AV Equipment',
    'Plumbing',
    'Electrical',
    'Security',
    'Office Equipment',
  ];

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEquipment() async {
    final equipment = await _equipmentService.getAllEquipment();
    if (mounted) {
      setState(() {
        _allEquipment = List.from(equipment);
        _isLoading = false;
      });
    }
  }

  List<EquipmentModel> get _filtered {
    return _allEquipment.where((e) {
      final matchCat =
          _selectedCategory == 'All' || e.category == _selectedCategory;
      if (!matchCat) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return e.name.toLowerCase().contains(q) ||
            e.location.toLowerCase().contains(q) ||
            e.assetCode.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE8ECE9)),
                      ),
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        size: 22,
                        color: Color(0xFF4A6157),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Facility equipment',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Color(0xFF1A2E26),
                          ),
                        ),
                        Text(
                          'Browse available equipment',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7D8E87),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE8ECE9)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: Color(0xFF98A7A0),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: TextStyle(color: Colors.black),
                        decoration: const InputDecoration(
                          hintText: 'Search equipment...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF98A7A0),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Category chips
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = _categories[i];
                  final selected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF1D3F33)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF1D3F33)
                              : const Color(0xFFE8ECE9),
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF4A6157),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF234B3C),
                      ),
                    )
                  : _filtered.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _buildEquipmentCard(_filtered[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 48,
            color: const Color(0xFF98A7A0).withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          const Text(
            'No equipment found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A2E26),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try a different category or search term.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF7D8E87)),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(EquipmentModel eq) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECE9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(eq.icon, size: 22, color: const Color(0xFF4A6157)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        eq.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A2E26),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: eq.statusBackgroundColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        eq.statusLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: eq.statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: Color(0xFF7D8E87),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        eq.location,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF7D8E87),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${eq.assetCode} · ${eq.category}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF99A8A1),
                  ),
                ),
                if (eq.lastServiced != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Last serviced: ${eq.lastServiced}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF99A8A1),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Rejected Requests Screen
// ─────────────────────────────────────────────────────────────────────────────

class RejectedRequestsScreen extends StatefulWidget {
  const RejectedRequestsScreen({super.key});

  @override
  State<RejectedRequestsScreen> createState() => _RejectedRequestsScreenState();
}

class _RejectedRequestsScreenState extends State<RejectedRequestsScreen> {
  final List<_RejectedRequest> _rejected = const [
    _RejectedRequest(
      code: 'MR-2412',
      title: 'Replace office chair armrests',
      reason:
          'Issue falls outside the facility maintenance scope. Please raise with HR.',
      date: '3 days ago',
      icon: Icons.chair_outlined,
    ),
    _RejectedRequest(
      code: 'MR-2398',
      title: 'Install personal whiteboard',
      reason:
          'Request does not meet threshold for facility upgrade. Contact Procurement.',
      date: '1 week ago',
      icon: Icons.dashboard_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE8ECE9)),
                      ),
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        size: 22,
                        color: Color(0xFF4A6157),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rejected requests',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Color(0xFF1A2E26),
                          ),
                        ),
                        Text(
                          'View reasons and next steps',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB8722E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _rejected.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _rejected.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _buildRejectedCard(_rejected[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 48,
            color: Color(0xFF2E7D5B),
          ),
          SizedBox(height: 12),
          Text(
            'No rejected requests',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A2E26),
            ),
          ),
          SizedBox(height: 4),
          Text(
            'All your requests have been accepted.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF7D8E87)),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedCard(_RejectedRequest req) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE8E4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFDF3F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(req.icon, size: 20, color: const Color(0xFFB8722E)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        req.title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A2E26),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDF3F2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Rejected',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB8722E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF8F5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE8E4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: Color(0xFFB8722E),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          req.reason,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF7D4A1E),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${req.code} · ${req.date}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF99A8A1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectedRequest {
  final String code;
  final String title;
  final String reason;
  final String date;
  final IconData icon;

  const _RejectedRequest({
    required this.code,
    required this.title,
    required this.reason,
    required this.date,
    required this.icon,
  });
}
