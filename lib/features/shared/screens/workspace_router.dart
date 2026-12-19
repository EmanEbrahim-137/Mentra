import 'package:flutter/material.dart';
import 'package:maintera/features/employee/screens/employee_home_screen.dart';
import 'package:maintera/features/technician/screens/technician_home_screen.dart';
import 'package:maintera/core/constants/app_routes.dart';
import 'package:maintera/data/models/role_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/features/manager/screens/manager_home_screen.dart';

/// Routes users to their designated workspace based on their authenticated role.
class WorkspaceRouter {
  WorkspaceRouter._();

  static Widget getWorkspaceForUser([RoleModel? role]) {
    final currentRole = role ?? AuthManager.instance.currentUser?.role;
    final roleId = currentRole?.id.toLowerCase() ?? AppRoutes.employee;

    if (roleId == AppRoutes.employee) {
      return const EmployeeScreenHome();
    } else if (roleId == AppRoutes.technician) {
      return const TechnicianScreen();
    } else if (AuthManager.normalizeRoleId(roleId) == AppRoutes.facilityManager ||
        roleId == AppRoutes.manager) {
      return const ManagerHomeScreen();
    } else {
      return const Scaffold(body: SizedBox.shrink());
    }
  }
}
