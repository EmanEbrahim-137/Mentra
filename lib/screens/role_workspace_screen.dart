import 'package:flutter/material.dart';
import '../models/role_model.dart';
import '../services/auth_manager.dart';
import '../widgets/mentara_bottom_nav.dart';
import '../widgets/metric_card.dart';
import '../widgets/quick_action_card.dart';
import 'my_requests_screen.dart';
import 'notifications_screen.dart';
import 'role_selection_screen.dart';

/// Workspace dashboard displayed for non-employee roles (Technician, Supervisor, Facility Manager, Super Admin).
class RoleWorkspaceScreen extends StatefulWidget {
  final RoleModel? role;

  const RoleWorkspaceScreen({
    super.key,
    this.role,
  });

  @override
  State<RoleWorkspaceScreen> createState() => _RoleWorkspaceScreenState();
}

class _RoleWorkspaceScreenState extends State<RoleWorkspaceScreen> {
  int _navIndex = 0;

  RoleModel get _role =>
      widget.role ??
      AuthManager.instance.currentUser?.role ??
      const RoleModel(
        id: 'technician',
        title: 'Technician',
        subtitle: 'Complete maintenance tasks',
        icon: Icons.handyman,
      );

  void _showActionFeedback(String actionName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF234B3C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          actionName,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 1) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const MyRequestsScreen()));
      return;
    }
    if (index == 3) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
      return;
    }
    setState(() => _navIndex = index);
    if (index == 4) {
      _showProfileDialog();
    }
  }

  void _showProfileDialog() {
    final user = AuthManager.instance.currentUser;
    final permissions = AuthManager.instance.currentPermissions;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFFE8F5EE),
                      child: Text(
                        user != null && user.name.isNotEmpty ? user.name[0] : 'U',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D5B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'User',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A2E26),
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF7D8E87),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5EE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _role.title,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D5B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const Text(
                  'Authorized Permissions:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A2E26),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: permissions.map((p) {
                    return Chip(
                      label: Text(
                        p.name,
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF2E7D5B)),
                      ),
                      backgroundColor: const Color(0xFFE8F5EE),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      await AuthManager.instance.signOut();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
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

  @override
  Widget build(BuildContext context) {
    final user = AuthManager.instance.currentUser;
    final displayName = user?.name ?? 'User';
    final roleTitle = _role.title;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      bottomNavigationBar: MentaraBottomNav(
        currentIndex: _navIndex,
        onTap: _onBottomNavTap,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'NORTHSTAR HQ',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: Color(0xFF7D8E87),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: Color(0xFF7D8E87),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Good morning, $displayName',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Color(0xFF1A2E26),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Northstar HQ · $roleTitle',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF2E7D5B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE8ECE9),
                        width: 1.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 22,
                      color: Color(0xFF4A6157),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Role-specific Metrics
              Row(
                children: [
                  Expanded(
                    child: MetricCard(
                      count: _getMetric1Count(),
                      label: _getMetric1Label(),
                      icon: _role.icon,
                      iconColor: const Color(0xFF2E7D5B),
                      badgeBackgroundColor: const Color(0xFFE8F5EE),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricCard(
                      count: _getMetric2Count(),
                      label: _getMetric2Label(),
                      icon: Icons.pending_actions_rounded,
                      iconColor: const Color(0xFF3B739E),
                      badgeBackgroundColor: const Color(0xFFEAF2F8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricCard(
                      count: _getMetric3Count(),
                      label: _getMetric3Label(),
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: const Color(0xFFB8722E),
                      badgeBackgroundColor: const Color(0xFFFDF3E7),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Role Workspace Highlight Banner
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF1D3F33),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF285445),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _role.icon,
                        color: const Color(0xFF4EE1A0),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$roleTitle Workspace',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _role.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFA8C5B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Quick Actions
              const Text(
                'Quick actions',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A2E26),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: QuickActionCard(
                      title: _getAction1Title(),
                      icon: Icons.assignment_turned_in_outlined,
                      onTap: () => _showActionFeedback(_getAction1Title()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: QuickActionCard(
                      title: _getAction2Title(),
                      icon: Icons.inventory_2_outlined,
                      onTap: () => _showActionFeedback(_getAction2Title()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: QuickActionCard(
                      title: 'Role\nSettings',
                      icon: Icons.tune_rounded,
                      onTap: () => _showActionFeedback('Role Settings'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Assigned Tasks List
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Active $roleTitle Tasks',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A2E26),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Updated live',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF7D8E87),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _buildTaskCard(
                title: 'Scheduled maintenance check #104',
                subtitle: 'Facility Floor 2 · High priority',
                status: 'In Progress',
                statusColor: const Color(0xFF3B739E),
                statusBg: const Color(0xFFEAF2F8),
              ),
              const SizedBox(height: 10),
              _buildTaskCard(
                title: 'Review equipment diagnostic logs',
                subtitle: 'Server room HVAC · Routine',
                status: 'Pending',
                statusColor: const Color(0xFFB8722E),
                statusBg: const Color(0xFFFDF3E7),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard({
    required String title,
    required String subtitle,
    required String status,
    required Color statusColor,
    required Color statusBg,
  }) {
    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECE9), width: 1.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A2E26),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF7D8E87),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _getMetric1Count() {
    switch (_role.id) {
      case 'technician':
        return 5;
      case 'supervisor':
        return 12;
      case 'facility_manager':
        return 18;
      case 'super_admin':
        return 42;
      default:
        return 4;
    }
  }

  String _getMetric1Label() {
    switch (_role.id) {
      case 'technician':
        return 'Assigned jobs';
      case 'supervisor':
        return 'Team orders';
      case 'facility_manager':
        return 'Facility assets';
      case 'super_admin':
        return 'Platform users';
      default:
        return 'Open items';
    }
  }

  int _getMetric2Count() => 2;
  String _getMetric2Label() => 'Pending action';

  int _getMetric3Count() => 15;
  String _getMetric3Label() => 'Completed';

  String _getAction1Title() {
    switch (_role.id) {
      case 'technician':
        return 'Work\nOrders';
      case 'supervisor':
        return 'Assign\nStaff';
      case 'facility_manager':
        return 'Facility\nAudits';
      case 'super_admin':
        return 'User\nRoles';
      default:
        return 'Tasks';
    }
  }

  String _getAction2Title() {
    switch (_role.id) {
      case 'technician':
        return 'Equipment\nLogs';
      case 'supervisor':
        return 'Live\nOperations';
      case 'facility_manager':
        return 'Manage\nAssets';
      case 'super_admin':
        return 'System\nLogs';
      default:
        return 'Reports';
    }
  }
}
