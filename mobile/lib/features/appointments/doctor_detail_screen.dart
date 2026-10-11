import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import 'book_appointment_screen.dart';

class DoctorDetailScreen extends StatelessWidget {
  final Doctor doctor;
  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary;
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(doctor.name[0], style: AppTypography.displayLarge(AppColors.primary)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(doctor.name, style: AppTypography.headlineMedium(textColor)),
                  const SizedBox(height: 2),
                  Text(doctor.specialty, style: AppTypography.bodyMedium(AppColors.lightTextMuted)),
                  const SizedBox(height: AppSpacing.sm),
                  if (doctor.isDemo)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.14), borderRadius: BorderRadius.circular(20)),
                      child: Text('DEMO PROFILE', style: AppTypography.labelSmall(AppColors.warning)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Stat(icon: Icons.star_rounded, label: doctor.rating.toStringAsFixed(1), sub: 'Rating'),
                const _Stat(icon: Icons.people_outline_rounded, label: '1.2k+', sub: 'Patients'),
                const _Stat(icon: Icons.work_outline_rounded, label: '10 yrs', sub: 'Experience'),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('About', style: AppTypography.titleLarge(textColor)),
            const SizedBox(height: AppSpacing.sm),
            Text(doctor.bio, style: AppTypography.bodyMedium(AppColors.lightTextMuted)),
            const SizedBox(height: AppSpacing.xl),
            Text('Available Slots Today', style: AppTypography.titleLarge(textColor)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: doctor.availableSlots
                  .map((s) => Chip(label: Text(s), backgroundColor: AppColors.primaryLight))
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            PrimaryButton(
              label: 'Book Appointment',
              icon: Icons.calendar_month_rounded,
              onPressed: () async {
                final booked = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => BookAppointmentScreen(doctor: doctor)),
                );

                if (booked == true && context.mounted) {
                  Navigator.of(context).pop(true);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  const _Stat({required this.icon, required this.label, required this.sub});

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.lightTextPrimary;
    return Column(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.titleMedium(textColor)),
        Text(sub, style: AppTypography.bodySmall(AppColors.lightTextMuted)),
      ],
    );
  }
}
