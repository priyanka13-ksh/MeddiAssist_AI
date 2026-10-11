import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_translations.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_cards.dart';
import '../../core/widgets/app_states.dart';
import '../../providers/profile_provider.dart';
import '../../services/medication_api_service.dart';
import '../../services/notification_service.dart';

String formatMedicationDurationInfo(Medication m) {
  if (m.endDate == null) {
    return 'Ongoing';
  }
  final now = DateTime.now();
  if (now.isAfter(m.endDate!)) {
    return 'Ended on ${m.endDate!.day}/${m.endDate!.month}/${m.endDate!.year}';
  }
  final remainingDays = m.endDate!.difference(now).inDays + 1;
  final totalDays = m.startDate != null ? m.endDate!.difference(m.startDate!).inDays : null;
  if (totalDays != null && totalDays > 0) {
    return '$totalDays days duration ($remainingDays day${remainingDays == 1 ? "" : "s"} left)';
  }
  return '$remainingDays day${remainingDays == 1 ? "" : "s"} left';
}

class ManageMedicationsScreen extends StatefulWidget {
  const ManageMedicationsScreen({super.key});

  @override
  State<ManageMedicationsScreen> createState() => _ManageMedicationsScreenState();
}

class _ManageMedicationsScreenState extends State<ManageMedicationsScreen> {
  final MedicationApiService _apiService = MedicationApiService();
  late Future<List<Medication>> _future;

  int? get _profileId => int.tryParse(context.read<ProfileProvider>().activeProfileId ?? '');

  @override
  void initState() {
    super.initState();
    NotificationService().requestPermissions();
    _future = _apiService.getMedications(profileId: _profileId);
  }

  void _reload() {
    setState(() {
      _future = _apiService.getMedications(profileId: _profileId);
    });
  }

  Future<void> _removeMedication(Medication m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${context.tr('delete')} ${m.name}?'),
        content: const Text('Are you sure you want to delete this medication schedule?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('delete'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.deleteMedication(m.id);
      final id = int.tryParse(m.id);
      if (id != null) await NotificationService().cancelForMedication(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Medication ${m.name} deleted.')),
      );
      _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _openAddSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddEditMedicationSheet(apiService: _apiService),
    );

    if (added == true) _reload();
  }

  Future<void> _openEditSheet(Medication m) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddEditMedicationSheet(apiService: _apiService, existingMedication: m),
    );

    if (updated == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('manageMedicationsTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('addMedicationBtn')),
      ),
      body: SafeArea(
        child: FutureBuilder<List<Medication>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingState(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: ErrorState(
                  message: snapshot.error.toString().replaceFirst('Exception: ', ''),
                  onRetry: _reload,
                ),
              );
            }

            final medications = snapshot.data ?? [];

            if (medications.isEmpty) {
              return Center(
                child: EmptyState(
                  icon: Icons.medication_outlined,
                  title: context.tr('noMedicationsTitle'),
                  message: context.tr('noMedicationsSub'),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxxl + AppSpacing.xl,
              ),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/medication_reminder_banner.jpg',
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...medications.map((m) {
                  final textColor = Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.medication_outlined, color: AppColors.secondaryDark),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.dose.isEmpty ? m.name : '${m.name} • ${m.dose}',
                                  style: AppTypography.titleMedium(textColor),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [m.frequency, m.time, formatMedicationDurationInfo(m)].where((s) => s.isNotEmpty).join(' • '),
                                  style: AppTypography.bodySmall(AppColors.lightTextMuted),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.notifications_active_outlined, color: AppColors.primary, size: 20),
                            tooltip: 'Test Alarm Notification',
                            onPressed: () {
                              final title = 'Medication Alarm: ${m.name} 💊';
                              final body = 'Time to take ${m.dose.isEmpty ? m.name : "${m.name} (${m.dose})"} • Scheduled at ${m.time}';
                              NotificationService().showInstantNotification(title: title, body: body);
                              NotificationService().showTopBannerNotification(context, title: title, message: body);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
                            tooltip: 'Edit Schedule',
                            onPressed: () => _openEditSheet(m),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                            tooltip: 'Delete Schedule',
                            onPressed: () => _removeMedication(m),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AddEditMedicationSheet extends StatefulWidget {
  final MedicationApiService apiService;
  final Medication? existingMedication;

  const _AddEditMedicationSheet({
    required this.apiService,
    this.existingMedication,
  });

  @override
  State<_AddEditMedicationSheet> createState() => _AddEditMedicationSheetState();
}

class _AddEditMedicationSheetState extends State<_AddEditMedicationSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _doseController;
  late final TextEditingController _timeController;
  late final TextEditingController _frequencyController;
  late final TextEditingController _customDaysController;
  String _durationMode = '7';
  bool _saving = false;

  bool get _isEditing => widget.existingMedication != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existingMedication;
    _nameController = TextEditingController(text: m?.name ?? '');
    _doseController = TextEditingController(text: m?.dose ?? '');
    _timeController = TextEditingController(text: m?.time ?? '');
    _frequencyController = TextEditingController(text: m?.frequency ?? '');

    if (m != null) {
      if (m.endDate == null) {
        _durationMode = 'ongoing';
        _customDaysController = TextEditingController(text: '7');
      } else {
        final start = m.startDate ?? DateTime.now();
        final diffDays = m.endDate!.difference(start).inDays;
        if ([3, 5, 7, 14, 30].contains(diffDays)) {
          _durationMode = diffDays.toString();
          _customDaysController = TextEditingController(text: '7');
        } else if (diffDays > 0) {
          _durationMode = 'custom';
          _customDaysController = TextEditingController(text: diffDays.toString());
        } else {
          _durationMode = '7';
          _customDaysController = TextEditingController(text: '7');
        }
      }
    } else {
      _durationMode = '7';
      _customDaysController = TextEditingController(text: '7');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _timeController.dispose();
    _frequencyController.dispose();
    _customDaysController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final dose = _doseController.text.trim();
    final time = _timeController.text.trim();
    final freq = _frequencyController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a medication name.')),
      );
      return;
    }

    final DateTime startDate = widget.existingMedication?.startDate ?? DateTime.now();
    DateTime? endDate;

    if (_durationMode == 'ongoing') {
      endDate = null;
    } else {
      int days = 7;
      if (_durationMode == 'custom') {
        days = int.tryParse(_customDaysController.text.trim()) ?? 7;
      } else {
        days = int.tryParse(_durationMode) ?? 7;
      }
      if (days < 1) days = 1;
      endDate = startDate.add(Duration(days: days));
    }

    setState(() => _saving = true);

    try {
      Medication med;
      if (_isEditing) {
        med = await widget.apiService.updateMedication(
          medicationId: widget.existingMedication!.id,
          name: name,
          dose: dose.isEmpty ? null : dose,
          time: time.isEmpty ? null : time,
          frequency: freq.isEmpty ? null : freq,
          startDate: startDate,
          endDate: endDate,
        );
      } else {
        med = await widget.apiService.createMedication(
          name: name,
          dose: dose.isEmpty ? null : dose,
          time: time.isEmpty ? null : time,
          frequency: freq.isEmpty ? null : freq,
          startDate: startDate,
          endDate: endDate,
          profileId: int.tryParse(context.read<ProfileProvider>().activeProfileId ?? ''),
        );
      }

      final id = int.tryParse(med.id);
      if (id != null && med.time.isNotEmpty) {
        try {
          await NotificationService().scheduleMedicationReminders(
            medicationId: id,
            medicationName: med.name,
            dose: med.dose,
            timeLabelsCsv: med.time,
            endDate: med.endDate,
          );
          if (mounted) {
            NotificationService().scheduleRealtimeAlarmTimer(
              context: context,
              medicationId: id,
              medicationName: med.name,
              dose: med.dose,
              timeLabelsCsv: med.time,
              endDate: med.endDate,
            );
          }
        } catch (_) {}
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Medication schedule saved for ${_durationMode == "ongoing" ? "ongoing period" : "duration"}!',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditing ? 'Edit Medication Schedule' : 'Add Medication Schedule',
              style: AppTypography.titleLarge(
                Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.medication_outlined)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _doseController,
              decoration: const InputDecoration(labelText: 'Dose (e.g. 500mg)', prefixIcon: Icon(Icons.scale_outlined)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _timeController,
              decoration: const InputDecoration(labelText: 'Time (e.g. 8:00 AM, 8:00 PM)', prefixIcon: Icon(Icons.schedule_outlined)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _frequencyController,
              decoration: const InputDecoration(labelText: 'Frequency (e.g. Twice daily)', prefixIcon: Icon(Icons.repeat_rounded)),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _durationMode,
              decoration: const InputDecoration(
                labelText: 'Reminder Duration (Days)',
                prefixIcon: Icon(Icons.date_range_outlined),
              ),
              items: const [
                DropdownMenuItem(value: '3', child: Text('3 Days')),
                DropdownMenuItem(value: '5', child: Text('5 Days')),
                DropdownMenuItem(value: '7', child: Text('7 Days (1 Week)')),
                DropdownMenuItem(value: '14', child: Text('14 Days (2 Weeks)')),
                DropdownMenuItem(value: '30', child: Text('30 Days (1 Month)')),
                DropdownMenuItem(value: 'custom', child: Text('Custom Days...')),
                DropdownMenuItem(value: 'ongoing', child: Text('Ongoing (No Limit)')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _durationMode = val);
              },
            ),
            if (_durationMode == 'custom') ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _customDaysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of Days',
                  hintText: 'e.g. 10',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: _isEditing ? 'Update Schedule' : 'Save & Schedule Alarm',
              onPressed: _save,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}
