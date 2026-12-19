import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import '../../../shared/services/user_management_service.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';

class ManagerUsersTab extends StatefulWidget {
  const ManagerUsersTab({super.key});

  @override
  State<ManagerUsersTab> createState() => _ManagerUsersTabState();
}

class _ManagerUsersTabState extends State<ManagerUsersTab> {
  final UserManagementService _service = UserManagementService();
  final TextEditingController _searchController = TextEditingController();

  List<ManagedUserModel> _users = [];
  bool _loading = true;
  String? _error;
  int _selectedTab = 0; // 0 = Employee, 1 = Technician
  String _searchQuery = '';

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
      final list = await _service.getManagedUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load users. $e';
        _loading = false;
      });
    }
  }

  List<ManagedUserModel> get _filtered {
    final targetRole = _selectedTab == 0 ? 'employee' : 'technician';
    final q = _searchQuery.trim().toLowerCase();
    return _users.where((u) {
      if (u.roleId != targetRole) return false;
      if (q.isNotEmpty) {
        final match =
            u.name.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q) ||
            u.department.toLowerCase().contains(q) ||
            (u.specialty ?? '').toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _toggleActive(ManagedUserModel user) async {
    final nextActive = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          nextActive ? 'Reactivate user?' : 'Deactivate user?',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ManagerColors.ink,
          ),
        ),
        content: Text(
          nextActive
              ? '${user.name} will be allowed to sign in again.'
              : '${user.name} will be blocked from signing in.',
          style: const TextStyle(fontSize: 13, color: ManagerColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: ManagerColors.muted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: nextActive
                  ? ManagerColors.green
                  : ManagerColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(nextActive ? 'Reactivate' : 'Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _service.setUserActive(user.id, nextActive);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ManagerColors.green,
          behavior: SnackBarBehavior.floating,
          content: Text(
            nextActive
                ? '${user.name} reactivated.'
                : '${user.name} deactivated.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ManagerColors.danger,
          content: Text('Could not update user: $e'),
        ),
      );
    }
  }

  Future<void> _openAddUserSheet() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddUserSheet(
        service: _service,
        initialRoleId: _selectedTab == 0 ? 'employee' : 'technician',
      ),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final employeeCount = _users.where((u) => u.roleId == 'employee').length;
    final techCount = _users.where((u) => u.roleId == 'technician').length;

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
                    const Text(
                      'Users',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: ManagerColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Manage employees, technicians, and access',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ManagerColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Employee / Technician segmented tabs
                    Container(
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEFEF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _UserTabButton(
                              title: 'Employee',
                              count: employeeCount,
                              selected: _selectedTab == 0,
                              onTap: () => setState(() => _selectedTab = 0),
                            ),
                          ),
                          Expanded(
                            child: _UserTabButton(
                              title: 'Technician',
                              count: techCount,
                              selected: _selectedTab == 1,
                              onTap: () => setState(() => _selectedTab = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ManagerSearchField(
                      controller: _searchController,
                      hintText: 'Search by name, email, or department',
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const ManagerLoadingSkeleton(itemCount: 4, itemHeight: 96)
                    : _error != null
                    ? ManagerErrorState(message: _error!, onRetry: _load)
                    : items.isEmpty
                    ? ManagerEmptyState(
                        icon: Icons.people_outline_rounded,
                        title: _selectedTab == 0
                            ? 'No employees found'
                            : 'No technicians found',
                        subtitle: _searchQuery.isNotEmpty
                            ? 'Try a different name or department.'
                            : 'Tap "Add user" to add a team member.',
                        actionLabel: 'Add user',
                        onAction: _openAddUserSheet,
                      )
                    : RefreshIndicator(
                        color: ManagerColors.green,
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => _UserCard(
                            user: items[i],
                            onToggleActive: () => _toggleActive(items[i]),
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
              heroTag: 'add_user_fab',
              backgroundColor: ManagerColors.green,
              foregroundColor: Colors.white,
              onPressed: _openAddUserSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text(
                'Add user',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTabButton extends StatelessWidget {
  final String title;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _UserTabButton({
    required this.title,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? ManagerColors.ink : ManagerColors.muted,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFE2E8E4)
                    : const Color(0xFFDCE2DE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: ManagerColors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final ManagedUserModel user;
  final VoidCallback onToggleActive;

  const _UserCard({required this.user, required this.onToggleActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ManagerColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ManagerColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: user.isActive
                ? ManagerColors.softGreen
                : const Color(0xFFF0F4F2),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: user.isActive
                    ? ManagerColors.green
                    : ManagerColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.name.isNotEmpty ? user.name : user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ManagerColors.ink,
                        ),
                      ),
                    ),
                    if (!user.isActive) ...[
                      const SizedBox(width: 6),
                      const StatusPill(
                        label: 'Deactivated',
                        backgroundColor: ManagerColors.dangerBg,
                        textColor: ManagerColors.danger,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    user.department,
                    if ((user.specialty ?? '').isNotEmpty) user.specialty!,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ManagerColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Active tasks: ${user.activeTaskCount}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: ManagerColors.accentGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: user.isActive
                  ? ManagerColors.danger
                  : ManagerColors.accentGreen,
              side: BorderSide(
                color: user.isActive
                    ? ManagerColors.danger.withValues(alpha: 0.4)
                    : ManagerColors.accentGreen.withValues(alpha: 0.4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: onToggleActive,
            child: Text(
              user.isActive ? 'Deactivate' : 'Activate',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddUserSheet extends StatefulWidget {
  final UserManagementService service;
  final String initialRoleId;

  const _AddUserSheet({required this.service, required this.initialRoleId});

  @override
  State<_AddUserSheet> createState() => _AddUserSheetState();
}

class _AddUserSheetState extends State<_AddUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  late String _roleId;
  String _specialty = RequestModel.categoryIcons.keys.first;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _roleId = widget.initialRoleId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _deptCtrl.dispose();
    _passwordCtrl.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.service.addUser(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        roleId: _roleId,
        department: _deptCtrl.text.trim(),
        specialty: _roleId == 'technician' ? _specialty : null,
        temporaryPassword: _passwordCtrl.text.trim().isEmpty
            ? null
            : _passwordCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ManagerColors.danger,
          content: Text('Could not add user: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  const Expanded(
                    child: Text(
                      'Add user',
                      style: TextStyle(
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
              _label('Full name'),
              TextFormField(
                controller: _nameCtrl,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. Sara Ahmed'),
              ),
              const SizedBox(height: 12),
              _label('Work email'),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (!v.contains('@')) return 'Enter a valid email';
                  return null;
                },
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('e.g. sara@northstar.com'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Role'),
                        DropdownButtonFormField<String>(
                          initialValue: _roleId,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: ManagerColors.ink,
                          ),
                          decoration: _dec('Role'),
                          items: const [
                            DropdownMenuItem(
                              value: 'employee',
                              child: Text(
                                'Employee',
                                style: TextStyle(color: ManagerColors.ink),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'technician',
                              child: Text(
                                'Technician',
                                style: TextStyle(color: ManagerColors.ink),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _roleId = v);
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
                        _label('Department'),
                        TextFormField(
                          controller: _deptCtrl,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: ManagerColors.ink,
                          ),
                          decoration: _dec('e.g. Facilities'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_roleId == 'technician') ...[
                const SizedBox(height: 12),
                _label('Specialty'),
                DropdownButtonFormField<String>(
                  initialValue: _specialty,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: ManagerColors.ink,
                  ),
                  decoration: _dec('Specialty'),
                  items: RequestModel.categoryIcons.keys
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            style: const TextStyle(color: ManagerColors.ink),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _specialty = v);
                  },
                ),
              ],
              const SizedBox(height: 12),
              _label('Temporary password (optional, min 6 chars)'),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                validator: (v) {
                  if (v != null && v.trim().isNotEmpty && v.trim().length < 6) {
                    return 'At least 6 characters';
                  }
                  return null;
                },
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ManagerColors.ink,
                ),
                decoration: _dec('Leave empty if user will sign up themselves'),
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
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Add user',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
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
