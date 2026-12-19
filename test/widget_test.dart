import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maintera/data/models/equipment_model.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/data/models/role_model.dart';
import 'package:maintera/features/employee/screens/employee_home_screen.dart';
import 'package:maintera/features/manager/screens/manager_home_screen.dart';
import 'package:maintera/features/technician/screens/technician_home_screen.dart';
import 'package:maintera/features/shared/screens/workspace_router.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/features/technician/widgets/technician_review_sheet.dart';

RoleModel _role(String id) => RoleModel(
  id: id,
  title: id,
  subtitle: 'Test role',
  icon: Icons.circle_outlined,
);

RequestModel _request({
  RequestStatus status = RequestStatus.newRequest,
  DateTime? createdAt,
}) {
  return RequestModel(
    id: 'req-1',
    code: 'MR-100',
    title: 'AC not cooling',
    location: 'Building A · Floor 1',
    timeAgo: '',
    createdAt: createdAt ?? DateTime(2026, 1, 1),
    status: status,
    icon: Icons.ac_unit_rounded,
    category: 'Air conditioning',
    priority: 'High',
    description: 'Unit is warm.',
    createdByEmail: 'employee@example.com',
    createdByName: 'Employee',
    createdByDepartment: 'Operations',
    equipmentId: 'eq-1',
    equipmentName: 'HVAC Unit',
    equipmentCode: 'EQ-100',
    equipmentDepartment: 'Facilities',
    equipmentLocation: 'Roof',
  );
}

void main() {
  group('Workspace routing', () {
    test('routes each supported role to its workspace', () {
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('employee')),
        isA<EmployeeScreenHome>(),
      );
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('technician')),
        isA<TechnicianScreen>(),
      );
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('facility_manager')),
        isA<ManagerHomeScreen>(),
      );
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('manager')),
        isA<ManagerHomeScreen>(),
      );
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('supervisor')),
        isA<ManagerHomeScreen>(),
      );
      expect(
        WorkspaceRouter.getWorkspaceForUser(_role('super_admin')),
        isA<ManagerHomeScreen>(),
      );
    });

    test('normalizes management role aliases', () {
      expect(AuthManager.normalizeRoleId('manager'), 'facility_manager');
      expect(AuthManager.normalizeRoleId('supervisor'), 'facility_manager');
      expect(AuthManager.normalizeRoleId('super_admin'), 'facility_manager');
      expect(AuthManager.normalizeRoleId('Technician'), 'technician');
    });
  });

  group('Request workflow model', () {
    test('parses every workflow status and common aliases', () {
      for (final status in RequestStatus.values) {
        expect(RequestModel.parseStatus(status.name), status);
      }
      expect(RequestModel.parseStatus('new'), RequestStatus.newRequest);
      expect(RequestModel.parseStatus('in_progress'), RequestStatus.inProgress);
      expect(
        RequestModel.parseStatus('awaiting_review'),
        RequestStatus.awaitingReview,
      );
      expect(RequestModel.parseStatus('resolved'), RequestStatus.completed);
    });

    test('builds a complete status timeline for completed work', () {
      final created = DateTime(2026, 1, 1, 8);
      final request =
          _request(
            status: RequestStatus.completed,
            createdAt: created,
          ).copyWith(
            assignedAt: created.add(const Duration(hours: 1)),
            resolvedAt: created.add(const Duration(hours: 3)),
            reviewedAt: created.add(const Duration(hours: 3)),
            reviewedBy: 'Manager',
          );

      final labels = request.effectiveTimeline
          .map((entry) => entry.label)
          .toList();

      expect(
        labels,
        containsAll([
          'Request submitted',
          'Approved',
          'Assigned',
          'In progress',
          'Awaiting review',
          'Completed',
        ]),
      );
    });

    test('serializes spare part usage for manager review', () {
      const part = SparePartUsage(name: 'Compressor relay', quantity: 2);
      final decoded = SparePartUsage.fromMap(part.toMap());

      expect(decoded.name, 'Compressor relay');
      expect(decoded.quantity, 2);
      expect(
        SparePartUsage.fromMap({'name': 'Fuse', 'quantity': '3'}).quantity,
        3,
      );
    });
  });

  group('Equipment status model', () {
    test('parses manager-facing equipment statuses', () {
      expect(
        EquipmentModel.parseStatus('operational'),
        EquipmentStatus.operational,
      );
      expect(
        EquipmentModel.parseStatus('under_maintenance'),
        EquipmentStatus.underMaintenance,
      );
      expect(
        EquipmentModel.parseStatus('out of service'),
        EquipmentStatus.outOfService,
      );
    });
  });

  group('Technician review form', () {
    testWidgets('requires inspection results and work performed', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TechnicianReviewSheet(request: _request())),
        ),
      );

      expect(find.text('Submit work for review'), findsOneWidget);
      expect(find.text('Inspection results *'), findsOneWidget);
      expect(find.text('Work performed *'), findsOneWidget);

      await tester.tap(find.text('Submit for review'));
      await tester.pump();

      expect(find.text('Required'), findsWidgets);
    });
  });
}
