import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const _ink = Color(0xFF1A2E26);
  static const _muted = Color(0xFF7D8E87);
  static const _border = Color(0xFFE8ECE9);
  static const _green = Color(0xFF234B3C);

  IconData _iconFor(AppNotification n) {
    if (n.type == 'request_created') return Icons.assignment_late_outlined;
    if (n.type == 'request_accepted') return Icons.check_circle_outline_rounded;
    if (n.type == 'request_rejected') return Icons.cancel_outlined;
    if (n.type == 'request_completed') return Icons.task_alt_rounded;
    if (n.title.contains('Resolved')) return Icons.task_alt_rounded;
    if (n.title.contains('In progress')) return Icons.engineering_outlined;
    if (n.title.contains('Assigned')) return Icons.check_circle_outline_rounded;
    return Icons.notifications_outlined;
  }

  String _timeText(DateTime? t) {
    if (t == null) return 'Just now';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    if (d.inDays == 1) return 'Yesterday';
    return '${d.inDays} days ago';
  }

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _ink,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: service.markAllRead,
            child: const Text(
              'Mark all read',
              style: TextStyle(color: _green, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<AppNotification>>(
        valueListenable: service.notifications,
        builder: (context, items, _) {
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: _muted, fontSize: 13.5),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final n = items[i];
              return InkWell(
                onTap: n.unread ? () => service.markRead(n.id) : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: n.unread ? const Color(0xFFF0F7F4) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5EE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_iconFor(n), size: 20, color: _green),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              n.body,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _timeText(n.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF98A7A0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (n.unread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFD9534F),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
