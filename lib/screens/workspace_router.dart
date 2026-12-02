import 'package:flutter/material.dart';
import '../models/role_model.dart';
import '../services/auth_manager.dart';
import 'home_dashboard_screen.dart';

/// Only the Employee role has a real workspace for now.
/// Other roles open an empty page.
class WorkspaceRouter {
  WorkspaceRouter._();

  static Widget getWorkspaceForUser([RoleModel? role]) {
    final currentRole = role ?? AuthManager.instance.currentUser?.role;
    final roleId = currentRole?.id.toLowerCase() ?? 'employee';

    if (roleId == 'employee') {
      return const HomeDashboardScreen();
    }
    return const Scaffold(
      body: Center(
        child: Text(''),
      ),
    );
  }
}