import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/features/manager/widgets/manager_widgets.dart';

class ManagerReviewScreen extends StatefulWidget {
  final String? initialRequestId;

  const ManagerReviewScreen({super.key, this.initialRequestId});

  @override
  State<ManagerReviewScreen> createState() => _ManagerReviewScreenState();
}

class _ManagerReviewScreenState extends State<ManagerReviewScreen> {
  final RequestServiceImpl _service = RequestServiceImpl();

  List<RequestModel> _queue = [];
  RequestModel? _selected;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await _service.getAllRequests();
      final pending = all
          .where((r) => r.status == RequestStatus.awaitingReview)
          .toList();
      RequestModel? target;
      if (widget.initialRequestId != null) {
        final match = pending.where((r) => r.id == widget.initialRequestId);
        if (match.isNotEmpty) target = match.first;
      }
      if (!mounted) return;
      setState(() {
        _queue = pending;
        _selected = target;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load review queue. $e';
        _loading = false;
      });
    }
  }

  void _toast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? ManagerColors.danger : ManagerColors.green,
        behavior: SnackBarBehavior.floating,
        content: Text(msg, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _approve(RequestModel req) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Approve completed work?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ManagerColors.ink,
          ),
        ),
        content: Text(
          'This will mark ${req.code.isNotEmpty ? req.code : req.title} as Completed.',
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
              backgroundColor: ManagerColors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await _service.approveReview(req);
      _hasChanges = true;
      if (!mounted) return;
      _toast('Request marked as Completed.');
      if (widget.initialRequestId != null) {
        Navigator.of(context).pop(true);
        return;
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      _toast('Could not approve work: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _returnForRework(RequestModel req) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Return for rework',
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
                'Provide the reason or instructions for rework.',
                style: TextStyle(fontSize: 12.5, color: ManagerColors.muted),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5, color: ManagerColors.ink),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? 'Rework reason is required'
                        : null,
                decoration: InputDecoration(
                  hintText: 'Describe what needs to be reworked...',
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
              backgroundColor: ManagerColors.warning,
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
            child: const Text('Return'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;

    setState(() => _busy = true);
    try {
      await _service.returnForRework(req, reason);
      _hasChanges = true;
      if (!mounted) return;
      _toast('Returned to technician for rework.');
      if (widget.initialRequestId != null) {
        Navigator.of(context).pop(true);
        return;
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      _toast('Could not return for rework: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _selected;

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
            onPressed: () {
              if (current != null && widget.initialRequestId == null) {
                setState(() => _selected = null);
              } else {
                Navigator.of(context).pop(_hasChanges);
              }
            },
          ),
          title: Text(
            current != null
                ? 'Review ${current.code.isNotEmpty ? current.code : 'Task'}'
                : 'Work Review',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ManagerColors.ink,
            ),
          ),
        ),
        bottomNavigationBar: current == null
            ? null
            : Container(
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
                            child: CircularProgressIndicator(
                              color: ManagerColors.green,
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ManagerColors.warning,
                                  side: const BorderSide(
                                    color: ManagerColors.warning,
                                  ),
                                  minimumSize: const Size(0, 48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () => _returnForRework(current),
                                child: const Text(
                                  'Return for rework',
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
                                onPressed: () => _approve(current),
                                child: const Text(
                                  'Approve',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
        body: _loading
            ? const ManagerLoadingSkeleton(itemCount: 4)
            : _error != null
            ? ManagerErrorState(message: _error!, onRetry: _load)
            : current != null
            ? _buildReviewDetail(current)
            : _queue.isEmpty
            ? const ManagerEmptyState(
                icon: Icons.fact_check_outlined,
                title: 'No tasks awaiting review',
                subtitle:
                    'Completed technician work submitted for approval will appear here.',
              )
            : RefreshIndicator(
                color: ManagerColors.green,
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: _queue.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = _queue[i];
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => setState(() => _selected = r),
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
                                  color: ManagerColors.warningBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.rate_review_outlined,
                                  color: ManagerColors.warning,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: ManagerColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${r.code.isNotEmpty ? '${r.code} · ' : ''}${r.effectiveEquipmentName}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: ManagerColors.muted,
                                      ),
                                    ),
                                    if (r.assignedTechnicianName != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Technician: ${r.assignedTechnicianName}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: ManagerColors.softMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: ManagerColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildReviewDetail(RequestModel req) {
    return SingleChildScrollView(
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
                    if (req.code.isNotEmpty)
                      Text(
                        req.code,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ManagerColors.accentGreen,
                        ),
                      ),
                    const Spacer(),
                    StatusPill(
                      label: req.statusLabel,
                      backgroundColor: req.statusBackgroundColor,
                      textColor: req.statusTextColor,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  req.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: ManagerColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${req.effectiveEquipmentName} · ${req.effectiveEquipmentLocation}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: ManagerColors.muted,
                  ),
                ),
                if (req.assignedTechnicianName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Technician: ${req.assignedTechnicianName}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ManagerColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ReviewSection(
            icon: Icons.search_rounded,
            title: 'Inspection results',
            body: (req.inspectionResults ?? '').trim().isNotEmpty
                ? req.inspectionResults!
                : 'No inspection results recorded.',
          ),
          const SizedBox(height: 12),
          _ReviewSection(
            icon: Icons.build_circle_outlined,
            title: 'Work performed',
            body: (req.workDone ?? '').trim().isNotEmpty
                ? req.workDone!
                : 'No work summary recorded.',
          ),
          const SizedBox(height: 12),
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
                const Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 17,
                      color: ManagerColors.accentGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Spare parts used',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: ManagerColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (req.spareParts.isEmpty)
                  const Text(
                    'No spare parts logged.',
                    style: TextStyle(
                      fontSize: 13,
                      color: ManagerColors.muted,
                    ),
                  )
                else
                  ...req.spareParts.map(
                    (part) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              part.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ManagerColors.ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ManagerColors.softGreen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Qty: ${part.quantity}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: ManagerColors.accentGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ReviewSection(
            icon: Icons.notes_rounded,
            title: 'Technician notes',
            body: (req.technicianNotes ?? '').trim().isNotEmpty
                ? req.technicianNotes!
                : 'No additional notes.',
          ),
        ],
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _ReviewSection({
    required this.icon,
    required this.title,
    required this.body,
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
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: ManagerColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
