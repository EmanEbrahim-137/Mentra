# Mentra Refactoring Plan

## Current Issues
- Screens are mixed in flat folder structure
- Widgets are not organized by category
- Services are not grouped by domain
- No barrel files for clean imports
- Inconsistent naming conventions
- No architecture documentation

## Target Structure

```
lib/
├── core/
│   ├── constants/
│   │   ├── app_colors.dart
│   │   ├── app_strings.dart
│   │   └── app_routes.dart
│   ├── theme/
│   │   └── app_theme.dart
│   └── utils/
│       ├── formatters.dart
│       └── validators.dart
├── data/
│   ├── models/
│   │   ├── index.dart (barrel)
│   │   ├── user_model.dart
│   │   ├── role_model.dart
│   │   ├── request_model.dart
│   │   ├── equipment_model.dart
│   │   └── permission.dart
│   └── repositories/
│       └── firebase_repository.dart
├── domain/
│   ├── entities/ (same as models, but domain-logic)
│   └── value_objects/
├── features/
│   ├── auth/
│   │   ├── screens/
│   │   │   ├── splash_screen.dart
│   │   │   ├── role_selection_screen.dart
│   │   │   ├── login_screen.dart
│   │   │   ├── sign_up_screen.dart
│   │   │   └── onboarding_screen.dart
│   │   ├── services/
│   │   │   ├── auth_service.dart
│   │   │   └── auth_manager.dart
│   │   └── widgets/
│   │       └── auth_widgets.dart
│   ├── employee/
│   │   ├── screens/
│   │   │   ├── employee_home_screen.dart
│   │   │   ├── my_requests_screen.dart
│   │   │   └── request_details_screen.dart
│   │   └── widgets/
│   │       └── employee_widgets.dart
│   ├── manager/
│   │   ├── screens/
│   │   │   ├── manager_home_screen.dart
│   │   │   ├── dashboard_tab.dart
│   │   │   ├── requests_tab.dart
│   │   │   ├── equipment_tab.dart
│   │   │   ├── users_tab.dart
│   │   │   ├── request_details_screen.dart
│   │   │   └── review_screen.dart
│   │   └── widgets/
│   │       └── manager_widgets.dart
│   ├── technician/
│   │   ├── screens/
│   │   │   ├── technician_home_screen.dart
│   │   │   ├── tasks_screen.dart
│   │   │   └── inprogress_requests.dart
│   │   └── widgets/
│   │       └── technician_widgets.dart
│   ├── shared/
│   │   ├── screens/
│   │   │   ├── notifications_screen.dart
│   │   │   └── chatbot_screen.dart
│   │   └── widgets/
│   │       └── shared_widgets.dart
│   └── requests/
│       ├── screens/
│       │   └── new_request_sheet.dart
│       └── services/
│           └── request_service.dart
├── shared/
│   ├── widgets/
│   │   ├── common/
│   │   │   ├── app_button.dart
│   │   │   ├── custom_text_field.dart
│   │   │   └── loading_indicators.dart
│   │   ├── cards/
│   │   │   ├── metric_card.dart
│   │   │   ├── recent_request_card.dart
│   │   │   └── weekly_summary_card.dart
│   │   ├── forms/
│   │   │   └── new_request_sheet.dart
│   │   ├── navigation/
│   │   │   └── mentara_bottom_nav.dart
│   │   ├── feedback/
│   │   │   └── cta_banner.dart
│   │   ├── branding/
│   │   │   ├── mentara_logo.dart
│   │   │   └── security_badge.dart
│   │   └── background/
│   │       └── background_contour.dart
│   │   └── index.dart (barrel)
│   ├── services/
│   │   ├── index.dart (barrel)
│   │   ├── notification_service.dart
│   │   ├── user_management_service.dart
│   │   ├── equipment_service.dart
│   │   ├── firebase_service.dart
│   │   └── chatbot_service.dart
│   └── utils/
│       ├── date_formatters.dart
│       └── constants.dart
└── main.dart
```

## Refactoring Steps

### Phase 1: Create New Folder Structure
1. Create feature-based folders
2. Create widget category folders
3. Create service sub-folders

### Phase 2: Move Files
1. Move screens to feature folders
2. Move widgets to category folders
3. Move services to service folders
4. Move models to data/models

### Phase 3: Create Barrel Files
1. Create index.dart for each major folder
2. Export all public APIs
3. Update imports gradually

### Phase 4: Code Cleanup
1. Fix all import statements
2. Add proper documentation
3. Ensure consistent naming
4. Remove unused imports

### Phase 5: Documentation
1. Create ARCHITECTURE.md
2. Add inline code comments
3. Document key decisions
