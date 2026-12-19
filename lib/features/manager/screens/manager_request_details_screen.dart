import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import '../../../shared/services/user_management_service.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';
import 'manager_review_screen.dart';

class ManagerRequestDetailsScreen extends StatefulWidget {
  final RequestModel request;

  const ManagerRequestDetailsScreen({super.key, required this.request});

  @override
  State<ManagerRequestDetailsScreen> createState() =>
      _ManagerRequestDetailsScreenState();
}

class _ManagerRequestDetailsScreenState
    extends State<ManagerRequestDetailsScreen> {
  final RequestServiceImpl _requestService = RequestServiceImpl();
  final UserManagementService _userService = UserManagementService();

  late RequestModel _request;
  bool _busy = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
  }

  Future<void> _reload() async {
    final fresh = await _requestService.getRequestById(_request.id);
    if (!mounted || fresh == null) return;
    setState(() => _request = fresh);
  }

  void _toast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? ManagerColors.danger : ManagerColors.green,
        behavior: SnackBarBehavior.floating,
        content: Text(message, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _approve() async {
    setState(() => _busy = true);
    try {
      await _requestService.approveRequest(_request);
      _hasChanges = true;
      await _reload();
      if (!mounted) return;
      _toast('Request approved. You can now assign a technician.');
    } catch (e) {
      if (!mounted) return;
      _toast('Could not approve request: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Reject request',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ManagerColors.ink,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please enter the reason for rejecting this request.',
                style: TextStyle(fontSize: 12.5, color: ManagerColors.muted),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5, color: ManagerColors.ink),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Rejection reason is required'
                        : null,
                decoration: InputDecoration(
                  hintText: 'Reason for rejection...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: ManagerColors.softMuted,
                  ),
                  filled: true,
                  fillColor: ManagerColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: ManagerColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: ManagerColors.border),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: ManagerColors.muted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ManagerColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(reasonController.text.trim());
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (reason == null || reason.isEmpty) return;

    setState(() => _busy = true);
    try {
      await _requestService.rejectRequest(_request, reason);
      _hasChanges = true;
      await _reload();
      if (!mounted) return;
      _toast('Request rejected.');
    } catch (e) {
      if (!mounted) return;
      _toast('Could not reject request: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAssignTechnicianSheet() async {
    final selected = await showModalBottomSheet<ManagedUserModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _AssignTechnicianSheet(
        userService: _userService,
        request: _request,
      ),
    );

    if (selected == null) return;

    setState(() => _busy = true);
    try {
      await _requestService.assignTechnician(
        _request,
        technicianId: selected.id,
        technicianName: selected.name,
        technicianEmail: selected.email,
      );
      _hasChanges = true;
      await _reload();
      if (!mounted) return;
      _toast('Assigned to ${selected.name}.');
    } catch (e) {
      if (!mounted) return;
      _toast('Could not assign technician: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReview() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManagerReviewScreen(initialRequestId: _request.id),
      ),
    );
    if (changed == true) {
      _hasChanges = true;
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeline = _request.effectiveTimeline;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_hasChanges);
      },
      child: Scaffold(
        backgroundColor: ManagerColors.background,
        appBar: AppBar(
          backgroundColor: ManagerColors.background,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: ManagerColors.ink,
              size: 19,
            ),
            onPressed: () => Navigator.of(context).pop(_hasChanges),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  _request.code.isNotEmpty
                      ? _request.code
                      : 'Request details',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ManagerColors.ink,
                  ),
                ),
              ),
              StatusPill(
                label: _request.statusLabel,
                backgroundColor: _request.statusBackgroundColor,
                textColor: _request.statusTextColor,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildActionBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Problem Card
              _SectionCard(
                title: 'Problem & Priority',
                icon: Icons.report_problem_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _request.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: ManagerColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(
                          label: _request.priorityLabel,
                          backgroundColor: _request.priorityBackgroundColor,
                          textColor: _request.priorityTextColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      (_request.description ?? '').trim().isNotEmpty
                          ? _request.description!
                          : 'No problem description provided.',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: ManagerColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      label: 'Submitted',
                      value: formatDateTime(_request.createdAt),
                    ),
                    if (_request.assignedTechnicianName != null) ...[
                      const SizedBox(height: 6),
                      _InfoRow(
                        label: 'Technician',
                        value: _request.assignedTechnicianName!,
                      ),
                    ],
                    if ((_request.rejectionReason ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ManagerColors.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Rejection reason: ${_request.rejectionReason}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ManagerColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Equipment Info Card
              _SectionCard(
                title: 'Equipment',
                icon: Icons.precision_manufacturing_outlined,
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Name',
                      value: _request.effectiveEquipmentName,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'Code',
                      value: _request.effectiveEquipmentCode,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'Department',
                      value: _request.effectiveEquipmentDepartment,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'Location',
                      value: _request.effectiveEquipmentLocation,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Employee Info Card
              _SectionCard(
                title: 'Employee',
                icon: Icons.person_outline_rounded,
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Name',
                      value: _request.effectiveEmployeeName,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'Department',
                      value: _request.effectiveEmployeeDepartment,
                    ),
                    if ((_request.createdByEmail ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'Email',
                        value: _request.createdByEmail!,
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Status Timeline Card
              _SectionCard(
                title: 'Status Timeline',
                icon: Icons.timeline_rounded,
                child: Column(
                  children: List.generate(timeline.length, (i) {
                    final entry = timeline[i];
                    final isLast = i == timeline.length - 1;
                    return _TimelineRow(entry: entry, isLast: isLast);
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildActionBar() {
    if (_request.status != RequestStatus.newRequest &&
        _request.status != RequestStatus.approved &&
        _request.status != RequestStatus.awaitingReview) {
      return null;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ManagerColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: _busy
            ? const SizedBox(
                height: 48,
                child: Center(
                  child: CircularProgressIndicator(color: ManagerColors.green),
                ),
              )
            : _request.status == RequestStatus.newRequest
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ManagerColors.danger,
                        side: const BorderSide(color: ManagerColors.danger),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _reject,
                      child: const Text(
                        'Reject',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ManagerColors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _approve,
                      child: const Text(
                        'Approve',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              )
            : _request.status == RequestStatus.approved
            ? SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ManagerColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openAssignTechnicianSheet,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                  label: const Text(
                    'Assign technician',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              )
            : SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ManagerColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openReview,
                  icon: const Icon(Icons.fact_check_outlined, size: 19),
                  label: const Text(
                    'Open review',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ManagerColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ManagerColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: ManagerColors.accentGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: ManagerColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: ManagerColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              color: ManagerColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final RequestTimelineEntry entry;
  final bool isLast;

  const _TimelineRow({required this.entry, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: entry.status == RequestStatus.rejected
                        ? ManagerColors.danger
                        : ManagerColors.accentGreen,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: ManagerColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ManagerColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        formatDateTime(entry.timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          color: ManagerColors.softMuted,
                        ),
                      ),
                    ],
                  ),
                  if ((entry.actor ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'By ${entry.actor}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ManagerColors.muted,
                      ),
                    ),
                  ],
                  if ((entry.note ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      entry.note!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ManagerColors.ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignTechnicianSheet extends StatefulWidget {
  final UserManagementService userService;
  final RequestModel request;

  const _AssignTechnicianSheet({
    required this.userService,
    required this.request,
  });

  @override
  State<_AssignTechnicianSheet> createState() => _AssignTechnicianSheetState();
}

class _AssignTechnicianSheetState extends State<_AssignTechnicianSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<ManagedUserModel> _techs = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  bool _showAllTechs = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Map equipment category to technician specialty
  String? _getRequiredSpecialty() {
    final category = widget.request.category?.toLowerCase();
    if (category == null) return null;
    
    // Map equipment categories to technician specialties
    final specialtyMap = {
      'air conditioning': 'HVAC',
      'electrical': 'Electrical',
      'plumbing': 'Plumbing',
      'elevators & doors': 'Elevators',
      'general facility': 'General',
    };
    
    return specialtyMap[category];
  }

  bool _isSpecialtyMatch(ManagedUserModel tech) {
    if (_showAllTechs) return true;
    
    final requiredSpecialty = _getRequiredSpecialty();
    if (requiredSpecialty == null || requiredSpecialty == 'General') return true;
    
    final techSpecialty = tech.specialty?.toLowerCase();
    if (techSpecialty == null) return false;
    
    // Case-insensitive match
    return techSpecialty.contains(requiredSpecialty.toLowerCase()) ||
           requiredSpecialty.toLowerCase().contains(techSpecialty);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.userService.getTechnicians();
      if (!mounted) return;
      setState(() {
        _techs = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load technicians. $e';
        _loading = false;
      });
    }
  }

  List<ManagedUserModel> get _filtered {
    final q = _query.trim().toLowerCase();
    return _techs.where((t) {
      // First check specialty match
      if (!_isSpecialtyMatch(t)) return false;
      
      // Then apply search filter
      if (q.isEmpty) return true;
      return t.name.toLowerCase().contains(q) ||
          t.department.toLowerCase().contains(q) ||
          (t.specialty ?? '').toLowerCase().contains(q) ||
          t.email.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final requiredSpecialty = _getRequiredSpecialty();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ManagerColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Assign technician',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: ManagerColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Select an active technician based on workload and specialty',
                style: TextStyle(fontSize: 12.5, color: ManagerColors.muted),
              ),
              const SizedBox(height: 12),
              
              // Required specialty indicator
              if (requiredSpecialty != null && requiredSpecialty != 'General') ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ManagerColors.softGreen,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ManagerColors.accentGreen),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: ManagerColors.accentGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Recommended specialty: $requiredSpecialty',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ManagerColors.accentGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              
              // Toggle to show all technicians
              Row(
                children: [
                  const Text(
                    'Show matching technicians only',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: ManagerColors.muted,
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: !_showAllTechs,
                    onChanged: (value) {
                      setState(() => _showAllTechs = !value);
                    },
                    activeColor: ManagerColors.green,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              ManagerSearchField(
                controller: _searchController,
                hintText: 'Search technician by name or specialty',
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: ManagerColors.green,
                        ),
                      )
                    : _error != null
                    ? ManagerErrorState(message: _error!, onRetry: _load)
                    : items.isEmpty
                    ? const ManagerEmptyState(
                        icon: Icons.handyman_outlined,
                        title: 'No matching technicians found',
                        subtitle:
                            'Try toggling "Show all technicians" or add technicians with the required specialty.',
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final tech = items[i];
                          final isMatch = _isSpecialtyMatch(tech);
                          return ListTile(
                            onTap: () => Navigator.of(context).pop(tech),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: ManagerColors.border,
                              ),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: isMatch
                                  ? ManagerColors.softGreen
                                  : ManagerColors.background,
                              child: Text(
                                tech.name.isNotEmpty
                                    ? tech.name[0].toUpperCase()
                                    : 'T',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isMatch
                                      ? ManagerColors.green
                                      : ManagerColors.muted,
                                ),
                              ),
                            ),
                            title: Text(
                              tech.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: ManagerColors.ink,
                              ),
                            ),
                            subtitle: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    [
                                      if ((tech.specialty ?? '').isNotEmpty)
                                        tech.specialty!,
                                      tech.department,
                                    ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: ManagerColors.muted,
                                      ),
                                    ),
                                ),
                                if (!isMatch)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ManagerColors.warningBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Specialty mismatch',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: ManagerColors.warning,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F4F2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                '${tech.activeTaskCount} active',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: ManagerColors.ink,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
