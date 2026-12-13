import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/alerts/presentation/pages/alerts_page.dart';
import '../../features/assessment/presentation/pages/assessment_result_page.dart';
import '../../features/assessment/presentation/pages/step1_page.dart';
import '../../features/assessment/presentation/pages/step2_page.dart';
import '../../features/assessment/presentation/pages/step3_page.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/check_in/presentation/pages/check_in_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/guidance/presentation/pages/guidance_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/progress/presentation/pages/progress_page.dart';
import '../storage/app_prefs.dart';
import '../widgets/app_shell.dart';

class Routes {
  static const onboarding = '/onboarding';
  static const auth = '/auth';

  // Tabs
  static const dashboard = '/dashboard';
  static const guidance = '/guidance';
  static const progress = '/progress';
  static const profile = '/profile';

  // Flows
  static const assessmentStep1 = '/assessment/step-1';
  static const assessmentStep2 = '/assessment/step-2';
  static const assessmentStep3 = '/assessment/step-3';
  static const assessmentResult = '/assessment/result';
  static const alerts = '/alerts';
  static const checkIn = '/check-in';
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ValueNotifier<AuthStatus>(ref.read(authProvider));
  ref.listen<AuthStatus>(authProvider, (_, next) => auth.value = next);
  ref.onDispose(auth.dispose);

  return GoRouter(
    initialLocation: ref.read(appPrefsProvider).onboardingSeen ? Routes.auth : Routes.onboarding,    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.value == AuthStatus.loggedIn;
      final loc = state.matchedLocation;
      final isPublic = loc == Routes.onboarding || loc == Routes.auth;
      if (!loggedIn && !isPublic) return Routes.auth;
      if (loggedIn && isPublic) return Routes.dashboard;
      return null;
    },
    routes: [
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingPage()),
      GoRoute(path: Routes.auth, builder: (_, __) => const AuthPage()),
      GoRoute(path: Routes.assessmentStep1, builder: (_, __) => const Step1Page()),
      GoRoute(path: Routes.assessmentStep2, builder: (_, __) => const Step2Page()),
      GoRoute(path: Routes.assessmentStep3, builder: (_, __) => const Step3Page()),
      GoRoute(path: Routes.assessmentResult, builder: (_, __) => const AssessmentResultPage()),
      GoRoute(path: Routes.alerts, builder: (_, __) => const AlertsPage()),
      GoRoute(path: Routes.checkIn, builder: (_, __) => const CheckInPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.dashboard, builder: (_, __) => const DashboardPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.guidance, builder: (_, __) => const GuidancePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.progress, builder: (_, __) => const ProgressPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.profile, builder: (_, __) => const ProfilePage()),
          ]),
        ],
      ),
    ],
  );
});