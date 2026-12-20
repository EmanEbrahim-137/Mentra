import 'package:flutter/material.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/features/technician/widgets/technician_review_sheet.dart';

/// "My tasks" page for the technician: search box, three tabs
/// (Active, All, Completed) and a card for every request.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _green = Color(0xFF234B3C);
  static const _bg = Color(0xFFF3F5F1);

  final RequestService _service = RequestServiceImpl();
  final TextEditingController _search = TextEditingController();
  List<RequestModel> _all = [];
  bool _loading = true;
  int _tab = 0; // 0 Active, 1 All, 2 Completed
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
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

  bool _isDone(RequestModel r) =>
      r.status == RequestStatus.completed || r.status == RequestStatus.rejected;

  List<RequestModel> get _shown {
    Iterable<RequestModel> list = _all;
    if (_tab == 0) list = list.where((r) => !_isDone(r));
    if (_tab == 2) list = list.where(_isDone);
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
        (r) =>
            r.title.toLowerCase().contains(q) ||
            r.location.toLowerCase().contains(q) ||
            r.code.toLowerCase().contains(q),
      );
    }
    return list.toList();
  }

  Future<void> _setStatus(RequestModel r, RequestStatus status) async {
    Navigator.of(context).pop();
    await _service.updateStatus(r.id, status);
    if (!mounted) return;
    _load();
  }

  Future<void> _submitReview(RequestModel r) async {
    Navigator.of(context).pop();
    final submitted = await TechnicianReviewSheet.show(context, r);
    if (!mounted) return;
    if (submitted == true) _load();
  }

  void _openRequest(RequestModel r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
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
      ),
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

  @override
  Widget build(BuildContext context) {
    final items = _shown;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'tasks',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(top: 2, left: 28),
                child: Text(
                  'Review and update maintenance work',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE1E6E2)),
                ),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(fontSize: 13, color: _ink),
                  decoration: const InputDecoration(
                    hintText: 'Search issue, location or request ID',
                    hintStyle: TextStyle(fontSize: 13, color: _muted),
                    prefixIcon: Icon(Icons.search, color: _muted, size: 20),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _tabs(),
              const SizedBox(height: 14),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                    ? const Center(
                        child: Text(
                          'No tasks here',
                          style: TextStyle(color: _muted),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _taskCard(items[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    const names = ['Active', 'All', 'Completed'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6EBE7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(3, (i) {
          final on = _tab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: on ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Text(
                  names[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: on ? _ink : _muted,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _taskCard(RequestModel r) {
    return GestureDetector(
      onTap: () => _openRequest(r),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE1E6E2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE9EFEA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(r.icon, color: _green, size: 22),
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
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 13, color: _muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          r.location,
                          style: const TextStyle(fontSize: 11.5, color: _muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${r.code} · ${r.timeAgo}',
                          style: const TextStyle(fontSize: 10.5, color: _muted),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: r.statusBackgroundColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          r.statusLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: r.statusTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
