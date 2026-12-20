import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/features/technician/screens/inprogress_requests.dart';
import 'package:maintera/features/technician/screens/tasks_screen.dart';
import 'package:maintera/features/technician/screens/technician_notifications.dart';
import 'package:maintera/features/technician/widgets/technician_review_sheet.dart';
import 'package:maintera/shared/widgets/cards/metric_card.dart';
import 'package:maintera/shared/widgets/cards/recent_request_card.dart';
import 'package:maintera/shared/widgets/common/profile.dart';
import 'package:maintera/shared/widgets/navigation/mentara_bottom_nav.dart';

/// Technician home. Same look as the employee home, but the data is the
/// work to do: assigned, active and completed requests. Changing a
/// request's status also notifies the employee who opened it.
class TechnicianScreen extends StatefulWidget {
  const TechnicianScreen({super.key});

  @override
  State<TechnicianScreen> createState() => _TechnicianScreenState();
}

class _TechnicianScreenState extends State<TechnicianScreen> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _green = Color(0xFF234B3C);

  final RequestService _service = RequestServiceImpl();
  List<RequestModel> _all = [];
  bool _loading = true;
  int _navIndex = 0;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _changes;

  final Stream<int> _pendingStream = FirebaseFirestore.instance
      .collection('requests')
      .snapshots()
      .map((snap) {
        final user = AuthManager.instance.currentUser;
        final uid = user?.id;
        final email = user?.email.trim().toLowerCase() ?? '';
        return snap.docs.where((doc) {
          final data = doc.data();
          if (data['status'] != RequestStatus.assigned.name) return false;
          final byId = data['assignedTechnicianId'] == uid;
          final byEmail =
              email.isNotEmpty &&
              (data['assignedTechnicianEmail'] as String? ?? '')
                      .trim()
                      .toLowerCase() ==
                  email;
          return byId || byEmail;
        }).length;
      });

  @override
  void initState() {
    super.initState();
    _load();
    _changes = FirebaseFirestore.instance
        .collection('requests')
        .snapshots()
        .listen((_) => _load());
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _service.getAllRequests();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  List<RequestModel> get _openTasks => _all
      .where(
        (r) =>
            r.status != RequestStatus.completed &&
            r.status != RequestStatus.rejected,
      )
      .toList();

  int _count(RequestStatus s) => _all.where((r) => r.status == s).length;

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
        content: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _setStatus(RequestModel r, RequestStatus status) async {
    Navigator.of(context).pop();
    await _service.updateStatus(r.id, status);
    if (!mounted) return;
    _toast('${r.code} updated');
    _load();
  }

  Future<void> _submitReview(RequestModel r) async {
    Navigator.of(context).pop();
    final submitted = await TechnicianReviewSheet.show(context, r);
    if (!mounted) return;
    if (submitted == true) {
      _toast('${r.code} submitted for review');
      _load();
    }
  }

  void _openRequest(RequestModel r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${r.code}  ·  ${r.location}',
                style: const TextStyle(fontSize: 12.5, color: _muted),
              ),
              if ((r.description ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  r.description!,
                  style: const TextStyle(fontSize: 13, color: _ink),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'From: ${r.createdByName ?? r.createdByEmail ?? ''}',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
              if ((r.reworkReason ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Rework requested: ${r.reworkReason}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFB85C00),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_actionButtons(r).isEmpty)
                Text(
                  r.status == RequestStatus.awaitingReview
                      ? 'Submitted for manager review.'
                      : 'Status: ${r.statusLabel}',
                  style: const TextStyle(fontSize: 12.5, color: _muted),
                )
              else
                Wrap(spacing: 8, runSpacing: 8, children: _actionButtons(r)),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _actionButtons(RequestModel r) {
    if (r.status == RequestStatus.assigned) {
      return [_statusButton('Start work', r, RequestStatus.inProgress)];
    }
    if (r.status == RequestStatus.inProgress) {
      return [_statusButton('Submit review', r, RequestStatus.awaitingReview)];
    }
    return const [];
  }

  Widget _statusButton(String label, RequestModel r, RequestStatus s) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () => s == RequestStatus.awaitingReview
          ? _submitReview(r)
          : _setStatus(r, s),
      child: Text(label),
    );
  }

  void _onNavTap(int index) {
    if (index == 3) {
      profile(context);
      return;
    }
    setState(() => _navIndex = index);
    if (index == 0) _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthManager.instance.currentUser;
    final name = user?.name ?? '';
    final tasks = _openTasks;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      bottomNavigationBar: MentaraBottomNav(
        currentIndex: _navIndex,
        onTap: _onNavTap,
        requestsLabel: 'Tasks',
        badgeStream: _pendingStream,
      ),
      body: _navIndex == 1
          ? const TasksScreen()
          : _navIndex == 2
          ? const TechnicianNotificationsScreen()
          : SafeArea(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _green),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _header(name),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: MetricCard(
                                    count: _count(RequestStatus.assigned),
                                    label: 'Assigned to you',
                                    icon: Icons.schedule_rounded,
                                    iconColor: const Color(0xFFB8722E),
                                    badgeBackgroundColor: const Color(
                                      0xFFFDF3E7,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: MetricCard(
                                    count: _count(RequestStatus.inProgress),
                                    label: 'Active work',
                                    icon: Icons.handyman_outlined,
                                    iconColor: const Color.fromARGB(
                                      255,
                                      95,
                                      168,
                                      225,
                                    ),
                                    badgeBackgroundColor: const Color(
                                      0xFFEAF2F8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: MetricCard(
                                    count: _count(RequestStatus.completed),
                                    label: 'Completed',
                                    icon: Icons.check_rounded,
                                    iconColor: const Color(0xFF2E7D5B),
                                    badgeBackgroundColor: const Color(
                                      0xFFE8F5EE,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _banner(),

                            const SizedBox(height: 12),

                            const Text(
                              "Recent tasks",
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (tasks.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Center(
                                  child: Text(
                                    'No tasks right now',
                                    style: TextStyle(color: _muted),
                                  ),
                                ),
                              ),
                            ...tasks
                                .take(3)
                                .map(
                                  (r) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: RecentRequestCard(
                                      request: r,
                                      onTap: () => _openRequest(r),
                                    ),
                                  ),
                                ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
            ),
    );
  }

  Widget _header(String name) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Ready for the day,\n $name?',
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: _ink,
        ),
      ),
    );
  }

  Widget _banner() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const InprogressRequests())),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF2F5E4D),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.handyman_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your next fix starts here',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Open upcoming tasks, check its location and record your work.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFA8C5B8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFA8C5B8),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
