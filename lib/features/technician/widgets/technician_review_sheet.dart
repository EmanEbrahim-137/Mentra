import 'package:flutter/material.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';

class TechnicianReviewSheet extends StatefulWidget {
  final RequestModel request;

  const TechnicianReviewSheet({super.key, required this.request});

  static Future<bool?> show(BuildContext context, RequestModel request) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TechnicianReviewSheet(request: request),
    );
  }

  @override
  State<TechnicianReviewSheet> createState() => _TechnicianReviewSheetState();
}

class _TechnicianReviewSheetState extends State<TechnicianReviewSheet> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _border = Color(0xFFE8ECE9);
  static const _green = Color(0xFF234B3C);

  final _formKey = GlobalKey<FormState>();
  final _inspectionController = TextEditingController();
  final _workController = TextEditingController();
  final _notesController = TextEditingController();
  final List<_SparePartFields> _parts = [];

  bool _saving = false;
  String? _partsError;

  @override
  void initState() {
    super.initState();
    _inspectionController.text = widget.request.inspectionResults ?? '';
    _workController.text = widget.request.workDone ?? '';
    _notesController.text = widget.request.technicianNotes ?? '';
    for (final part in widget.request.spareParts) {
      _parts.add(
        _SparePartFields(name: part.name, quantity: part.quantity.toString()),
      );
    }
  }

  @override
  void dispose() {
    _inspectionController.dispose();
    _workController.dispose();
    _notesController.dispose();
    for (final part in _parts) {
      part.dispose();
    }
    super.dispose();
  }

  InputDecoration _decoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF98A7A0)),
      filled: true,
      fillColor: const Color(0xFFF6F8F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;

  List<SparePartUsage>? _validatedParts() {
    final result = <SparePartUsage>[];
    for (var i = 0; i < _parts.length; i++) {
      final fields = _parts[i];
      final name = fields.nameController.text.trim();
      final qtyText = fields.quantityController.text.trim();
      final hasName = name.isNotEmpty;
      final hasQty = qtyText.isNotEmpty;

      if (hasName != hasQty) {
        setState(() {
          _partsError = 'Each spare part needs both a name and quantity.';
        });
        return null;
      }
      if (!hasName) continue;

      final qty = int.tryParse(qtyText);
      if (qty == null || qty <= 0) {
        setState(() {
          _partsError = 'Spare part quantities must be whole numbers above 0.';
        });
        return null;
      }
      result.add(SparePartUsage(name: name, quantity: qty));
    }
    setState(() => _partsError = null);
    return result;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final parts = _validatedParts();
    if (parts == null) return;

    setState(() => _saving = true);
    try {
      await RequestServiceImpl().submitReview(
        widget.request,
        inspectionResults: _inspectionController.text,
        workDone: _workController.text,
        spareParts: parts,
        technicianNotes: _notesController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF7F1D1D),
          content: Text('Could not submit review: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final request = widget.request;

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.045),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, viewInsets.bottom + 20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Submit work for review',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${request.code.isNotEmpty ? '${request.code} · ' : ''}${request.title}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: _muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if ((widget.request.reworkReason ?? '').trim().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF0D9B5)),
                    ),
                    child: Text(
                      'Rework requested: ${widget.request.reworkReason}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB85C00),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _label('Inspection results', required: true),
                TextFormField(
                  controller: _inspectionController,
                  maxLines: 3,
                  minLines: 2,
                  validator: _required,
                  style: const TextStyle(fontSize: 13.5, color: _ink),
                  decoration: _decoration(
                    'What did you inspect or find before starting?',
                  ),
                ),
                const SizedBox(height: 14),
                _label('Work performed', required: true),
                TextFormField(
                  controller: _workController,
                  maxLines: 4,
                  minLines: 3,
                  validator: _required,
                  style: const TextStyle(fontSize: 13.5, color: _ink),
                  decoration: _decoration(
                    'Describe the repair or maintenance completed.',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Spare parts used',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _parts.add(_SparePartFields());
                        _partsError = null;
                      }),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add part'),
                    ),
                  ],
                ),
                if (_parts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'No spare parts logged.',
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                  )
                else
                  ...List.generate(_parts.length, (index) {
                    final fields = _parts[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: fields.nameController,
                              style: const TextStyle(fontSize: 13, color: _ink),
                              decoration: _decoration('Part name'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 1,
                            child: TextField(
                              controller: fields.quantityController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 13, color: _ink),
                              decoration: _decoration('Qty'),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              fields.dispose();
                              _parts.removeAt(index);
                              _partsError = null;
                            }),
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                if (_partsError != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _partsError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB42318),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                _label('Technician notes'),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  minLines: 2,
                  style: const TextStyle(fontSize: 13.5, color: _ink),
                  decoration: _decoration(
                    'Add any notes for the reviewer (optional)',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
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
                            'Submit for review',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SparePartFields {
  final TextEditingController nameController;
  final TextEditingController quantityController;

  _SparePartFields({String? name, String? quantity})
    : nameController = TextEditingController(text: name ?? ''),
      quantityController = TextEditingController(text: quantity ?? '');

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}
