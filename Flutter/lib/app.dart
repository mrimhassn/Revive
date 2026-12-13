import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/alerts/presentation/providers/alerts_provider.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/dashboard/presentation/providers/dashboard_provider.dart';

class ReViveApp extends ConsumerStatefulWidget {
  const ReViveApp({super.key});

  @override
  ConsumerState<ReViveApp> createState() => _ReViveAppState();
}

class _ReViveAppState extends ConsumerState<ReViveApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final auth = ref.read(authProvider.notifier);
    auth.checkExpiry();
    // A new day may have started while the app was in the background.
    if (ref.read(authProvider) == AuthStatus.loggedIn) {
      ref.invalidate(dashboardProvider);
      ref.invalidate(alertsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'ReVive',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}