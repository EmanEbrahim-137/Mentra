import 'package:flutter/material.dart';
import 'package:maintera/screens/employee/employee_screen_home.dart';
import 'package:maintera/screens/techncian/techncian_screen.dart';
import '../models/role_model.dart';
import '../services/auth_manager.dart';
import 'manager/manager_home_screen.dart';

/// Routes users to their designated workspace based on their authenticated role.
class WorkspaceRouter {
  WorkspaceRouter._();

  static Widget getWorkspaceForUser([RoleModel? role]) {
    final currentRole = role ?? AuthManager.instance.currentUser?.role;
    final roleId = currentRole?.id.toLowerCase() ?? 'employee';

    if (roleId == 'employee') {
      return const EmployeeScreenHome();
    } else if (roleId == 'technician') {
      return const TechnicianScreen();
    } else if (AuthManager.normalizeRoleId(roleId) == 'facility_manager' ||
        roleId == 'manager') {
      return const ManagerHomeScreen();
    } else {
      return const Scaffold(body: SizedBox.shrink());
    }
  }
}
