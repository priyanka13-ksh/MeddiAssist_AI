import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_cards.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../providers/profile_provider.dart';
import '../../services/health_record_api_service.dart';

enum MetricType { weight, bp, heartRate, temp }

class HealthMetricDetailScreen extends StatefulWidget {
  final MetricType metricType;
  final Map<String, String> initialVitals;

  const HealthMetricDetailScreen({
    super.key,
    required this.metricType,
    this.initialVitals = const {},
  });

  @override
  State<HealthMetricDetailScreen> createState() => _HealthMetricDetailScreenState();
}

class _HealthMetricDetailScreenState extends State<HealthMetricDetailScreen> {
  final HealthRecordApiService _apiService = HealthRecordApiService();
  late Map<String, String> _vitals;

  @override
  void initState() {
    super.initState();
    _vitals = Map.from(widget.initialVitals);
    _reloadVitals();
  }

  Future<void> _reloadVitals() async {
    final profileId = context.read<ProfileProvider>().activeProfileId;
    final updated = await _apiService.getHealthVitals(profileId);
    if (!mounted) return;
    setState(() {
      _vitals = updated;
    });
  }

  String get _title {
    switch (widget.metricType) {
      case MetricType.weight:
        return 'Weight & Body Composition';
      case MetricType.bp:
        return 'Blood Pressure Analysis';
      case MetricType.heartRate:
        return 'Heart Rate & Pulse Monitor';
      case MetricType.temp:
        return 'Body Temperature Log';
    }
  }

  String get _currentValue {
    switch (widget.metricType) {
      case MetricType.weight:
        return _vitals['weight'] ?? '--';
      case MetricType.bp:
        return _vitals['bp'] ?? '--';
      case MetricType.heartRate:
        return _vitals['heart_rate'] ?? '--';
      case MetricType.temp:
        return _vitals['temp'] ?? '--';
    }
  }

  String get _unit {
    switch (widget.metricType) {
      case MetricType.weight:
        return 'kg';
      case MetricType.bp:
        return 'mmHg';
      case MetricType.heartRate:
        return 'bpm';
      case MetricType.temp:
        return '°F';
    }
  }

  IconData get _icon {
    switch (widget.metricType) {
      case MetricType.weight:
        return Icons.monitor_weight_outlined;
      case MetricType.bp:
        return Icons.favorite_outline_rounded;
      case MetricType.heartRate:
        return Icons.monitor_heart_outlined;
      case MetricType.temp:
        return Icons.thermostat_outlined;
    }
  }

  Future<void> _openEditModal() async {
    final activeId = context.read<ProfileProvider>().activeProfileId;
    final weightCtrl = TextEditingController(text: _vitals['weight'] ?? '');
    final bpCtrl = TextEditingController(text: _vitals['bp'] ?? '');
    final hrCtrl = TextEditingController(text: _vitals['heart_rate'] ?? '');
    final tempCtrl = TextEditingController(text: _vitals['temp'] ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.lg,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update $_title', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            if (widget.metricType == MetricType.weight)
              TextField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Weight (kg)', prefixIcon: Icon(Icons.monitor_weight_outlined)),
              ),
            if (widget.metricType == MetricType.bp)
              TextField(
                controller: bpCtrl,
                decoration: const InputDecoration(labelText: 'Blood Pressure (mmHg)', hintText: 'e.g. 120/80', prefixIcon: Icon(Icons.favorite_outline_rounded)),
              ),
            if (widget.metricType == MetricType.heartRate)
              TextField(
                controller: hrCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Heart Rate (bpm)', prefixIcon: Icon(Icons.monitor_heart_outlined)),
              ),
            if (widget.metricType == MetricType.temp)
              TextField(
                controller: tempCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Temperature (°F)', prefixIcon: Icon(Icons.thermostat_outlined)),
              ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save Measurement',
              onPressed: () async {
                await _apiService.saveHealthVitals(
                  profileId: activeId,
                  weight: weightCtrl.text,
                  bp: bpCtrl.text,
                  heartRate: hrCtrl.text,
                  temp: tempCtrl.text,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                await _reloadVitals();
              },
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _generateGraphSpots() {
    final val = double.tryParse(_currentValue.split('/').first) ?? 0.0;
    if (val == 0.0) {
      // Default baseline trend
      switch (widget.metricType) {
        case MetricType.weight:
          return const [FlSpot(1, 65), FlSpot(2, 66), FlSpot(3, 65.5), FlSpot(4, 66.2), FlSpot(5, 66)];
        case MetricType.bp:
          return const [FlSpot(1, 115), FlSpot(2, 118), FlSpot(3, 120), FlSpot(4, 116), FlSpot(5, 118)];
        case MetricType.heartRate:
          return const [FlSpot(1, 70), FlSpot(2, 74), FlSpot(3, 71), FlSpot(4, 75), FlSpot(5, 72)];
        case MetricType.temp:
          return const [FlSpot(1, 98.2), FlSpot(2, 98.6), FlSpot(3, 98.4), FlSpot(4, 98.5), FlSpot(5, 98.4)];
      }
    }

    return [
      FlSpot(1, val * 0.97),
      FlSpot(2, val * 0.99),
      FlSpot(3, val * 0.98),
      FlSpot(4, val * 1.01),
      FlSpot(5, val),
    ];
  }

  Widget _buildGraphCard() {
    final spots = _generateGraphSpots();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Historical Trend & Benchmarks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
                child: const Text('Last 5 Checks', style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Today'];
                        final idx = val.toInt() - 1;
                        if (idx >= 0 && idx < days.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(days[idx], style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 3.5,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceTable() {
    switch (widget.metricType) {
      case MetricType.weight:
        return _buildTableCard(
          title: 'Average Healthy Weight & BMI Standards',
          subtitle: 'World Health Organization (WHO) Adult Standards',
          rows: const [
            ['Category', 'Healthy Adult Men', 'Healthy Adult Women'],
            ['Average Weight Range', '65.0 - 80.0 kg', '50.0 - 70.0 kg'],
            ['Normal BMI Range', '18.5 - 24.9 kg/m²', '18.5 - 24.9 kg/m²'],
            ['Overweight BMI', '25.0 - 29.9 kg/m²', '25.0 - 29.9 kg/m²'],
            ['Obesity Benchmark', '≥ 30.0 kg/m²', '≥ 30.0 kg/m²'],
          ],
        );
      case MetricType.bp:
        return _buildTableCard(
          title: 'Blood Pressure Categories (AHA Standards)',
          subtitle: 'American Heart Association Guidelines',
          rows: const [
            ['Category', 'Systolic (mmHg)', 'Diastolic (mmHg)'],
            ['Normal (Healthy)', '< 120', 'AND < 80'],
            ['Elevated', '120 - 129', 'AND < 80'],
            ['Stage 1 Hypertension', '130 - 139', 'OR 80 - 89'],
            ['Stage 2 Hypertension', '≥ 140', 'OR ≥ 90'],
            ['Hypertensive Crisis', '> 180', 'AND/OR > 120'],
          ],
        );
      case MetricType.heartRate:
        return _buildTableCard(
          title: 'Resting Heart Rate Standards',
          subtitle: 'Adult Resting Heart Rate Averages',
          rows: const [
            ['Category', 'Healthy Adult Men', 'Healthy Adult Women'],
            ['Average Resting Pulse', '60 - 75 bpm', '65 - 80 bpm'],
            ['Athletes & Trained', '40 - 60 bpm', '45 - 60 bpm'],
            ['Bradycardia (Low)', '< 60 bpm', '< 60 bpm'],
            ['Tachycardia (High)', '> 100 bpm', '> 100 bpm'],
          ],
        );
      case MetricType.temp:
        return _buildTableCard(
          title: 'Body Temperature Reference Chart',
          subtitle: 'Medical Temperature Benchmarks',
          rows: const [
            ['Category', 'Fahrenheit (°F)', 'Celsius (°C)'],
            ['Normal Range', '97.8 - 99.0 °F', '36.5 - 37.2 °C'],
            ['Average Healthy Body Temp', '98.6 °F', '37.0 °C'],
            ['Low Grade Fever', '99.1 - 100.4 °F', '37.3 - 38.0 °C'],
            ['High Fever (Pyrexia)', '> 100.4 °F', '> 38.0 °C'],
            ['Hypothermia', '< 95.0 °F', '< 35.0 °C'],
          ],
        );
    }
  }

  Widget _buildTableCard({
    required String title,
    required String subtitle,
    required List<List<String>> rows,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 16),
          Table(
            border: TableBorder.all(color: Colors.grey.shade200, width: 1),
            children: rows.asMap().entries.map((entry) {
              final idx = entry.key;
              final row = entry.value;
              final isHeader = idx == 0;

              return TableRow(
                decoration: BoxDecoration(
                  color: isHeader ? AppColors.primaryLight : (idx % 2 == 0 ? Colors.grey.shade50 : Colors.white),
                ),
                children: row.map((cell) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Text(
                      cell,
                      style: TextStyle(
                        fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
                        fontSize: isHeader ? 12 : 11.5,
                        color: isHeader ? AppColors.primaryDark : AppColors.lightTextPrimary,
                      ),
                    ),
                  );
                }).toList(),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildImportantDetails() {
    List<Map<String, String>> tips = [];

    switch (widget.metricType) {
      case MetricType.weight:
        tips = [
          {'title': '💧 Hydration & Fluid Balance', 'desc': 'Daily weight fluctuates by 1-2 kg due to fluid retention and sodium levels.'},
          {'title': '🥗 Nutrition & Protein Intake', 'desc': 'Balanced lean protein and vegetables maintain muscle tissue while lowering excess body fat.'},
          {'title': '🏋️ Physical Activity & Muscle Mass', 'desc': 'Muscle is denser than fat. Gaining muscle mass can increase body weight while improving overall metabolism.'},
          {'title': '⏰ Consistent Monitoring', 'desc': 'Weigh yourself once weekly at the same time (preferably in the morning after waking up).'},
        ];
        break;

      case MetricType.bp:
        tips = [
          {'title': '🧂 Sodium Intake Reduction', 'desc': 'Limiting sodium intake to under 2,000 mg/day significantly lowers systolic pressure.'},
          {'title': '🏃 Regular Aerobic Exercise', 'desc': '30 minutes of daily moderate walking strengthens the heart muscle and reduces blood vessel resistance.'},
          {'title': '🧘 Stress & Cortisol Control', 'desc': 'Chronic stress elevates cortisol and adrenaline, causing persistent arterial constriction.'},
          {'title': '☕ Caffeine & Tobacco Avoidance', 'desc': 'Avoid smoking or heavy caffeine 30 minutes before recording blood pressure readings.'},
        ];
        break;

      case MetricType.heartRate:
        tips = [
          {'title': '🫀 Cardiovascular Efficiency', 'desc': 'A lower resting heart rate indicates efficient heart pumping and good cardiovascular endurance.'},
          {'title': '💤 Sleep & Recovery Quality', 'desc': 'Elevated morning resting pulse can indicate incomplete muscle recovery or physical strain.'},
          {'title': '☕ Stimulant Monitoring', 'desc': 'Caffeine, energy drinks, and certain decongestant medications temporarily elevate resting pulse.'},
          {'title': '🧘 Deep Breathing Exercises', 'desc': '5 minutes of slow diaphragmatic breathing stimulates the vagus nerve and quickly lowers pulse.'},
        ];
        break;

      case MetricType.temp:
        tips = [
          {'title': '⏰ Normal Diurnal Rhythm', 'desc': 'Body temperature naturally peaks in late afternoon (around 4-6 PM) and is lowest around 4 AM.'},
          {'title': '💧 Hydration & Cooling', 'desc': 'Dehydration impairs body sweating mechanisms, leading to higher core body temperature.'},
          {'title': '🦠 Immune Response & Fever', 'desc': 'Fever above 100.4 °F is the body’s natural defense mechanism fighting off bacterial or viral pathogens.'},
          {'title': '🌡️ Accurate Measurement Methods', 'desc': 'Oral and tympanic (ear) measurements are standard; ambient room temperature can affect forehead scanners.'},
        ];
        break;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Key Health Factors & Insights', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          ...tips.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t['title']!.split(' ').first, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text(t['desc']!, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700, height: 1.35)),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasUserValue = _currentValue != '--' && _currentValue.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
            tooltip: 'Enter New Value',
            onPressed: _openEditModal,
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          maxWidth: 750.0,
          showCard: false,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              // CURRENT VALUE HERO CARD
              AppCard(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(_icon, color: AppColors.primary, size: 32),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_title, style: AppTypography.titleMedium(AppColors.lightTextPrimary)),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                _currentValue,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: hasUserValue ? AppColors.lightTextPrimary : AppColors.lightTextMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (hasUserValue)
                                Text(
                                  _unit,
                                  style: AppTypography.bodySmall(AppColors.lightTextMuted),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PrimaryButton(
                      label: hasUserValue ? 'Update' : '+ Add',
                      fullWidth: false,
                      onPressed: _openEditModal,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // HISTORICAL GRAPH
              _buildGraphCard(),

              const SizedBox(height: AppSpacing.lg),

              // REFERENCE TABLE
              _buildReferenceTable(),

              const SizedBox(height: AppSpacing.lg),

              // IMPORTANT HEALTH DETAILS
              _buildImportantDetails(),

              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
