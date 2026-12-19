import 'package:flutter/material.dart';
import 'package:maintera/core/constants/app_colors.dart';
import 'package:maintera/core/constants/app_strings.dart';
import 'package:maintera/core/utils/validators.dart';
import 'package:maintera/data/models/role_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/shared/widgets/common/app_button.dart';
import 'package:maintera/shared/widgets/background/background_contour.dart';
import 'package:maintera/shared/widgets/common/custom_text_field.dart';
import 'package:maintera/shared/widgets/branding/mentara_logo.dart';
import 'package:maintera/shared/widgets/branding/security_badge.dart';
import 'sign_up_screen.dart';
import 'package:maintera/features/shared/screens/workspace_router.dart';

class LoginScreen extends StatefulWidget {
  final RoleModel role;
  final String? specialty;

  const LoginScreen({super.key, required this.role, this.specialty});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Default mock data matching design
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (Validators.isBlank(email) || Validators.isEmpty(password)) return;

    setState(() => _isLoading = true);

    // Authenticate using the AuthManager Singleton (validates registered accounts)
    final result = await AuthManager.instance.signInWithEmailPassword(
      email: email,
      password: password,
      role: widget.role,
      specialty: widget.specialty,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.errorMessage ?? 'Authentication failed.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => WorkspaceRouter.getWorkspaceForUser(widget.role),
      ),
    );
  }

  // Temporarily disabled - Google Sign In button is hidden from UI
  // Future<void> _onGoogleSignIn() async {
  //   setState(() => _isLoading = true);

  //   final result = await AuthManager.instance.signInWithGoogle(
  //     specialty: widget.specialty,
  //     role: widget.role,
  //   );

  //   if (!mounted) return;
  //   setState(() => _isLoading = false);

  //   if (!result.isSuccess) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         backgroundColor: AppColors.primary,
  //         behavior: SnackBarBehavior.floating,
  //         content: Text(
  //           result.errorMessage ?? 'Authentication failed.',
  //           style: const TextStyle(color: Colors.white),
  //         ),
  //       ),
  //     );
  //     return;
  //   }

  //   Navigator.of(context).pushReplacement(
  //     MaterialPageRoute(
  //       builder: (_) => WorkspaceRouter.getWorkspaceForUser(widget.role),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background subtle contour arcs
          const BackgroundContour(),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 4),

                  // Top Navigation Bar (Back button + Centered Mentara Logo)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(22),
                          splashColor: AppColors.splash,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.surfaceElevated,
                              border: Border.all(
                                color: AppColors.cardBorder,
                                width: 1.0,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),

                      // Centered Mentara Logo
                      const MentaraLogo(),

                      // Balancing spacer
                      const SizedBox(width: 42),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Center Security Glowing Badge
                  const SecurityBadge(
                    icon: Icons.verified_user_outlined,
                    size: 110,
                  ),

                  const SizedBox(height: 24),

                  // Selected Role kicker
                  Text(
                    widget.role.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // "Welcome back" headline
                  const Text(
                    AppStrings.welcomeBack,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtitle
                  const Text(
                    AppStrings.signInSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Work Email Input
                  CustomTextField(
                    label: AppStrings.workEmail,
                    hintText: AppStrings.workEmailHint,
                    controller: _emailController,
                    prefixIcon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 18),
                  CustomTextField(
                    label: AppStrings.password,
                    hintText: AppStrings.passwordHint,
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    suffixIcon: _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    onSuffixIconTap: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),

                  const SizedBox(height: 28),
                  // "Sign in securely" Button
                  AppButton(
                    label: AppStrings.signInSecurely,
                    variant: AppButtonVariant.light,
                    isLoading: _isLoading,
                    onTap: _onSignIn,
                  ),

                  const SizedBox(height: 18),
                  // Google Sign In Icon Button (Temporarily hidden)
                  // Material(
                  //   color: Colors.transparent,
                  //   child: InkWell(
                  //     onTap: _isLoading ? null : _onGoogleSignIn,
                  //     borderRadius: BorderRadius.circular(22),
                  //     splashColor: AppColors.splash,
                  //     child: Container(
                  //       width: 50,
                  //       height: 50,
                  //       decoration: BoxDecoration(
                  //         shape: BoxShape.circle,
                  //         color: AppColors.surfaceElevated,
                  //         border: Border.all(
                  //           color: AppColors.cardBorder,
                  //           width: 1.0,
                  //         ),
                  //       ),
                  //       child: const Icon(
                  //         Icons.g_mobiledata_rounded,
                  //         size: 28,
                  //         color: AppColors.textPrimary,
                  //       ),
                  //     ),
                  //   ),
                  // ),

                  const SizedBox(height: 18),
                  // Don't have an account? Sign up
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        AppStrings.dontHaveAccount,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SignUpScreen(
                                role: widget.role,
                                specialty: widget.specialty,
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          AppStrings.signUp,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Footer security disclaimer with shield icon
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(width: 6),
                      Text(
                        AppStrings.roleVerifiedSecureAccess,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
