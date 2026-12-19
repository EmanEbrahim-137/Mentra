import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';
import 'manager_request_details_screen.dart';

class ManagerRequestsTab extends StatefulWidget {
  final RequestStatus? initialStatusFilter;
  final String? initialPriorityFilter;
  final int filterSyncVersion;

  const ManagerRequestsTab({
    super.key,
    this.initialStatusFilter,
    this.initialPriorityFilter,
    this.filterSyncVersion = 0,
  });

  @override
  State<ManagerRequestsTab> createState() => _ManagerRequestsTabState();
}

class _ManagerRequestsTabState extends State<ManagerRequestsTab> {
  final RequestServiceImpl _service = RequestServiceImpl();
  final TextEditingController _searchController = TextEditingController();

  List<RequestModel> _all = [];
  bool _loading = true;
  String? _error;

  String _searchQuery = '';
  RequestStatus? _statusFilter;
  String? _priorityFilter;

  static const List<String> _priorities = ['Urgent', 'High', 'Medium', 'Low'];

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
    _priorityFilter = widget.initialPriorityFilter;
    _load();
  }

  @override
  void didUpdateWidget(covariant ManagerRequestsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterSyncVersion != widget.filterSyncVersion) {
      setState(() {
        _statusFilter = widget.initialStatusFilter;
        _priorityFilter = widget.initialPriorityFilter;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to fetch requests. $e';
        _loading = false;
      });
    }
  }

  List<RequestModel> get _filtered {
    final q = _searchQuery.trim().toLowerCase();
    return _all.where((r) {
      if (_statusFilter != null && r.status != _statusFilter) return false;
      if (_priorityFilter != null &&
          r.priorityLabel.toLowerCase() != _priorityFilter!.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final codeMatch = r.code.toLowerCase().contains(q);
        final equipMatch =
            r.effectiveEquipmentName.toLowerCase().contains(q) ||
            r.effectiveEquipmentCode.toLowerCase().contains(q) ||
            r.location.toLowerCase().contains(q);
        final empMatch =
            r.effectiveEmployeeName.toLowerCase().contains(q) ||
            (r.createdByEmail ?? '').toLowerCase().contains(q);
        final titleMatch = r.title.toLowerCase().contains(q);
        if (!codeMatch && !equipMatch && !empMatch && !titleMatch) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _statusFilter != null ||
      _priorityFilter != null;

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _statusFilter = null;
      _priorityFilter = null;
    });
  }

  Future<void> _openDetails(RequestModel request) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ManagerRequestDetailsScreen(request: request),
      ),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Requests',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: ManagerColors.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Review, approve, and assign maintenance requests',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ManagerColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_hasActiveFilters)
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: ManagerColors.accentGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                ManagerSearchField(
                  controller: _searchController,
                  hintText: 'Search by request code, equipment, or employee',
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 12),
                // Status Filter Chips
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChipPill(
                        label: 'All statuses',
                        selected: _statusFilter == null,
                        onTap: () => setState(() => _statusFilter = null),
                      ),
                      ...RequestStatus.values.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _FilterChipPill(
                            label: RequestModel.labelForStatus(s),
                            selected: _statusFilter == s,
                            onTap: () => setState(
                              () =>
                                  _statusFilter = (_statusFilter == s) ? null : s,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Priority Filter Chips
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChipPill(
                        label: 'All priorities',
                        selected: _priorityFilter == null,
                        onTap: () => setState(() => _priorityFilter = null),
                      ),
                      ..._priorities.map(
                        (p) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _FilterChipPill(
                            label: p,
                            selected: _priorityFilter == p,
                            onTap: () => setState(
                              () => _priorityFilter =
                                  (_priorityFilter == p) ? null : p,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const ManagerLoadingSkeleton(itemCount: 5, itemHeight: 112)
                : _error != null
                ? ManagerErrorState(message: _error!, onRetry: _load)
                : items.isEmpty
                ? ManagerEmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No requests found',
                    subtitle: _hasActiveFilters
                        ? 'Try adjusting your search or status/priority filters.'
                        : 'New maintenance requests will appear here.',
                    actionLabel: _hasActiveFilters ? 'Clear filters' : null,
                    onAction: _hasActiveFilters ? _clearFilters : null,
                  )
                : RefreshIndicator(
                    color: ManagerColors.green,
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _RequestListCard(
                        request: items[i],
                        onTap: () => _openDetails(items[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ManagerColors.green : ManagerColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? ManagerColors.green : ManagerColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : ManagerColors.ink,
          ),
        ),
      ),
    );
  }
}

class _RequestListCard extends StatelessWidget {
  final RequestModel request;
  final VoidCallback onTap;

  const _RequestListCard({required this.request, required this.onTap});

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Code + Priority + Status Badges
              Row(
                children: [
                  if (request.code.isNotEmpty)
                    Text(
                      request.code,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ManagerColors.accentGreen,
                      ),
                    ),
                  const Spacer(),
                  StatusPill(
                    label: request.priorityLabel,
                    backgroundColor: request.priorityBackgroundColor,
                    textColor: request.priorityTextColor,
                  ),
                  const SizedBox(width: 6),
                  StatusPill(
                    label: request.statusLabel,
                    backgroundColor: request.statusBackgroundColor,
                    textColor: request.statusTextColor,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Title
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: ManagerColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              // Equipment + Employee + Date
              Row(
                children: [
                  const Icon(
                    Icons.precision_manufacturing_outlined,
                    size: 14,
                    color: ManagerColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      request.effectiveEquipmentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ManagerColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: ManagerColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      request.effectiveEmployeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ManagerColors.muted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 12,
                    color: ManagerColors.softMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatShortDate(request.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: ManagerColors.softMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
