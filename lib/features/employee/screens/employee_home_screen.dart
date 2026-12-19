import 'package:flutter/material.dart';
import 'package:maintera/shared/services/notification_service.dart';
import 'package:maintera/shared/widgets/common/profile.dart';
import 'package:maintera/shared/widgets/forms/new_request_sheet.dart';
import '../../../data/models/permission.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/shared/widgets/feedback/cta_banner.dart';
import 'package:maintera/shared/widgets/navigation/mentara_bottom_nav.dart';
import 'package:maintera/shared/widgets/cards/metric_card.dart';
import 'package:maintera/shared/widgets/cards/recent_request_card.dart';
import 'package:maintera/shared/widgets/cards/weekly_summary_card.dart';
import 'package:maintera/features/shared/screens/chatbot_screen.dart';
import 'package:maintera/features/shared/screens/my_requests_screen.dart';
import 'package:maintera/features/shared/screens/notifications_screen.dart';
import 'package:maintera/features/shared/screens/workspace_router.dart';

class EmployeeScreenHome extends StatefulWidget {
  final String userName;
  final String department;
  final RequestService requestService;

  const EmployeeScreenHome({
    super.key,
    this.userName = '',
    this.department = '',
    RequestService? requestService,
  }) : requestService = requestService ?? const _DefaultRequestServiceFactory();

  @override
  State<EmployeeScreenHome> createState() => _EmployeeScreenHomeState();
}

class _DefaultRequestServiceFactory implements RequestService {
  const _DefaultRequestServiceFactory();

  @override
  Future<List<RequestModel>> getRecentRequests() =>
      RequestServiceImpl().getRecentRequests();

  @override
  Future<List<RequestModel>> getAllRequests() =>
      RequestServiceImpl().getAllRequests();

  @override
  Future<Map<String, int>> getRequestMetrics() =>
      RequestServiceImpl().getRequestMetrics();

  @override
  Future<void> addRequest(RequestModel request) =>
      RequestServiceImpl().addRequest(request);

  @override
  Future<void> updateStatus(String requestId, RequestStatus status) =>
      RequestServiceImpl().updateStatus(requestId, status);
}

class _EmployeeScreenHomeState extends State<EmployeeScreenHome> {
  int _navIndex = 0;
  List<RequestModel> _recentRequests = [];
  Map<String, int> _metrics = {'open': 3, 'inProgress': 1, 'resolved': 8};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final requests = await widget.requestService.getRecentRequests();
    final metrics = await widget.requestService.getRequestMetrics();

    if (mounted) {
      setState(() {
        _recentRequests = requests;
        _metrics = metrics;
        _isLoading = false;
      });
    }
  }

  void _showActionFeedback(String actionName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF234B3C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          actionName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 3) {
      profile(context);
      return;
    }
    if (_navIndex == 2 && index != 2) {
      NotificationService.instance.markAllRead();
    }
    setState(() => _navIndex = index);
    if (index == 0) _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthManager.instance.currentUser;
    final isEmployee =
        currentUser == null || AuthManager.instance.isRole('employee');

    // Access control: Restrict this screen exclusively to Employee role
    if (!isEmployee) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F8F7),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_person_outlined,
                    size: 60,
                    color: Color(0xFF234B3C),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Employee Dashboard Only',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A2E26),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You are signed in as ${currentUser.role.title}. This dashboard is reserved exclusively for employees.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF7D8E87),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF234B3C),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => WorkspaceRouter.getWorkspaceForUser(
                            currentUser.role,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text('Open ${currentUser.role.title} Workspace'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final displayName = currentUser?.name ?? widget.userName;
    final canCreate = AuthManager.instance.hasPermission(
      AppPermission.createMaintenanceRequest,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      bottomNavigationBar: MentaraBottomNav(
        currentIndex: _navIndex,
        onTap: _onBottomNavTap,
      ),
      floatingActionButton: _navIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ChatbotScreen()),
                );
              },
              backgroundColor: const Color(0xFF234B3C),
              icon: const Icon(Icons.smart_toy_rounded, color: Colors.white),
              label: const Text(
                'AI Assistant',
                style: TextStyle(color: Colors.white),
              ),
            )
          : null,
      body: _navIndex == 1
          ? const MyRequestsScreen()
          : _navIndex == 2
          ? const NotificationsScreen()
          : SafeArea(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF234B3C),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 14.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top App Bar / Location + Notification Bell
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Location Selector
                              const SizedBox(height: 6),

                              // Greeting (Dynamic via AuthManager)
                              Text(
                                'Good morning, \n$displayName',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: Color(0xFF1A2E26),
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                          ),
                          const SizedBox(width: 12),

                          const SizedBox(height: 20),

                          // Metrics Row (Open, In progress, Resolved)
                          Row(
                            children: [
                              Expanded(
                                child: MetricCard(
                                  count: _metrics['open'] ?? 3,
                                  label: 'Open requests',
                                  icon: Icons.assignment_outlined,
                                  iconColor: const Color(0xFF2E7D5B),
                                  badgeBackgroundColor: const Color(0xFFE8F5EE),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: MetricCard(
                                  count: _metrics['inProgress'] ?? 1,
                                  label: 'In progress',
                                  icon: Icons.handyman_outlined,
                                  iconColor: const Color(0xFF3B739E),
                                  badgeBackgroundColor: const Color(0xFFEAF2F8),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: MetricCard(
                                  count: _metrics['resolved'] ?? 8,
                                  label: 'Resolved',
                                  icon: Icons.check_rounded,
                                  iconColor: const Color(0xFFB8722E),
                                  badgeBackgroundColor: const Color(0xFFFDF3E7),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // CTA Banner ("Something not working?")
                          CtaBanner(
                            onTap: () {
                              if (canCreate) {
                                NewMaintenanceRequestSheet.show(context).then((
                                  newReq,
                                ) {
                                  if (newReq != null) _loadDashboardData();
                                });
                              } else {
                                _showActionFeedback(
                                  'You do not have permission to create requests.',
                                );
                              }
                            },
                          ),

                          const SizedBox(height: 24),

                          // Recent Requests Header
                          Text(
                            'Your recent requests',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A2E26),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Recent Requests List
                          ..._recentRequests.map(
                            (request) => Padding(
                              padding: const EdgeInsets.only(bottom: 10.0),
                              child: RecentRequestCard(
                                request: request,
                                onTap: () => _showActionFeedback(
                                  'Viewing ${request.code}',
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Weekly Summary Card
                          WeeklySummaryCard(
                            resolvedCount: _metrics['resolved'] ?? 0,
                          ),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
            ),
    );
  }
}
