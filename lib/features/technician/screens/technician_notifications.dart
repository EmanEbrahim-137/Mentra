import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';

/// Technician notifications: tasks assigned to the technician that are
/// waiting for work to start.
class TechnicianNotificationsScreen extends StatefulWidget {
  const TechnicianNotificationsScreen({super.key});

  @override
  State<TechnicianNotificationsScreen> createState() =>
      _TechnicianNotificationsScreenState();
}

class _TechnicianNotificationsScreenState
    extends State<TechnicianNotificationsScreen> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _green = Color(0xFF234B3C);

  final RequestService _service = RequestServiceImpl();
  List<RequestModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _service.getAllRequests();
    if (!mounted) return;
    setState(() {
      _items = list.where((r) => r.status == RequestStatus.assigned).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F5F1),
        elevation: 0,
        automaticallyImplyLeading: false,
        iconTheme: const IconThemeData(color: _ink),
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(
              child: Text('No assigned tasks', style: TextStyle(color: _muted)),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: _items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _tile(_items[i]),
              ),
            ),
    );
  }

  Future<void> _startWork(RequestModel r) async {
    Navigator.pop(context);
    await _service.updateStatus(r.id, RequestStatus.inProgress);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Work started')));
    _load();
  }

  void _openRequest(RequestModel r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              r.location,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
            const SizedBox(height: 4),
            Text(
              '${r.code} · ${r.timeAgoText}',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
            if ((r.description ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                r.description!,
                style: const TextStyle(fontSize: 14, color: _ink),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _startWork(r),
                child: const Text('Start work'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(RequestModel r) {
    return InkWell(
      onTap: () => _openRequest(r),
      borderRadius: BorderRadius.circular(16),
      child: _tileBody(r),
    );
  }

  Widget _tileBody(RequestModel r) {
    return Container(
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE9EFEA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_late_outlined,
              color: _green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New task assigned, tap to start',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _green,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  r.location,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 3),
                Text(
                  '${r.code} · ${r.timeAgoText}',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
