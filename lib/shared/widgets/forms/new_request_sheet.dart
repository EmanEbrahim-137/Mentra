import 'package:flutter/material.dart';
import 'package:maintera/core/constants/app_colors.dart';
import 'package:maintera/core/utils/validators.dart';
import 'package:maintera/data/models/equipment_model.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/shared/services/equipment_service.dart';
import 'package:maintera/features/requests/services/request_service.dart';

class NewMaintenanceRequestSheet extends StatefulWidget {
  const NewMaintenanceRequestSheet({super.key});

  static Future<RequestModel?> show(BuildContext context) {
    return showModalBottomSheet<RequestModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (context) => const NewMaintenanceRequestSheet(),
    );
  }

  @override
  State<NewMaintenanceRequestSheet> createState() =>
      _NewMaintenanceRequestSheetState();
}

class _NewMaintenanceRequestSheetState
    extends State<NewMaintenanceRequestSheet> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _border = Color(0xFFE8ECE9);
  static const _green = Color(0xFF234B3C);

  final RequestService _requestService = RequestServiceImpl();
  final EquipmentService _equipmentService = EquipmentService();
  final _formKey = GlobalKey<FormState>();

  final _locationController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<String> _buildings = ['Building A', 'Building B', 'Building C'];
  final List<String> _floors = [
    'Ground floor',
    'Floor 1',
    'Floor 2',
    'Floor 3',
    'Floor 4',
  ];
  final Map<String, IconData> _categories = RequestModel.categoryIcons;
  final List<String> _priorities = ['Low', 'Medium', 'High', 'Urgent'];

  String _building = 'Building A';
  String _floor = 'Ground floor';
  String _category = 'Air conditioning';
  String _priority = 'Medium';

  List<EquipmentModel> _equipment = [];
  bool _equipmentLoading = true;
  String? _equipmentError;
  String _selectedEquipmentId = 'none';

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    try {
      final list = await _equipmentService.getAllEquipment();
      if (!mounted) return;
      setState(() {
        _equipment = list;
        _equipmentLoading = false;
        _equipmentError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _equipmentLoading = false;
        _equipmentError = 'Could not load equipment list.';
      });
    }
  }

  EquipmentModel? get _selectedEquipment {
    if (_selectedEquipmentId == 'none') return null;
    for (final item in _equipment) {
      if (item.id == _selectedEquipmentId) return item;
    }
    return null;
  }

  @override
  void dispose() {
    _locationController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(String hint) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF98A7A0)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(_border),
      enabledBorder: border(_border),
      focusedBorder: border(_green),
      errorBorder: border(Colors.red.shade300),
      focusedErrorBorder: border(Colors.red.shade300),
    );
  }

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Color(0xFFD9534F)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(
    String number,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5EE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _muted,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
        ),
        Icon(icon, size: 20, color: _muted),
      ],
    );
  }

  Widget _dropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      style: const TextStyle(fontSize: 13.5, color: Colors.black),
      decoration: _fieldDecoration(''),
      dropdownColor: AppColors.textLink,
      items: items
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Text(e, style: const TextStyle(color: Colors.black)),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  String? _required(String? v) => Validators.required(v);

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final newCode = 'MR-${now.millisecondsSinceEpoch % 100000}';
    final user = AuthManager.instance.currentUser;
    final selectedEquipment = _selectedEquipment;

    final newRequest = RequestModel(
      id: now.millisecondsSinceEpoch.toString(),
      code: newCode,
      title: _titleController.text.trim(),
      location: '$_building · $_floor · ${_locationController.text.trim()}',
      timeAgo: 'Just now',
      createdAt: now,
      status: RequestStatus.newRequest,
      icon: _categories[_category] ?? Icons.build_outlined,
      category: _category,
      priority: _priority,
      description: _descriptionController.text.trim(),
      createdByEmail: user?.email,
      createdByName: user?.name,
      createdByDepartment: user?.department,
      equipmentId: selectedEquipment?.id,
      equipmentName: selectedEquipment?.name,
      equipmentCode: selectedEquipment?.assetCode,
      equipmentDepartment: selectedEquipment?.department,
      equipmentLocation: selectedEquipment?.location,
    );

    try {
      await _requestService.addRequest(newRequest);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not submit request: $e')));
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(newRequest);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          'Request $newCode submitted to Facility Manager!',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.06),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F5F3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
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
                        'Report an issue',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'A few details. A faster fix.',
                        style: TextStyle(fontSize: 11.5, color: _muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF0F3F1)),

          // Form
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  viewInsets.bottom + 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      '01',
                      'Where is the issue?',
                      'Help the technician find the exact location.',
                      Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Building', required: true),
                              _dropdown(
                                value: _building,
                                items: _buildings,
                                onChanged: (v) => setState(() => _building = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Floor', required: true),
                              _dropdown(
                                value: _floor,
                                items: _floors,
                                onChanged: (v) => setState(() => _floor = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _label('Hall / room / specific location', required: true),
                    TextFormField(
                      controller: _locationController,
                      style: const TextStyle(fontSize: 13.5, color: _ink),
                      validator: _required,
                      decoration: _fieldDecoration(
                        'e.g. Hall 302, next to the main stairs',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _label('Affected equipment (optional)'),
                    if (_equipmentLoading)
                      Container(
                        height: 46,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: const Text(
                          'Loading equipment...',
                          style: TextStyle(fontSize: 12.5, color: _muted),
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: _selectedEquipmentId,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        style: const TextStyle(fontSize: 13, color: _ink),
                        decoration: _fieldDecoration(''),
                        dropdownColor: Colors.white,
                        items: [
                          const DropdownMenuItem(
                            value: 'none',
                            child: Text(
                              'No specific equipment',
                              style: TextStyle(color: _ink),
                            ),
                          ),
                          ..._equipment.map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                '${item.name} · ${item.assetCode}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: _ink),
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => _selectedEquipmentId = value ?? 'none',
                        ),
                      ),
                    if (_equipmentError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _equipmentError!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFB42318),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Divider(height: 1, color: Color(0xFFF0F3F1)),
                    const SizedBox(height: 20),
                    _sectionHeader(
                      '02',
                      'What needs fixing?',
                      'Tell us what happened and how urgent it is.',
                      Icons.build_outlined,
                    ),
                    const SizedBox(height: 14),
                    _label('Issue title', required: true),
                    TextFormField(
                      controller: _titleController,
                      style: const TextStyle(fontSize: 13.5, color: _ink),
                      validator: _required,
                      decoration: _fieldDecoration(
                        'e.g. Air conditioner not cooling',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _label('Issue category'),
                    _dropdown(
                      value: _category,
                      items: _categories.keys.toList(),
                      onChanged: (v) => setState(() => _category = v),
                    ),
                    const SizedBox(height: 14),
                    _label('Priority'),
                    Row(
                      children: _priorities.map((p) {
                        final selected = _priority == p;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: InkWell(
                              onTap: () => setState(() => _priority = p),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFFF0F7F4)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? const Color(0xFF2E7D5B)
                                        : _border,
                                    width: selected ? 1.5 : 1,
                                  ),
                                ),
                                child: Text(
                                  p,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected ? _ink : _muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    _label('Description', required: true),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      minLines: 3,
                      style: const TextStyle(fontSize: 13.5, color: _ink),
                      validator: _required,
                      decoration: _fieldDecoration(
                        'Describe the problem and when you first noticed it...',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        onPressed: _submitRequest,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Submit maintenance request',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
