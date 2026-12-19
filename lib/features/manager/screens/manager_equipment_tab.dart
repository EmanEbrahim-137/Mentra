import 'package:flutter/material.dart';
import '../../../data/models/equipment_model.dart';
import '../../../data/models/request_model.dart';
import '../../../shared/services/equipment_service.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';
import 'manager_request_details_screen.dart';

class ManagerEquipmentTab extends StatefulWidget {
  const ManagerEquipmentTab({super.key});

  @override
  State<ManagerEquipmentTab> createState() => _ManagerEquipmentTabState();
}

class _ManagerEquipmentTabState extends State<ManagerEquipmentTab> {
  final EquipmentService _service = EquipmentService();
  final TextEditingController _searchController = TextEditingController();

  List<EquipmentModel> _all = [];
  bool _loading = true;
  String? _error;

  String _searchQuery = '';
  String? _departmentFilter;
  String? _locationFilter;
  EquipmentStatus? _statusFilter;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.getAllEquipment();
      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load equipment. $e';
        _loading = false;
      });
    }
  }

  List<String> get _departments =>
      _all
          .map((e) => e.department.trim())
          .where((d) => d.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  List<String> get _locations =>
      _all
          .map((e) => e.location.trim())
          .where((l) => l.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  List<EquipmentModel> get _filtered {
    final q = _searchQuery.trim().toLowerCase();
    return _all.where((e) {
      if (_statusFilter != null && e.status != _statusFilter) return false;
      if (_departmentFilter != null && e.department != _departmentFilter) {
        return false;
      }
      if (_locationFilter != null && e.location != _locationFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final match =
            e.name.toLowerCase().contains(q) ||
            e.assetCode.toLowerCase().contains(q) ||
            e.department.toLowerCase().contains(q) ||
            e.location.toLowerCase().contains(q) ||
            e.category.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _departmentFilter != null ||
      _locationFilter != null ||
      _statusFilter != null;

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _departmentFilter = null;
      _locationFilter = null;
      _statusFilter = null;
    });
  }

  Future<void> _openForm({EquipmentModel? existing}) async {
    final saved = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _EquipmentFormSheet(service: _service, existing: existing),
    );
    if (saved != null) _load();
  }

  Future<void> _openDetails(EquipmentModel eq) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _EquipmentDetailsScreen(equipment: eq, service: _service),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _pickStringFilter({
    required String title,
    required List<String> options,
    required String? current,
    required ValueChanged<String?> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ManagerColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              title: const Text(
                'All',
                style: TextStyle(color: Colors.black, fontSize: 14),
              ),
              trailing: current == null
                  ? const Icon(Icons.check, color: ManagerColors.green)
                  : null,
              onTap: () => Navigator.of(ctx).pop('__ALL__'),
            ),
            ...options.map(
              (o) => ListTile(
                title: Text(
                  o,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                  ),
                ),
                trailing: current == o
                    ? const Icon(Icons.check, color: ManagerColors.green)
                    : null,
                onTap: () => Navigator.of(ctx).pop(o),
              ),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    onSelected(chosen == '__ALL__' ? null : chosen);
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return SafeArea(
      child: Stack(
        children: [
          Column(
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
                                'Equipment',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: ManagerColors.ink,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Manage assets, locations, and service history',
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
                      hintText: 'Search by equipment name, code, or location',
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 10),
                    // Status filter chips
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _EqFilterChip(
                            label: 'All statuses',
                            selected: _statusFilter == null,
                            onTap: () => setState(() => _statusFilter = null),
                          ),
                          ...EquipmentStatus.values.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _EqFilterChip(
                                label: EquipmentModel.labelForStatus(s),
                                selected: _statusFilter == s,
                                onTap: () => setState(
                                  () => _statusFilter = (_statusFilter == s)
                                      ? null
                                      : s,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Department & Location dropdown chips
                    Row(
                      children: [
                        Expanded(
                          child: _DropdownPill(
                            icon: Icons.apartment_rounded,
                            label: _departmentFilter ?? 'All departments',
                            active: _departmentFilter != null,
                            onTap: () => _pickStringFilter(
                              title: 'Filter by department',
                              options: _departments,
                              current: _departmentFilter,
                              onSelected: (v) =>
                                  setState(() => _departmentFilter = v),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DropdownPill(
                            icon: Icons.location_on_outlined,
                            label: _locationFilter ?? 'All locations',
                            active: _locationFilter != null,
                            onTap: () => _pickStringFilter(
                              title: 'Filter by location',
                              options: _locations,
                              current: _locationFilter,
                              onSelected: (v) =>
                                  setState(() => _locationFilter = v),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const ManagerLoadingSkeleton(
                        itemCount: 4,
                        itemHeight: 112,
                      )
                    : _error != null
                    ? ManagerErrorState(message: _error!, onRetry: _load)
                    : items.isEmpty
                    ? ManagerEmptyState(
                        icon: Icons.precision_manufacturing_outlined,
                        title: 'No equipment found',
                        subtitle: _hasActiveFilters
                            ? 'No assets match your current filters.'
                            : 'Tap "Add equipment" to register your first asset.',
                        actionLabel: _hasActiveFilters
                            ? 'Clear filters'
                            : 'Add equipment',
                        onAction: _hasActiveFilters
                            ? _clearFilters
                            : () => _openForm(),
                      )
                    : RefreshIndicator(
                        color: ManagerColors.green,
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => _EquipmentCard(
                            equipment: items[i],
                            onTap: () => _openDetails(items[i]),
                            onEdit: () => _openForm(existing: items[i]),
                          ),
                        ),
                      ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'add_equipment_fab',
              backgroundColor: ManagerColors.green,
              foregroundColor: Colors.white,
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add equipment',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EqFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _EqFilterChip({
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

class _DropdownPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _DropdownPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? ManagerColors.softGreen : ManagerColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? ManagerColors.accentGreen : ManagerColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? ManagerColors.accentGreen : ManagerColors.muted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? ManagerColors.ink : ManagerColors.muted,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: ManagerColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  final EquipmentModel equipment;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _EquipmentCard({
    required this.equipment,
    required this.onTap,
    required this.onEdit,
  });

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
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      equipment.icon,
                      size: 20,
                      color: ManagerColors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          equipment.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: ManagerColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          equipment.assetCode,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: ManagerColors.accentGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(
                    label: equipment.statusLabel,
                    backgroundColor: equipment.statusBackgroundColor,
                    textColor: equipment.statusColor,
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: ManagerColors.muted,
                    ),
                    onPressed: onEdit,
                    tooltip: 'Edit equipment',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.apartment_rounded,
                    size: 13,
                    color: ManagerColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${equipment.department} · ${equipment.location}',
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
                    Icons.build_circle_outlined,
                    size: 13,
                    color: ManagerColors.softMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Last maintenance: ${formatShortDate(equipment.lastServiced)}',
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

class _EquipmentDetailsScreen extends StatefulWidget {
  final EquipmentModel equipment;
  final EquipmentService service;

  const _EquipmentDetailsScreen({
    required this.equipment,
    required this.service,
  });

  @override
  State<_EquipmentDetailsScreen> createState() =>
      _EquipmentDetailsScreenState();
}

class _EquipmentDetailsScreenState extends State<_EquipmentDetailsScreen> {
  late EquipmentModel _equipment;
  List<RequestModel> _history = [];
  bool _loadingHistory = true;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _equipment = widget.equipment;
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final list = await widget.service.getMaintenanceHistory(_equipment);
      if (!mounted) return;
      setState(() {
        _history = list;
        _loadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHistory = false);
    }
  }

  Future<void> _editEquipment() async {
    final updated = await showModalBottomSheet<EquipmentModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _EquipmentFormSheet(service: widget.service, existing: _equipment),
    );
    if (updated != null && mounted) {
      setState(() {
        _equipment = updated;
        _hasChanges = true;
      });
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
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
          title: Text(
            _equipment.assetCode,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ManagerColors.ink,
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: _editEquipment,
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
                color: ManagerColors.green,
              ),
              label: const Text(
                'Edit',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ManagerColors.green,
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                        Expanded(
                          child: Text(
                            _equipment.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: ManagerColors.ink,
                            ),
                          ),
                        ),
                        StatusPill(
                          label: _equipment.statusLabel,
                          backgroundColor: _equipment.statusBackgroundColor,
                          textColor: _equipment.statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _detailRow('Asset code', _equipment.assetCode),
                    const SizedBox(height: 8),
                    _detailRow('Category', _equipment.category),
                    const SizedBox(height: 8),
                    _detailRow('Department', _equipment.department),
                    const SizedBox(height: 8),
                    _detailRow('Location', _equipment.location),
                    const SizedBox(height: 8),
                    _detailRow(
                      'Install date',
                      formatShortDate(_equipment.installDate),
                    ),
                    const SizedBox(height: 8),
                    _detailRow(
                      'Last maintenance',
                      formatShortDate(_equipment.lastServiced),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Maintenance History',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ManagerColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (_loadingHistory)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: ManagerColors.green,
                    ),
                  ),
                )
              else if (_history.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ManagerColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ManagerColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'No past maintenance requests linked to this equipment.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ManagerColors.muted,
                      ),
                    ),
                  ),
                )
              else
                ..._history.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ManagerRequestDetailsScreen(request: r),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ManagerColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: ManagerColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: ManagerColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${r.code} · ${formatShortDate(r.createdAt)}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: ManagerColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(
                                label: r.statusLabel,
                                backgroundColor: r.statusBackgroundColor,
                                textColor: r.statusTextColor,
                              ),
                            ],
                          ),
                        ),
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

  Widget _detailRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: ManagerColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ManagerColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _EquipmentFormSheet extends StatefulWidget {
  final EquipmentService service;
  final EquipmentModel? existing;

  const _EquipmentFormSheet({required this.service, this.existing});

  @override
  State<_EquipmentFormSheet> createState() => _EquipmentFormSheetState();
}

class _EquipmentFormSheetState extends State<_EquipmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _specificLocCtrl;

  late String _category;
  late EquipmentStatus _status;
  DateTime? _installDate;
  bool _saving = false;

  final List<String> _buildings = ['Building A', 'Building B', 'Building C'];
  final List<String> _floors = [
    'Ground floor',
    'Floor 1',
    'Floor 2',
    'Floor 3',
    'Floor 4',
  ];

  late String _building;
  late String _floor;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _codeCtrl = TextEditingController(text: e?.assetCode ?? '');
    _deptCtrl = TextEditingController(text: e?.department ?? '');

    // Parse existing location if editing
    String specificLocation = '';
    if (e?.location != null && e!.location.isNotEmpty) {
      final parts = e.location.split(' · ');
      if (parts.length >= 3) {
        _building = parts[0];
        _floor = parts[1];
        specificLocation = parts.sublist(2).join(' · ');
      } else if (parts.length == 2) {
        _building = parts[0];
        _floor = parts[1];
      } else {
        _building = _buildings.first;
        _floor = _floors.first;
        specificLocation = e.location;
      }
    } else {
      _building = _buildings.first;
      _floor = _floors.first;
    }
    _specificLocCtrl = TextEditingController(text: specificLocation);

    _category =
        e != null && EquipmentModel.categoryIcons.containsKey(e.category)
        ? e.category
        : EquipmentModel.categoryIcons.keys.first;
    _status = e?.status ?? EquipmentStatus.operational;
    _installDate = e?.installDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _deptCtrl.dispose();
    _specificLocCtrl.dispose();
    super.dispose();
  }

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13, color: ManagerColors.softMuted),
    filled: true,
    fillColor: ManagerColors.background,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: ManagerColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: ManagerColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: ManagerColors.green),
    ),
  );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _installDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _installDate = picked);
  }

  Future<void> _pickCategory() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text(
                    'Select category',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView(
                shrinkWrap: true,
                children: EquipmentModel.categoryIcons.keys
                    .map(
                      (c) => ListTile(
                        leading: Icon(
                          EquipmentModel.categoryIcons[c],
                          color: ManagerColors.green,
                          size: 20,
                        ),
                        title: Text(
                          c,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 14,
                          ),
                        ),
                        trailing: _category == c
                            ? const Icon(
                                Icons.check,
                                color: ManagerColors.green,
                              )
                            : null,
                        onTap: () => Navigator.of(ctx).pop(c),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) setState(() => _category = chosen);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final isEdit = widget.existing != null;
      // Combine building, floor, and specific location like employee request
      final location = '$_building · $_floor · ${_specificLocCtrl.text.trim()}';
      final model = EquipmentModel(
        id: widget.existing?.id ?? '',
        name: _nameCtrl.text.trim(),
        assetCode: _codeCtrl.text.trim(),
        category: _category,
        department: _deptCtrl.text.trim(),
        location: location,
        installDate: _installDate,
        status: _status,
        lastServiced: widget.existing?.lastServiced,
        icon: EquipmentModel.categoryIcons[_category],
      );
      if (isEdit) {
        await widget.service.updateEquipment(model);
        if (!mounted) return;
        Navigator.of(context).pop(model);
      } else {
        await widget.service.addEquipment(model);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ManagerColors.danger,
          content: Text('Could not save equipment: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit equipment' : 'Add equipment',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: ManagerColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _fieldLabel('Equipment name'),
              TextFormField(
                controller: _nameCtrl,
                validator: _req,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. HVAC Chiller Unit #2'),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Asset code'),
              TextFormField(
                controller: _codeCtrl,
                validator: _req,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. EQ-HVAC-102'),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Category'),
              InkWell(
                onTap: _pickCategory,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: ManagerColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ManagerColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        EquipmentModel.categoryIcons[_category],
                        size: 18,
                        color: ManagerColors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _category,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: ManagerColors.ink,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: ManagerColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Department'),
              TextFormField(
                controller: _deptCtrl,
                validator: _req,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. Operations'),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Location'),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Building'),
                        DropdownButtonFormField<String>(
                          value: _building,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                          decoration: _dec(''),
                          dropdownColor: Colors.white,
                          items: _buildings
                              .map(
                                (b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(
                                    b,
                                    style: const TextStyle(
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _building = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Floor'),
                        DropdownButtonFormField<String>(
                          value: _floor,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                          decoration: _dec(''),
                          dropdownColor: Colors.white,
                          items: _floors
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(
                                    f,
                                    style: const TextStyle(
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _floor = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _fieldLabel('Hall / room / specific location'),
              TextFormField(
                controller: _specificLocCtrl,
                validator: _req,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. Hall 302, next to the main stairs'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Install date'),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: ManagerColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ManagerColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 15,
                                  color: ManagerColors.muted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatShortDate(_installDate),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: ManagerColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Status'),
                        DropdownButtonFormField<EquipmentStatus>(
                          initialValue: _status,
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black,
                          ),
                          decoration: _dec('Status'),
                          dropdownColor: Colors.white,
                          items: EquipmentStatus.values
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    EquipmentModel.labelForStatus(s),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _status = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ManagerColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEdit ? 'Save changes' : 'Add equipment',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: ManagerColors.ink,
      ),
    ),
  );
}
