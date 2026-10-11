import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../providers/auth_provider.dart';

/// Shown right after registration (and reachable again from Login if a
/// user with an unverified email signs in). Lets the user resend the
/// verification email and re-check their status without leaving the app.
///
/// Verification happens out-of-band (the user taps a link in their email
/// client, possibly on a different device), so this screen polls in the
/// background in addition to offering a manual "I've Verified" button —
/// otherwise the only way to detect it is a manual tap, which is easy to
/// mistake for "broken" if the user checks a beat too early.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _checking = false;
  bool _resending = false;
  int _resendCooldown = 0;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    // Silently re-check every 4 seconds so verifying in another tab/device
    // is picked up automatically, without the user needing to tap anything.
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _checkVerified(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkVerified({bool silent = false}) async {
    final auth = context.read<AuthProvider>();
    if (!silent) setState(() => _checking = true);

    await auth.refreshUser();
    if (!mounted) return;
    if (!silent) setState(() => _checking = false);

    if (auth.isEmailVerified) {
      _pollTimer?.cancel();
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.mainNav, (route) => false);
    } else if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Not verified yet. Make sure you clicked the link in the most recent email "
            "(check spam too) — this screen also rechecks automatically every few seconds.",
          ),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _resend() async {
    final auth = context.read<AuthProvider>();
    setState(() => _resending = true);
    final ok = await auth.resendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _resending = false;
      if (ok) _resendCooldown = 30;
    });
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification email sent.')));
      _startCooldown();
    } else if (auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage!)));
    }
  }

  void _startCooldown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _resendCooldown = (_resendCooldown - 1).clamp(0, 30));
      return _resendCooldown > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textColor = Theme.of(context).textTheme.headlineLarge?.color ?? AppColors.lightTextPrimary;
    final email = auth.user?.email ?? 'your email';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                child: const Icon(Icons.mark_email_unread_outlined, color: AppColors.primary, size: 48),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Verify your email', style: AppTypography.headlineLarge(textColor), textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "We sent a verification link to\n$email",
                style: AppTypography.bodyMedium(AppColors.lightTextMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "This screen updates automatically once you verify — "
                "or tap the button below after clicking the link.",
                style: AppTypography.bodySmall(AppColors.lightTextMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxxl),
              PrimaryButton(label: "I've Verified — Continue", onPressed: () => _checkVerified(), isLoading: _checking),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: _resendCooldown > 0 ? 'Resend Email (${_resendCooldown}s)' : 'Resend Email',
                onPressed: (_resendCooldown > 0 || _resending) ? null : _resend,
              ),
              const SizedBox(height: AppSpacing.xxl),
              TextButton(
                onPressed: () async {
                  _pollTimer?.cancel();
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
                  }
                },
                child: const Text('Use a different account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
