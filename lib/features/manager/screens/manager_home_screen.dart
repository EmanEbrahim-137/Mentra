import 'package:flutter/material.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';
import 'package:maintera/features/shared/screens/notifications_screen.dart';
import 'manager_dashboard_tab.dart';
import 'manager_equipment_tab.dart';
import 'manager_requests_tab.dart';
import 'manager_users_tab.dart';

class ManagerHomeScreen extends StatefulWidget {
  const ManagerHomeScreen({super.key});

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  int _navIndex = 0;
  bool _showAlerts = false;
  int _dashboardRefreshVersion = 0;

  RequestStatus? _requestsStatusFilter;
  String? _requestsPriorityFilter;
  int _requestsFilterVersion = 0;

  void _openRequests({RequestStatus? status, String? priority}) {
    setState(() {
      _requestsStatusFilter = status;
      _requestsPriorityFilter = priority;
      _requestsFilterVersion++;
      _navIndex = 1;
    });
  }

  void _onNavTap(int index) {
    _showAlerts = false;
    if (index == 0) {
      _dashboardRefreshVersion++;
    }
    if (index == 1) {
      _requestsStatusFilter = null;
      _requestsPriorityFilter = null;
      _requestsFilterVersion++;
    }
    setState(() => _navIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ManagerColors.background,
      body: SafeArea(
        child: _showAlerts
            ? const NotificationsScreen()
            : switch (_navIndex) {
          0 => ManagerDashboardTab(
            onOpenAlerts: () => setState(() => _showAlerts = true),
            onOpenRequests: _openRequests,
            refreshTrigger: _dashboardRefreshVersion,
          ),
          1 => ManagerRequestsTab(
            initialStatusFilter: _requestsStatusFilter,
            initialPriorityFilter: _requestsPriorityFilter,
            filterSyncVersion: _requestsFilterVersion,
          ),
          2 => const ManagerEquipmentTab(),
          _ => const ManagerUsersTab(),
        },
      ),
      bottomNavigationBar: _ManagerBottomNav(
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}

class _ManagerBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _ManagerBottomNav({required this.currentIndex, required this.onTap});

  static const _items = [
    _ManagerNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    _ManagerNavItem(
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
      label: 'Requests',
    ),
    _ManagerNavItem(
      icon: Icons.precision_manufacturing_outlined,
      activeIcon: Icons.precision_manufacturing_rounded,
      label: 'Equipment',
    ),
    _ManagerNavItem(
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
      label: 'Users',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ManagerColors.border)),
      ),
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final active = currentIndex == index;
            return Expanded(
              child: InkWell(
                onTap: () => onTap(index),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        active ? item.activeIcon : item.icon,
                        size: 22,
                        color: active
                            ? ManagerColors.green
                            : ManagerColors.softMuted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active
                              ? ManagerColors.green
                              : ManagerColors.softMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ManagerNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _ManagerNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
