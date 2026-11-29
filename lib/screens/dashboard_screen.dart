import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import 'super_admin/super_dashboard_screen.dart';
import 'dept_admin/dept_dashboard_screen.dart';

/// Role-aware router: routes Super Admin to SuperDashboard, Dept Admin to DeptDashboard.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    // While profile is loading show a branded splash
    if (auth.isLoadingProfile || auth.adminProfile == null) {
      return Scaffold(
        backgroundColor: SlateTheme.primaryDeepIndigo,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: SlateTheme.accentGold),
              const SizedBox(height: 20),
              const Text(
                AppConstants.instituteName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Loading your profile...',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Route based on role
    if (auth.isSuperAdmin) {
      return const SuperDashboardScreen();
    }
    return const DeptDashboardScreen();
  }
}
