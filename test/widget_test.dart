import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maintera/main.dart';
import 'package:maintera/models/role_model.dart';
import 'package:maintera/screens/home_dashboard_screen.dart';
import 'package:maintera/services/auth_manager.dart';
import 'package:maintera/widgets/app_button.dart';

void main() {
  group('AuthManager Registration & Credential Verification Tests', () {
    test('Unregistered user is strictly REJECTED on Sign In', () async {
      final auth = AuthManager.instance;
      await auth.signOut();

      const employeeRole = RoleModel(
        id: 'employee',
        title: 'Employee',
        subtitle: 'Report and track issues',
        icon: Icons.person,
      );

      final result = await auth.signInWithEmailPassword(
        email: 'ghost_user@unknown.com',
        password: 'password123',
        role: employeeRole,
      );

      // Must be rejected!
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('This email is not registered'));
      expect(auth.isAuthenticated, isFalse);
      expect(auth.currentUser, isNull);
    });

    test('Incorrect password for registered account is strictly REJECTED', () async {
      final auth = AuthManager.instance;
      await auth.signOut();

      const employeeRole = RoleModel(
        id: 'employee',
        title: 'Employee',
        subtitle: 'Report and track issues',
        icon: Icons.person,
      );

      final result = await auth.signInWithEmailPassword(
        email: 'olivia@northstar.com',
        password: 'completely_wrong_password',
        role: employeeRole,
      );

      // Must be rejected!
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('Incorrect password'));
      expect(auth.isAuthenticated, isFalse);
    });

    test('Duplicate Sign Up with existing email is strictly REJECTED', () async {
      final auth = AuthManager.instance;

      const employeeRole = RoleModel(
        id: 'employee',
        title: 'Employee',
        subtitle: 'Report and track issues',
        icon: Icons.person,
      );

      final result = await auth.signUpWithEmailPassword(
        name: 'Imposter',
        email: 'olivia@northstar.com', // already registered!
        password: 'new_password',
        role: employeeRole,
      );

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('already exists'));
    });

    test('Valid Sign Up then Sign In succeeds', () async {
      final auth = AuthManager.instance;
      await auth.signOut();

      const techRole = RoleModel(
        id: 'technician',
        title: 'Technician',
        subtitle: 'Complete maintenance tasks',
        icon: Icons.handyman,
      );

      // 1. Sign Up new user
      final signUpResult = await auth.signUpWithEmailPassword(
        name: 'Marcus Tech',
        email: 'marcus@northstar.com',
        password: 'mypassword',
        role: techRole,
      );
      expect(signUpResult.isSuccess, isTrue);
      expect(auth.currentUser?.name, 'Marcus Tech');

      // 2. Sign Out
      await auth.signOut();
      expect(auth.isAuthenticated, isFalse);

      // 3. Sign In with newly registered credentials
      final signInResult = await auth.signInWithEmailPassword(
        email: 'marcus@northstar.com',
        password: 'mypassword',
        role: techRole,
      );
      expect(signInResult.isSuccess, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.name, 'Marcus Tech');
    });
  });

  group('UI Credential Validation & Role-Based Routing Tests', () {
    testWidgets('Signing in with an unregistered email shows error SnackBar and stays on LoginScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MentaraApp());
      await tester.pumpAndSettle();

      // Tap 'Employee' and Continue
      await tester.tap(find.text('Employee'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Enter unregistered email
      final emailField = find.widgetWithText(TextField, 'olivia@northstar.com');
      await tester.enterText(emailField, 'not_registered@company.com');
      await tester.pumpAndSettle();

      // Tap Sign in securely
      await tester.tap(find.text('Sign in securely'));
      await tester.pumpAndSettle();

      // Error SnackBar appears!
      expect(find.text('This email is not registered. Please create an account first.'), findsOneWidget);

      // Remains on Login Screen (did NOT navigate to dashboard)
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('NORTHSTAR HQ'), findsNothing);
    });

    testWidgets('Employee role routes to Employee HomeDashboardScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MentaraApp());
      await tester.pumpAndSettle();

      // Tap 'Employee' and Continue
      await tester.tap(find.text('Employee'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // olivia@northstar.com is registered as Employee
      await tester.tap(find.text('Sign in securely'));
      await tester.pumpAndSettle();

      // Navigated to Employee Dashboard!
      expect(find.text('NORTHSTAR HQ'), findsOneWidget);
      expect(find.text('Good morning, Olivia'), findsOneWidget);
      // Verify Employee specific feature:
      expect(find.text('Something not working?'), findsOneWidget);
      expect(find.text('Report a maintenance issue in under a minute.'), findsOneWidget);
    });

    testWidgets('Non-employee role routes to RoleWorkspaceScreen and HomeDashboard restricts access',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MentaraApp());
      await tester.pumpAndSettle();

      // Select Facility Manager role
      await tester.tap(find.text('Facility Manager'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Tap 'Sign up' link
      await tester.ensureVisible(find.text('Sign up'));
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      // Fill in new user details
      final textFields = find.byType(TextField);
      await tester.ensureVisible(textFields.at(0));
      await tester.enterText(textFields.at(0), 'David Manager');

      await tester.ensureVisible(textFields.at(1));
      await tester.enterText(textFields.at(1), 'david.manager@northstar.com');

      await tester.ensureVisible(textFields.at(2));
      await tester.enterText(textFields.at(2), 'mypassword123');

      await tester.ensureVisible(textFields.at(3));
      await tester.enterText(textFields.at(3), 'mypassword123');
      await tester.pumpAndSettle();

      // Tap Create account
      final createBtn = find.widgetWithText(AppButton, 'Create account');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      // Verify on Facility Manager Workspace
      expect(find.text('NORTHSTAR HQ'), findsOneWidget);
      expect(find.text('Good morning, David Manager'), findsOneWidget);
      expect(find.text('Facility Manager Workspace'), findsOneWidget);

      // Verify Employee specific screen restricts access for this non-employee:
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeDashboardScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Dashboard Only'), findsOneWidget);
    });

    testWidgets('Tapping Something not working on HomeDashboardScreen opens NewMaintenanceRequestSheet dialog',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MentaraApp());
      await tester.pumpAndSettle();

      // Tap 'Employee' and Continue
      await tester.tap(find.text('Employee'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Sign in as Employee
      await tester.tap(find.text('Sign in securely'));
      await tester.pumpAndSettle();

      // Verify on Employee Dashboard
      expect(find.text('Something not working?'), findsOneWidget);

      // Tap 'Something not working?'
      await tester.tap(find.text('Something not working?'));
      await tester.pumpAndSettle();

      // Now New maintenance request modal dialog is displayed!
      expect(find.text('New maintenance request'), findsOneWidget);
      expect(find.text("Tell the facility team what's wrong"), findsOneWidget);
      expect(find.text('Affected equipment'), findsOneWidget);
      expect(find.text('Problem category'), findsOneWidget);
      expect(find.text('HVAC & cooling'), findsOneWidget);
      expect(find.text('Priority'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Submit request'), findsOneWidget);

      // Submit request in dialog
      await tester.tap(find.text('Submit request'));
      await tester.pumpAndSettle();

      // Dialog dismissed, back to dashboard
      expect(find.text('New maintenance request'), findsNothing);
      expect(find.text('NORTHSTAR HQ'), findsOneWidget);

      // Tap 'Track requests' to open MyRequestsScreen
      await tester.tap(find.text('Track requests'));
      await tester.pumpAndSettle();

      expect(find.text('My requests'), findsOneWidget);
      expect(find.text('Track every issue you report'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      // Test tapping 'New request' floating button opens the dialog as well
      await tester.tap(find.text('New request'));
      await tester.pumpAndSettle();

      expect(find.text('New maintenance request'), findsOneWidget);
    });
  });
}
