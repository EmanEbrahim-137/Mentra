import 'package:flutter/material.dart';
import '../../../data/models/request_model.dart';

class EmployeeRequestDetailsScreen extends StatelessWidget {
  final RequestModel request;

  const EmployeeRequestDetailsScreen({
    super.key,
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F8F7),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,color: Colors.black,),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          request.code,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A2E26),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: request.statusBackgroundColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStatusIcon(request.status),
                    color: request.statusTextColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.statusLabel,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: request.statusTextColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          request.timeAgoText,
                          style: TextStyle(
                            fontSize: 12,
                            color: request.statusTextColor.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Request Details
            _buildSection('Request Details', [
              _buildDetailRow('Title', request.title),
              _buildDetailRow('Location', request.location),
              _buildDetailRow('Category', request.category ?? 'General'),
              _buildDetailRow('Priority', request.priorityLabel),
            ]),
            const SizedBox(height: 20),

            // Description
            if (request.description != null && request.description!.isNotEmpty) ...[
              _buildSection('Description', [
                Text(
                  request.description!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1A2E26),
                    height: 1.5,
                  ),
                ),
              ]),
              const SizedBox(height: 20),
            ],

            // Rejection Reason
            if (request.status == RequestStatus.rejected &&
                request.rejectionReason != null &&
                request.rejectionReason!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE8E4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB42318)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.cancel_rounded,
                          color: Color(0xFFB42318),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Rejection Reason',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB42318),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      request.rejectionReason!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF1A2E26),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Rework Reason
            if (request.reworkReason != null && request.reworkReason!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB85C00)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.assignment_return_rounded,
                          color: Color(0xFFB85C00),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Rework Reason',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB85C00),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      request.reworkReason!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF1A2E26),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Timeline
            _buildSection('Timeline', [
              ...request.effectiveTimeline.map((entry) => _TimelineEntry(entry: entry)),
            ]),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A2E26),
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF7D8E87),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF1A2E26),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStatusIcon(RequestStatus status) {
    switch (status) {
      case RequestStatus.newRequest:
        return Icons.fiber_new_rounded;
      case RequestStatus.approved:
        return Icons.check_circle_outline_rounded;
      case RequestStatus.rejected:
        return Icons.cancel_rounded;
      case RequestStatus.assigned:
        return Icons.assignment_ind_outlined;
      case RequestStatus.inProgress:
        return Icons.handyman_outlined;
      case RequestStatus.awaitingReview:
        return Icons.rate_review_outlined;
      case RequestStatus.completed:
        return Icons.task_alt_rounded;
    }
  }
}

class _TimelineEntry extends StatelessWidget {
  final RequestTimelineEntry entry;

  const _TimelineEntry({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: const Color(0xFF234B3C),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A2E26),
                  ),
                ),
                if (entry.actor != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'by ${entry.actor}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF7D8E87),
                    ),
                  ),
                ],
                if (entry.note != null && entry.note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.note!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB85C00),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _formatDate(entry.timestamp),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF98A7A0),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    
    return '${date.day}/${date.month}/${date.year}';
  }
}
