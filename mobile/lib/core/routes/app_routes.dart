import 'package:flutter/material.dart';

/// Centralized route name constants and animated page route builders.
class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const emailVerification = '/email-verification';

  static const mainNav = '/main';
  static const home = '/home';

  static const symptomFlow = '/symptoms/flow';
  static const symptomResult = '/symptoms/result';

  static const imageAnalysis = '/images/analyze';
  static const imageResult = '/images/result';

  // Skin lesion analysis
  static const skinAnalysis = '/skin/analyze';

  static const chat = '/chat';

  static const appointments = '/appointments';
  static const doctorDetail = '/appointments/doctor';
  static const bookAppointment = '/appointments/book';

  static const reports = '/reports';
  static const history = '/history';
  static const profile = '/profile';
  static const emergency = '/emergency';
  static const about = '/about';

  /// Helper to create smooth fade & slide transitions for screen navigation
  static Route<T> createAnimatedRoute<T>(Widget page, {RouteSettings? settings}) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 0.04);
        const end = Offset.zero;
        const curve = Curves.easeOutCubic;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        final fadeTween = Tween<double>(begin: 0.0, end: 1.0).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: animation.drive(tween),
          child: FadeTransition(
            opacity: animation.drive(fadeTween),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}