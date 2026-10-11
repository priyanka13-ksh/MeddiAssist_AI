import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../providers/profile_provider.dart';
import '../../services/appointment_api_service.dart';
import '../../services/notification_service.dart';

class BookAppointmentScreen extends StatefulWidget {
  final Doctor doctor;
  const BookAppointmentScreen({super.key, required this.doctor});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedSlot;
  bool _booking = false;

  final AppointmentApiService _apiService = AppointmentApiService();

  /// Combines the picked calendar day with the picked "10:00 AM"-style
  /// slot label into one DateTime for the backend's `scheduled_at`.
  DateTime _combineDateAndSlot(DateTime date, String slot) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(slot.trim());

    if (match == null) {
      // Slot didn't match the expected "H:MM AM/PM" format — fall back
      // to the selected day at midnight rather than crashing the booking.
      return DateTime(date.year, date.month, date.day);
    }

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final isPm = match.group(3)!.toUpperCase() == 'PM';

    if (isPm && hour != 12) hour += 12;
    if (!isPm && hour == 12) hour = 0;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  Future<void> _confirm() async {
    if (_selectedSlot == null) return;

    setState(() => _booking = true);

    try {
      final appointment = await _apiService.createAppointment(
        doctorId: widget.doctor.id,
        scheduledAt: _combineDateAndSlot(_selectedDate, _selectedSlot!),
        profileId: int.tryParse(context.read<ProfileProvider>().activeProfileId ?? ''),
      );

      // Reminder scheduling is best-effort — a failure here shouldn't undo
      // a booking that already succeeded on the backend.
      final id = int.tryParse(appointment.id);
      if (id != null) {
        try {
          await NotificationService().scheduleAppointmentReminder(
            appointmentId: id,
            doctorName: widget.doctor.name,
            scheduledAt: appointment.dateTime,
          );
        } catch (_) {
          // Ignore — the appointment itself is already booked.
        }
      }

      if (!mounted) return;
      setState(() => _booking = false);

      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Appointment Booked'),
          content: Text('Your appointment with ${widget.doctor.name} is confirmed for $_selectedSlot.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      // Tell DoctorDetailScreen (and in turn AppointmentsScreen) that a
      // booking succeeded, so the "My Appointments" tab can refresh.
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _booking = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary;
    final days = List.generate(7, (i) => DateTime.now().add(Duration(days: i)));

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.doctor.name, style: AppTypography.headlineSmall(textColor)),
              Text(widget.doctor.specialty, style: AppTypography.bodyMedium(AppColors.lightTextMuted)),
              const SizedBox(height: AppSpacing.xl),
              Text('Select Date', style: AppTypography.titleMedium(textColor)),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: days.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final d = days[i];
                    final selected = d.day == _selectedDate.day && d.month == _selectedDate.month;
                    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDate = d),
                      child: Container(
                        width: 56,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary : AppColors.lightSurfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(weekdays[d.weekday - 1], style: AppTypography.labelSmall(selected ? Colors.white : AppColors.lightTextMuted)),
                            const SizedBox(height: 4),
                            Text('${d.day}', style: AppTypography.titleMedium(selected ? Colors.white : textColor)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Select Time Slot', style: AppTypography.titleMedium(textColor)),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: widget.doctor.availableSlots.map((s) {
                  final selected = s == _selectedSlot;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSlot = s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.lightSurfaceAlt,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(s, style: AppTypography.bodyMedium(selected ? Colors.white : textColor)),
                    ),
                  );
                }).toList(),
              ),
              const Spacer(),
              PrimaryButton(label: 'Confirm Booking', onPressed: _selectedSlot == null ? null : _confirm, isLoading: _booking),
            ],
          ),
        ),
      ),
    );
  }
}
