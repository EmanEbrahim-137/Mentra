import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';
import 'package:maintera/features/requests/services/request_service.dart';
import 'package:maintera/features/technician/widgets/technician_review_sheet.dart';

/// Shows only the tasks the technician is working on (status In progress),
/// each with a Resolved button to finish it.
class InprogressRequests extends StatefulWidget {
  const InprogressRequests({super.key});

  @override
  State<InprogressRequests> createState() => _InprogressRequestsState();
}

class _InprogressRequestsState extends State<InprogressRequests> {
  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _green = Color(0xFF234B3C);

  final RequestService _service = RequestServiceImpl();
  List<RequestModel> _pending = [];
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
      _pending = list
          .where((r) => r.status == RequestStatus.inProgress)
          .toList();
      _loading = false;
    });
  }

  Future<void> _submitReview(RequestModel r) async {
    final submitted = await TechnicianReviewSheet.show(context, r);
    if (!mounted) return;
    if (submitted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F5F1),
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
        title: const Text(
          'Active work',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _pending.isEmpty
          ? const Center(
              child: Text(
                'No tasks in progress',
                style: TextStyle(color: _muted),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: _pending.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _card(_pending[i]),
              ),
            ),
    );
  }

  Widget _card(RequestModel r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E6E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(r.location, style: const TextStyle(fontSize: 12, color: _muted)),
          const SizedBox(height: 3),
          Text(
            '${r.code} · ${r.timeAgo}',
            style: const TextStyle(fontSize: 11, color: _muted),
          ),
          if ((r.description ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.description!,
              style: const TextStyle(fontSize: 12.5, color: _ink),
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _submitReview(r),
              child: const Text('Submit for review'),
            ),
          ),
        ],
      ),
    );
  }
}
