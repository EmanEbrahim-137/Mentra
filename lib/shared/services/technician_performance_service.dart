import '../../data/models/request_model.dart';

class TechnicianPerformance {
  final String technicianId;
  final String technicianName;
  final String technicianEmail;
  final int totalAssigned;
  final int completed;
  final int inProgress;
  final double responseRate;
  final double efficiency;
  final double averageResponseTimeHours;

  TechnicianPerformance({
    required this.technicianId,
    required this.technicianName,
    required this.technicianEmail,
    required this.totalAssigned,
    required this.completed,
    required this.inProgress,
    required this.responseRate,
    required this.efficiency,
    required this.averageResponseTimeHours,
  });
}

class TechnicianPerformanceService {
  static List<TechnicianPerformance> calculatePerformance(
    List<RequestModel> requests,
  ) {
    // Group requests by technician
    final Map<String, List<RequestModel>> technicianRequests = {};

    for (final request in requests) {
      if (request.assignedTechnicianId != null &&
          request.assignedTechnicianId!.isNotEmpty) {
        final techId = request.assignedTechnicianId!;
        technicianRequests.putIfAbsent(techId, () => []);
        technicianRequests[techId]!.add(request);
      }
    }

    // Calculate metrics for each technician
    final List<TechnicianPerformance> performances = [];

    for (final entry in technicianRequests.entries) {
      final techRequests = entry.value;
      final totalAssigned = techRequests.length;
      final completed = techRequests
          .where((r) => r.status == RequestStatus.completed)
          .length;
      final inProgress = techRequests
          .where((r) => r.status == RequestStatus.inProgress)
          .length;

      // Calculate response rate (percentage of assigned requests relative to total)
      final totalRequests = requests.length;
      final responseRate = totalRequests > 0
          ? (totalAssigned / totalRequests) * 100
          : 0.0;

      // Calculate efficiency (percentage of completed requests)
      final efficiency =
          totalAssigned > 0 ? (completed / totalAssigned) * 100 : 0.0;

      // Calculate average response time (from creation to assignment)
      final responseTimes = <double>[];
      for (final request in techRequests) {
        if (request.createdAt != null && request.assignedAt != null) {
          final diff = request.assignedAt!.difference(request.createdAt!);
          responseTimes.add(diff.inHours.toDouble());
        }
      }
      final averageResponseTimeHours = responseTimes.isNotEmpty
          ? responseTimes.reduce((a, b) => a + b) / responseTimes.length
          : 0.0;

      // Get technician info from first request
      final firstRequest = techRequests.first;
      final technicianName =
          firstRequest.assignedTechnicianName ?? 'Unknown Technician';
      final technicianEmail =
          firstRequest.assignedTechnicianEmail ?? 'No email';

      performances.add(
        TechnicianPerformance(
          technicianId: entry.key,
          technicianName: technicianName,
          technicianEmail: technicianEmail,
          totalAssigned: totalAssigned,
          completed: completed,
          inProgress: inProgress,
          responseRate: responseRate,
          efficiency: efficiency,
          averageResponseTimeHours: averageResponseTimeHours,
        ),
      );
    }

    // Sort by efficiency (highest first)
    performances.sort((a, b) => b.efficiency.compareTo(a.efficiency));

    return performances;
  }
}
