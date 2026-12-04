import 'package:flutter/material.dart';
import 'package:maintera/screens/employee_screen_home.dart';
import 'package:maintera/screens/techncian_screen.dart';
import '../models/role_model.dart';
import '../services/auth_manager.dart';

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
    } else {
      return const Scaffold(body: SizedBox.shrink());
    }
  }
}