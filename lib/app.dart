import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/auth/auth_provider.dart';
import 'core/auth/session_wrapper.dart';
import 'core/theme/app_colors.dart';
import 'shell/app_shell.dart';
import 'features/settings/settings_providers.dart';
import 'core/auth/login_screen.dart'; // Make sure this path is correct for your project!

class FlutterPosApp extends ConsumerWidget {
  const FlutterPosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the auth state to see if user is logged in
    final user = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Flutter POS',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),

      // ROUTING LOGIC
      home: user == null
          ? const LoginScreen() // Changed to LoginScreen and removed const if your widget is not constant
          : const SessionWrapper(
              child: AppShell(),
            ),
    );
  }
}
