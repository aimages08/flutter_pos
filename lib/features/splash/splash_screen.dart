import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/auth/login_screen.dart';
import '../../shell/app_shell.dart';
import '../../core/database/database_seeder.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      final db = ref.read(databaseProvider);
      final seeder = DatabaseSeeder(db);
      await seeder.seed();

      // Wait a moment to let the authProvider finish loading the session from SharedPreferences
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        // Read the auth state (changed from loggedInUserProvider to authProvider)
        final currentUser = ref.read(authProvider);

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                currentUser != null ? const AppShell() : const LoginScreen(),
          ),
        );
      }
    } catch (e) {
      debugPrint('Initialization Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sidebar,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 80,
              width: 80,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child:
                  const Icon(Icons.storefront, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              'Flutter POS',
              style: AppTypography.headlineLarge.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
