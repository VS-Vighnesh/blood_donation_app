import 'package:flutter/widgets.dart';
import '../screens/splash_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/home_screen.dart';
import '../screens/emergency_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/history_screen.dart';
import '../screens/rewards_screen.dart';
import '../screens/forgot_password_screen.dart';

class Routes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const home = '/home';
  static const emergency = '/emergency';
  static const profile = '/profile';
  static const history = '/history';
  static const rewards = '/rewards';
  static const forgotPassword = '/forgot-password';
}

class AppRoutes {
  static final Map<String, WidgetBuilder> routes = {
    Routes.splash: (_) => const SplashScreen(),
    Routes.onboarding: (_) => const OnboardingScreen(),
    Routes.login: (_) => const LoginScreen(),
    Routes.register: (_) => const RegisterScreen(),
    Routes.dashboard: (_) => const DashboardScreen(),
    Routes.home: (_) => const HomeScreen(),
    Routes.emergency: (_) => const EmergencyScreen(),
    Routes.profile: (_) => const ProfileScreen(),
    Routes.history: (_) => const HistoryScreen(),
    Routes.rewards: (_) => const RewardsScreen(),
    Routes.forgotPassword: (_) => const ForgotPasswordScreen(),
  };
}