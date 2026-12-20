import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/shared/services/notification_service.dart';
import 'package:maintera/shared/services/technician_performance_service.dart';
import 'package:maintera/shared/widgets/cards/metric_card.dart';
import 'package:maintera/shared/widgets/common/profile.dart';
import 'manager_request_details_screen.dart';
import 'manager_review_screen.dart';

class ManagerDashboardTab extends StatefulWidget {
  final void Function({RequestStatus? status, String? priority}) onOpenRequests;
  final int refreshTrigger;
  final VoidCallback? onOpenAlerts;

  const ManagerDashboardTab({
    super.key,
    required this.onOpenRequests,
    this.refreshTrigger = 0, 
    this.onOpenAlerts,
  });

  @override
  State<ManagerDashboardTab> createState() => _ManagerDashboardTabState();
}

class _ManagerDashboardTabState extends State<ManagerDashboardTab> {
  final RequestServiceImpl _service = RequestServiceImpl();

  List<RequestModel> _requests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ManagerDashboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.getAllRequests();
      if (!mounted) return;
      setState(() {
        _requests = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load dashboard metrics. $e';
        _loading = false;
      });
    }
  }

  int _countStatus(RequestStatus status) =>
      _requests.where((r) => r.status == status).length;

  int _countPriority(String priority) => _requests
      .where(
        (r) =>
            r.status != RequestStatus.completed &&
            r.status != RequestStatus.rejected &&
            r.priorityLabel.toLowerCase() == priority.toLowerCase(),
      )
      .length;

  Future<void> _openDetails(RequestModel request) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManagerRequestDetailsScreen(request: request),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _openReviewQueue() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ManagerReviewScreen()),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthManager.instance.currentUser;
    final displayName = (user?.name.trim().isNotEmpty == true)
        ? user!.name
        : 'Manager';

    if (_loading) {
      return const SafeArea(child: ManagerLoadingSkeleton(itemCount: 5));
    }

    if (_error != null) {
      return SafeArea(
        child: ManagerErrorState(message: _error!, onRetry: _load),
      );
    }

    final newCount = _countStatus(RequestStatus.newRequest);
    final assignedCount = _countStatus(RequestStatus.assigned);
    final inProgressCount = _countStatus(RequestStatus.inProgress);
    final awaitingReviewCount = _countStatus(RequestStatus.awaitingReview);
    final urgentCount = _countPriority('Urgent');
    final highCount = _countPriority('High');
    final recentFive = _requests.take(5).toList();

    return SafeArea(
      child: RefreshIndicator(
        color: ManagerColors.green,
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ManagerColors.softGreen,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'FACILITY MANAGER',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: ManagerColors.accentGreen,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome back,\n$displayName',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.15,
                            color: ManagerColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: NotificationService.instance.unreadCount,
                    builder: (context, count, _) {
                      return IconButton(
                        icon: Badge(
                          isLabelVisible: count > 0,
                          label: Text(
                            count.toString(),
                          ),
                          child: Icon(Icons.notifications_outlined, size: 20),
                        ),
                        onPressed: () {
                          NotificationService.instance.markAllRead();
                          widget.onOpenAlerts?.call();

                        },
                        color: ManagerColors.ink,
                      );
                    } ),
                  SizedBox(width: 4),
                  InkWell(
                    onTap: () => profile(context),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: ManagerColors.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: ManagerColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        displayName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: ManagerColors.green,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 4 Status Count Cards (New, Assigned, In progress, Awaiting review)
              Row(
                children: [
                  Expanded(
                    child: _TappableMetricCard(
                      count: newCount,
                      label: 'New',
                      icon: Icons.fiber_new_rounded,
                      iconColor: const Color(0xFF2B6CB0),
                      badgeBackgroundColor: const Color(0xFFEAF2F8),
                      onTap: () => widget.onOpenRequests(
                        status: RequestStatus.newRequest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TappableMetricCard(
                      count: assignedCount,
                      label: 'Assigned',
                      icon: Icons.assignment_ind_outlined,
                      iconColor: const Color(0xFF6B54A6),
                      badgeBackgroundColor: const Color(0xFFF2EFFB),
                      onTap: () =>
                          widget.onOpenRequests(status: RequestStatus.assigned),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _TappableMetricCard(
                      count: inProgressCount,
                      label: 'In progress',
                      icon: Icons.handyman_outlined,
                      iconColor: const Color(0xFFB85C00),
                      badgeBackgroundColor: const Color(0xFFFFF3E0),
                      onTap: () => widget.onOpenRequests(
                        status: RequestStatus.inProgress,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TappableMetricCard(
                      count: awaitingReviewCount,
                      label: 'Awaiting review',
                      icon: Icons.rate_review_outlined,
                      iconColor: const Color(0xFFB8722E),
                      badgeBackgroundColor: const Color(0xFFFDF3E7),
                      onTap: () => widget.onOpenRequests(
                        status: RequestStatus.awaitingReview,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Priority Summary Row (Urgent & High)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: ManagerColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ManagerColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.priority_high_rounded,
                      size: 18,
                      color: ManagerColors.ink,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Active Priorities',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ManagerColors.ink,
                      ),
                    ),
                    const Spacer(),
                    _PriorityChipButton(
                      label: 'Urgent',
                      count: urgentCount,
                      bgColor: const Color(0xFFFDE8E4),
                      fgColor: const Color(0xFFB42318),
                      onTap: () => widget.onOpenRequests(priority: 'Urgent'),
                    ),
                    const SizedBox(width: 8),
                    _PriorityChipButton(
                      label: 'High',
                      count: highCount,
                      bgColor: const Color(0xFFFFF3E0),
                      fgColor: const Color(0xFFB85C00),
                      onTap: () => widget.onOpenRequests(priority: 'High'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Review Queue Banner
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openReviewQueue,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: ManagerColors.green,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F5E4D),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.fact_check_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Work Review Queue',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                awaitingReviewCount == 0
                                    ? 'No completed work waiting for approval'
                                    : '$awaitingReviewCount ${awaitingReviewCount == 1 ? 'task' : 'tasks'} awaiting your approval',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFFA8C5B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFFA8C5B8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // Technician Performance Section
              _TechnicianPerformanceSection(requests: _requests),

              const SizedBox(height: 22),

              // Last 5 requests header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Latest 5 requests',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: ManagerColors.ink,
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onOpenRequests(),
                    child: const Text(
                      'See all',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ManagerColors.accentGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              if (recentFive.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No maintenance requests yet.',
                      style: TextStyle(color: ManagerColors.muted),
                    ),
                  ),
                )
              else
                ...recentFive.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DashboardRequestTile(
                      request: r,
                      onTap: () => _openDetails(r),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TappableMetricCard extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color badgeBackgroundColor;
  final VoidCallback onTap;

  const _TappableMetricCard({
    required this.count,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.badgeBackgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: MetricCard(
          count: count,
          label: label,
          icon: icon,
          iconColor: iconColor,
          badgeBackgroundColor: badgeBackgroundColor,
        ),
      ),
    );
  }
}

class _PriorityChipButton extends StatelessWidget {
  final String label;
  final int count;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _PriorityChipButton({
    required this.label,
    required this.count,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$label: $count',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: fgColor,
          ),
        ),
      ),
    );
  }
}

class _DashboardRequestTile extends StatelessWidget {
  final RequestModel request;
  final VoidCallback onTap;

  const _DashboardRequestTile({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ManagerColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ManagerColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  request.icon,
                  size: 20,
                  color: const Color(0xFF4A6157),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: ManagerColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${request.code.isNotEmpty ? '${request.code} · ' : ''}${request.effectiveEquipmentName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ManagerColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.effectiveEmployeeName} · ${request.timeAgoText}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: ManagerColors.softMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: request.statusLabel,
                backgroundColor: request.statusBackgroundColor,
                textColor: request.statusTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TechnicianPerformanceSection extends StatelessWidget {
  final List<RequestModel> requests;

  const _TechnicianPerformanceSection({required this.requests});

  @override
  Widget build(BuildContext context) {
    final performances = TechnicianPerformanceService.calculatePerformance(
      requests,
    );

    if (performances.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Technician Performance',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: ManagerColors.ink,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ManagerColors.softGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${performances.length} Technicians',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ManagerColors.accentGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...performances
            .take(3)
            .map(
              (perf) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TechnicianPerformanceCard(performance: perf),
              ),
            ),
      ],
    );
  }
}

class _TechnicianPerformanceCard extends StatelessWidget {
  final TechnicianPerformance performance;

  const _TechnicianPerformanceCard({required this.performance});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ManagerColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ManagerColors.border),
      ),
      child: Column(
        children: [
          // Technician name and efficiency
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ManagerColors.softGreen,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    performance.technicianName.isNotEmpty
                        ? performance.technicianName[0].toUpperCase()
                        : 'T',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ManagerColors.accentGreen,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      performance.technicianName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ManagerColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${performance.totalAssigned} assigned · ${performance.completed} completed',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ManagerColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getEfficiencyColor(
                    performance.efficiency,
                  ).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${performance.efficiency.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _getEfficiencyColor(performance.efficiency),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Metrics row
          Row(
            children: [
              Expanded(
                child: _PerformanceMetric(
                  label: 'Response Rate',
                  value: '${performance.responseRate.toStringAsFixed(0)}%',
                  icon: Icons.speed_rounded,
                  color: const Color(0xFF3B739E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PerformanceMetric(
                  label: 'Avg Response',
                  value: _formatResponseTime(
                    performance.averageResponseTimeHours,
                  ),
                  icon: Icons.access_time_rounded,
                  color: const Color(0xFFB85C00),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getEfficiencyColor(double efficiency) {
    if (efficiency >= 80) return const Color(0xFF2E7D5B);
    if (efficiency >= 60) return const Color(0xFFB85C00);
    return const Color(0xFFB42318);
  }

  String _formatResponseTime(double hours) {
    if (hours < 1) {
      final minutes = (hours * 60).round();
      return '${minutes}m';
    } else if (hours < 24) {
      return '${hours.round()}h';
    } else {
      final days = (hours / 24).round();
      return '${days}d';
    }
  }
}

class _PerformanceMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _PerformanceMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: ManagerColors.muted,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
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
