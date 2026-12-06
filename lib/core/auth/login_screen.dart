import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final db = ref.read(databaseProvider);
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Hash the typed password to compare against the stored hash
      final hashedPassword = sha256.convert(utf8.encode(password)).toString();

      final users = await db.select(db.users).get();
      final user = users
          .where((u) =>
              u.email == email &&
              u.passwordHash == hashedPassword &&
              u.isActive)
          .firstOrNull;

      if (user != null) {
        // Save session and update state
        await ref.read(authProvider.notifier).login(user);
      } else {
        setState(() => _error = 'Invalid email or password');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Force dark background for the whole screen
      backgroundColor: AppColors.sidebar,
      body: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B), // Dark slate card
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Force text to white
              Text('Welcome Back',
                  style: AppTypography.headlineLarge
                      .copyWith(color: Colors.white)),
              const SizedBox(height: AppSpacing.sm),
              Text('Login to your POS account',
                  style:
                      AppTypography.bodySmall.copyWith(color: Colors.white70)),
              const SizedBox(height: AppSpacing.xl),

              // Force input text to white
              Theme(
                data: Theme.of(context).copyWith(
                  textTheme: Theme.of(context).textTheme.apply(
                        bodyColor: Colors.white,
                        displayColor: Colors.white,
                      ),
                ),
                child: Column(
                  children: [
                    AppInput(
                      label: 'Email',
                      hint: 'admin@flutterpos.com',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppInput(
                      label: 'Password',
                      hint: '••••••••',
                      controller: _passwordController,
                      obscureText: true,
                    ),
                  ],
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Login',
                isLoading: _isLoading,
                expand: true,
                onPressed: _login,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
