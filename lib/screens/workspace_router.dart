import 'package:flutter/material.dart';
import '../models/role_model.dart';
import '../services/auth_manager.dart';
import 'home_dashboard_screen.dart';
import 'role_workspace_screen.dart';

/// Routes users to their designated workspace based on their authenticated role.
class WorkspaceRouter {
  WorkspaceRouter._();

  /// Returns the corresponding workspace screen for the current user.
  /// Only 'employee' gets the Employee HomeDashboardScreen.
  /// Other roles (Technician, Supervisor, Facility Manager, Super Admin) get their respective RoleWorkspaceScreen.
  static Widget getWorkspaceForUser([RoleModel? role]) {
    final currentRole = role ?? AuthManager.instance.currentUser?.role;
    final roleId = currentRole?.id.toLowerCase() ?? 'employee';

    if (roleId == 'employee') {
      return const HomeDashboardScreen();
    } else {
      return RoleWorkspaceScreen(role: currentRole);
    }
  }
}
