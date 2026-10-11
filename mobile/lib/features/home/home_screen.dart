import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/dummy_data.dart';
import '../../core/l10n/app_translations.dart';
import '../../core/models/models.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_cards.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_states.dart';
import '../../core/widgets/language_selector.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/risk_badge.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/appointment_api_service.dart';
import '../../services/health_record_api_service.dart';
import '../../services/history_api_service.dart';
import '../../services/medication_api_service.dart';
import '../medications/manage_medications_screen.dart';
import 'health_metric_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MedicationApiService _medicationApiService = MedicationApiService();
  final HistoryApiService _historyApiService = HistoryApiService();
  final AppointmentApiService _appointmentApiService = AppointmentApiService();
  final HealthRecordApiService _healthApiService = HealthRecordApiService();

  late Future<List<Medication>> _medicationsFuture;
  late Future<(SymptomHistoryEntry?, Appointment?)> _dashboardFuture;
  late Future<Map<String, String>> _healthFuture;

  int? get _profileId => int.tryParse(context.read<ProfileProvider>().activeProfileId ?? '');

  @override
  void initState() {
    super.initState();
    _medicationsFuture = _medicationApiService.getMedications(profileId: _profileId);
    _dashboardFuture = _loadDashboard();
    _healthFuture = _healthApiService.getHealthVitals(context.read<ProfileProvider>().activeProfileId);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<ProfileProvider>().loadIfNeeded();
      if (mounted) {
        _reloadMedications();
        _reloadDashboard();
        _reloadHealth();
      }
    });
  }

  void _reloadMedications() {
    setState(() {
      _medicationsFuture = _medicationApiService.getMedications(profileId: _profileId);
    });
  }

  void _reloadDashboard() {
    setState(() {
      _dashboardFuture = _loadDashboard();
    });
  }

  void _reloadHealth() {
    setState(() {
      _healthFuture = _healthApiService.getHealthVitals(context.read<ProfileProvider>().activeProfileId);
    });
  }

  Future<(SymptomHistoryEntry?, Appointment?)> _loadDashboard() async {
    final results = await Future.wait([
      _historyApiService.getSymptomHistory(profileId: _profileId),
      _appointmentApiService.getAppointments(profileId: _profileId),
    ]);

    final symptoms = results[0] as List<SymptomHistoryEntry>;
    final appointments = results[1] as List<Appointment>;

    final recent = symptoms.isEmpty ? null : symptoms.first;

    final now = DateTime.now();
    final upcomingOnly = appointments.where((a) => a.status == 'Upcoming' && a.dateTime.isAfter(now)).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final nextAppointment = upcomingOnly.isEmpty ? null : upcomingOnly.first;

    return (recent, nextAppointment);
  }

  Future<void> _openManageMedications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ManageMedicationsScreen()),
    );
    _reloadMedications();
  }

  Future<void> _openEnterVitalsSheet(Map<String, String> current) async {
    final activeId = context.read<ProfileProvider>().activeProfileId;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EnterVitalsSheet(
        currentVitals: current,
        profileId: activeId,
        onSaved: _reloadHealth,
      ),
    );
  }

  void _openMetricDetail(MetricType type, Map<String, String> current) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HealthMetricDetailScreen(
          metricType: type,
          initialVitals: current,
        ),
      ),
    );
    _reloadHealth();
  }

  String _greeting(BuildContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) return context.tr('greeting_morning');
    if (hour < 17) return context.tr('greeting_afternoon');
    return context.tr('greeting_evening');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final textColor = Theme.of(context).textTheme.headlineMedium?.color ?? AppColors.lightTextPrimary;

    final authUser = context.watch<AuthProvider>().user;
    final displayName = (authUser?.displayName?.trim().isNotEmpty ?? false)
        ? authUser!.displayName!
        : DummyData.currentUser.name;
    final firstName = displayName.split(' ').first;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _reloadMedications();
            _reloadDashboard();
            _reloadHealth();
            await Future.delayed(const Duration(milliseconds: 600));
          },
          child: ResponsiveWrapper(
            maxWidth: 950.0,
            showCard: false,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const AppLogo(size: 44.0, animate: true),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${_greeting(context)}, $firstName', style: AppTypography.headlineMedium(textColor)),
                                const SizedBox(height: 2),
                                Text(context.tr('home_subtitle'), style: AppTypography.bodyMedium(AppColors.lightTextMuted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        const LanguageSelectorWidget(compact: true),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.riskEmergency.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.emergency_share_rounded, color: AppColors.riskEmergency),
                            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.emergency),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                AIAnalysisCard(
                  onCheckSymptoms: () => Navigator.of(context).pushNamed(AppRoutes.symptomFlow),
                  onAnalyzeImage: () => Navigator.of(context).pushNamed(AppRoutes.imageAnalysis),
                ),
                const SizedBox(height: AppSpacing.xxl),
                SectionHeader(title: context.tr('quick_actions')),
                ResponsiveGrid(
                  itemMinWidth: 110.0,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 1.0,
                  children: [
                    _QuickAction(icon: Icons.checklist_rtl_rounded, label: context.tr('action_symptom_check'), onTap: () => Navigator.of(context).pushNamed(AppRoutes.symptomFlow)),
                    _QuickAction(icon: Icons.image_search_rounded, label: context.tr('action_xray'), onTap: () => Navigator.of(context).pushNamed(AppRoutes.imageAnalysis)),
                    _QuickAction(icon: Icons.medication_rounded, label: context.tr('action_medications'), onTap: _openManageMedications),
                    _QuickAction(icon: Icons.calendar_month_rounded, label: context.tr('nav_appointments'), onTap: () => Navigator.of(context).pushNamed(AppRoutes.appointments)),
                    _QuickAction(icon: Icons.healing_rounded, label: context.tr('action_skin'), onTap: () => Navigator.of(context).pushNamed(AppRoutes.skinAnalysis)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(title: loc.recentAnalysis, actionLabel: loc.seeAll, onActionTap: () => Navigator.of(context).pushNamed(AppRoutes.history)),
                FutureBuilder<(SymptomHistoryEntry?, Appointment?)>(
                  future: _dashboardFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingState(itemCount: 1, itemHeight: 72);
                    }

                    if (snapshot.hasError) {
                      return ErrorState(
                        message: snapshot.error.toString().replaceFirst('Exception: ', ''),
                        onRetry: _reloadDashboard,
                      );
                    }

                    final recent = snapshot.data?.$1;

                    if (recent == null) {
                      return EmptyState(
                        icon: Icons.checklist_rtl_rounded,
                        title: 'No analysis yet',
                        message: 'Run a symptom check to see it here.',
                        actionLabel: 'Check Symptoms',
                        onAction: () => Navigator.of(context).pushNamed(AppRoutes.symptomFlow),
                      );
                    }

                    return AppCard(
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.history),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.checklist_rtl_rounded, color: AppColors.primary),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(recent.predictedCondition ?? 'Symptom Assessment', style: AppTypography.titleMedium(textColor)),
                                const SizedBox(height: 2),
                                Text(recent.symptoms.join(', '), style: AppTypography.bodySmall(AppColors.lightTextMuted)),
                              ],
                            ),
                          ),
                          RiskBadge(level: recent.riskLevel),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(title: loc.upcomingAppointment, actionLabel: loc.viewAll, onActionTap: () => Navigator.of(context).pushNamed(AppRoutes.appointments)),
                FutureBuilder<(SymptomHistoryEntry?, Appointment?)>(
                  future: _dashboardFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingState(itemCount: 1, itemHeight: 72);
                    }

                    if (snapshot.hasError) {
                      return const SizedBox.shrink();
                    }

                    final upcoming = snapshot.data?.$2;

                    if (upcoming == null) {
                      return EmptyState(
                        icon: Icons.event_available_outlined,
                        title: 'No upcoming appointments',
                        message: 'Book one with a doctor to see it here.',
                        actionLabel: 'Book Appointment',
                        onAction: () => Navigator.of(context).pushNamed(AppRoutes.appointments),
                      );
                    }

                    return AppCard(
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.appointments),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primaryLight,
                            child: Text(upcoming.doctor.name[0], style: AppTypography.titleMedium(AppColors.primary)),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(upcoming.doctor.name, style: AppTypography.titleMedium(textColor)),
                                const SizedBox(height: 2),
                                Text(upcoming.doctor.specialty, style: AppTypography.bodySmall(AppColors.lightTextMuted)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.lightTextMuted),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                FutureBuilder<Map<String, String>>(
                  future: _healthFuture,
                  builder: (context, snapshot) {
                    final vitals = snapshot.data ?? {};
                    final weight = vitals['weight'] ?? '--';
                    final bp = vitals['bp'] ?? '--';
                    final heartRate = vitals['heart_rate'] ?? '--';
                    final temp = vitals['temp'] ?? '--';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: loc.healthOverview,
                          actionLabel: '+ Enter Vitals',
                          onActionTap: () => _openEnterVitalsSheet(vitals),
                        ),
                        ResponsiveGrid(
                          itemMinWidth: 180.0,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 1.4,
                          children: [
                            HealthMetricCard(
                              label: 'Weight',
                              value: weight,
                              unit: 'kg',
                              icon: Icons.monitor_weight_outlined,
                              onTap: () => _openMetricDetail(MetricType.weight, vitals),
                            ),
                            HealthMetricCard(
                              label: 'Blood Pressure',
                              value: bp,
                              unit: 'mmHg',
                              icon: Icons.favorite_outline_rounded,
                              onTap: () => _openMetricDetail(MetricType.bp, vitals),
                            ),
                            HealthMetricCard(
                              label: 'Heart Rate',
                              value: heartRate,
                              unit: 'bpm',
                              icon: Icons.monitor_heart_outlined,
                              onTap: () => _openMetricDetail(MetricType.heartRate, vitals),
                            ),
                            HealthMetricCard(
                              label: 'Temperature',
                              value: temp,
                              unit: '°F',
                              icon: Icons.thermostat_outlined,
                              onTap: () => _openMetricDetail(MetricType.temp, vitals),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(title: loc.medicationReminder, actionLabel: loc.manage, onActionTap: _openManageMedications),
                FutureBuilder<List<Medication>>(
                  future: _medicationsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingState(itemCount: 2, itemHeight: 64);
                    }

                    if (snapshot.hasError) {
                      return ErrorState(
                        message: snapshot.error.toString().replaceFirst('Exception: ', ''),
                        onRetry: _reloadMedications,
                      );
                    }

                    final medications = snapshot.data ?? [];

                    if (medications.isEmpty) {
                      return EmptyState(
                        icon: Icons.medication_outlined,
                        title: loc.noMedicationsTitle,
                        message: loc.noMedicationsMessage,
                        actionLabel: loc.addMedication,
                        onAction: _openManageMedications,
                      );
                    }

                    return Column(
                      children: medications.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: AppCard(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.medication_outlined, color: AppColors.secondaryDark),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.dose.isEmpty ? m.name : '${m.name} • ${m.dose}', style: AppTypography.titleMedium(textColor)),
                                      const SizedBox(height: 2),
                                      Text(
                                        [m.frequency, m.time, formatMedicationDurationInfo(m)].where((s) => s.isNotEmpty).join(' • '),
                                        style: AppTypography.bodySmall(AppColors.lightTextMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ).toList(),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xxxl),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.chat),
        icon: const Icon(Icons.support_agent_rounded, color: Colors.white),
        label: const Text('AI Chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
        elevation: 6,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _EnterVitalsSheet extends StatefulWidget {
  final Map<String, String> currentVitals;
  final String? profileId;
  final VoidCallback onSaved;

  const _EnterVitalsSheet({
    required this.currentVitals,
    required this.profileId,
    required this.onSaved,
  });

  @override
  State<_EnterVitalsSheet> createState() => _EnterVitalsSheetState();
}

class _EnterVitalsSheetState extends State<_EnterVitalsSheet> {
  late final TextEditingController _weightController;
  late final TextEditingController _bpController;
  late final TextEditingController _heartRateController;
  late final TextEditingController _tempController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: widget.currentVitals['weight'] ?? '');
    _bpController = TextEditingController(text: widget.currentVitals['bp'] ?? '');
    _heartRateController = TextEditingController(text: widget.currentVitals['heart_rate'] ?? '');
    _tempController = TextEditingController(text: widget.currentVitals['temp'] ?? '');
  }

  @override
  void dispose() {
    _weightController.dispose();
    _bpController.dispose();
    _heartRateController.dispose();
    _tempController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await HealthRecordApiService().saveHealthVitals(
        profileId: widget.profileId,
        weight: _weightController.text,
        bp: _bpController.text,
        heartRate: _heartRateController.text,
        temp: _tempController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Health vitals saved successfully!')),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter Health Vitals',
            style: AppTypography.titleLarge(
              Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Enter your personal measurements below. Only user-entered values will be displayed.',
            style: AppTypography.bodySmall(AppColors.lightTextMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Weight (kg)',
              hintText: 'e.g. 68',
              prefixIcon: Icon(Icons.monitor_weight_outlined),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _bpController,
            decoration: const InputDecoration(
              labelText: 'Blood Pressure (mmHg)',
              hintText: 'e.g. 120/80',
              prefixIcon: Icon(Icons.favorite_outline_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _heartRateController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Heart Rate (bpm)',
              hintText: 'e.g. 72',
              prefixIcon: Icon(Icons.monitor_heart_outlined),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _tempController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Temperature (°F)',
              hintText: 'e.g. 98.6',
              prefixIcon: Icon(Icons.thermostat_outlined),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Save Health Vitals',
            onPressed: _save,
            isLoading: _saving,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodySmall?.color ?? AppColors.lightTextMuted;
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppTypography.labelSmall(textColor), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
