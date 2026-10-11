import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

import 'services/notification_service.dart';

import 'core/config/api_config.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';

import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/language_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/profile_provider.dart';

import 'features/splash/splash_screen.dart';
import 'features/onboarding/onboarding_screen.dart';

import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/email_verification_screen.dart';

import 'features/navigation/main_nav_screen.dart';

import 'features/symptoms/symptom_flow_screen.dart';
import 'features/symptoms/symptom_result_screen.dart';

import 'features/images/image_analysis_screen.dart';
import 'features/images/image_result_screen.dart';

import 'features/skin/skin_analysis_screen.dart';

import 'features/chat/chat_screen.dart';

import 'features/appointments/appointments_screen.dart';

import 'features/reports/reports_screen.dart';
import 'features/history/history_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/emergency/emergency_screen.dart';
import 'features/about/about_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.init();

  await Firebase.initializeApp(
    options:
        DefaultFirebaseOptions
            .currentPlatform,
  );

  // Phase 10: medication/appointment reminders. init() sets up the plugin;
  // requestPermissions() shows the OS notification-permission prompt once
  // at startup (Android 13+ / iOS both require explicit opt-in).
  await NotificationService().init();
  await NotificationService().requestPermissions();

  runApp(
    const MedVisionApp(),
  );
}

class MedVisionApp
    extends StatelessWidget {
  const MedVisionApp({
    super.key,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              ThemeProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) =>
              LocaleProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) =>
              LanguageProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) =>
              AuthProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) =>
              ProfileProvider(),
        ),
      ],

      child: Consumer2<
          ThemeProvider,
          LanguageProvider>(
        builder: (
          context,
          themeProvider,
          languageProvider,
          _,
        ) {
          return MaterialApp(
            title: 'MedVision AI',

            debugShowCheckedModeBanner:
                false,

            theme:
                AppTheme.light,

            darkTheme:
                AppTheme.dark,

            themeMode:
                themeProvider.themeMode,

            locale:
                languageProvider.currentLocale,

            supportedLocales:
                const [
              Locale('en'),
              Locale('hi'),
              Locale('gu'),
            ],

            localizationsDelegates:
                const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            initialRoute:
                AppRoutes.splash,

            routes: {
              // ------------------------------------------------
              // AUTH / STARTUP
              // ------------------------------------------------

              AppRoutes.splash:
                  (_) =>
                      const SplashScreen(),

              AppRoutes.onboarding:
                  (_) =>
                      const OnboardingScreen(),

              AppRoutes.login:
                  (_) =>
                      const LoginScreen(),

              AppRoutes.register:
                  (_) =>
                      const RegisterScreen(),

              AppRoutes.forgotPassword:
                  (_) =>
                      const ForgotPasswordScreen(),

              AppRoutes.emailVerification:
                  (_) =>
                      const EmailVerificationScreen(),

              // ------------------------------------------------
              // MAIN APP
              // ------------------------------------------------

              AppRoutes.mainNav:
                  (_) =>
                      const MainNavScreen(),

              // ------------------------------------------------
              // SYMPTOMS
              // ------------------------------------------------

              AppRoutes.symptomFlow:
                  (_) =>
                      const SymptomFlowScreen(),

              AppRoutes.symptomResult:
                  (context) {
                final arguments =
                    ModalRoute.of(
                      context,
                    )?.settings.arguments;

                Map<String, dynamic>?
                    result;

                if (arguments
                    is Map<String, dynamic>) {
                  result =
                      arguments;
                }

                return SymptomResultScreen(
                  result: result,
                );
              },

              // ------------------------------------------------
              // X-RAY IMAGE ANALYSIS
              // ------------------------------------------------

              AppRoutes.imageAnalysis:
                  (_) =>
                      const ImageAnalysisScreen(),

              AppRoutes.imageResult:
                  (context) {
                final arguments =
                    ModalRoute.of(
                      context,
                    )?.settings.arguments;

                Map<String, dynamic>?
                    result;

                if (arguments
                    is Map<String, dynamic>) {
                  result =
                      arguments;
                }

                return ImageResultScreen(
                  result: result,
                );
              },

              // ------------------------------------------------
              // SKIN
              // ------------------------------------------------

              AppRoutes.skinAnalysis:
                  (_) =>
                      const SkinAnalysisScreen(),

              // ------------------------------------------------
              // CHAT
              // ------------------------------------------------

              AppRoutes.chat:
                  (_) =>
                      const ChatScreen(),

              // ------------------------------------------------
              // APPOINTMENTS
              // ------------------------------------------------

              AppRoutes.appointments:
                  (_) =>
                      const AppointmentsScreen(),

              // ------------------------------------------------
              // REPORTS
              // ------------------------------------------------

              AppRoutes.reports:
                  (_) =>
                      const ReportsScreen(),

              // ------------------------------------------------
              // HISTORY
              // ------------------------------------------------

              AppRoutes.history:
                  (_) =>
                      const HistoryScreen(),

              // ------------------------------------------------
              // PROFILE
              // ------------------------------------------------

              AppRoutes.profile:
                  (_) =>
                      const ProfileScreen(),

              // ------------------------------------------------
              // EMERGENCY
              // ------------------------------------------------

              AppRoutes.emergency:
                  (_) =>
                      const EmergencyScreen(),

              AppRoutes.about:
                  (_) =>
                      const AboutScreen(),
            },
          );
        },
      ),
    );
  }
}