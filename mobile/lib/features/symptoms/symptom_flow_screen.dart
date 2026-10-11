import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/all_symptoms_data.dart';
import '../../core/l10n/app_translations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/domain_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/voice_text_field.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/symptom_api_service.dart';

/// Multi-step symptom assessment:
/// Basic info -> Symptoms -> Duration -> Severity ->
/// History -> Review & Analyze.
///
/// [embedded] = true when shown as the "Analysis" bottom-nav tab.
/// [embedded] = false when pushed from a button such as "Check Symptoms".
class SymptomFlowScreen extends StatefulWidget {
  final bool embedded;

  const SymptomFlowScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<SymptomFlowScreen> createState() =>
      _SymptomFlowScreenState();
}

class _SymptomFlowScreenState
    extends State<SymptomFlowScreen> {
  int _step = 0;

  static const int _totalSteps = 6;

  // ------------------------------------------------------------
  // Step 1 - Basic information
  // ------------------------------------------------------------

  String? _gender;

  final TextEditingController _ageController =
      TextEditingController();

  // ------------------------------------------------------------
  // Step 2 - Symptoms
  // ------------------------------------------------------------

  final Set<String> _selectedSymptoms = {};

  // ------------------------------------------------------------
  // Step 3 - Duration
  // ------------------------------------------------------------

  String _duration = '1-3 days';

  // ------------------------------------------------------------
  // Step 4 - Severity
  // ------------------------------------------------------------

  double _severity = 5;

  // ------------------------------------------------------------
  // Step 5 - Medical history
  // ------------------------------------------------------------

  final TextEditingController _historyController =
      TextEditingController();

  // ------------------------------------------------------------
  // API
  // ------------------------------------------------------------

  final SymptomApiService _apiService =
      SymptomApiService();

  bool _analyzing = false;

  // ------------------------------------------------------------
  // Navigation
  // ------------------------------------------------------------

  void _next() {
    if (_step < _totalSteps - 1) {
      setState(() {
        _step++;
      });
    } else {
      _analyze();
    }
  }

  void _back() {
    if (_step == 0) {
      if (!widget.embedded) {
        Navigator.of(context).pop();
      }

      return;
    }

    setState(() {
      _step--;
    });
  }

  // ------------------------------------------------------------
  // REAL SYMPTOM API CALL
  // ------------------------------------------------------------

  Future<void> _analyze() async {
    final int? age = int.tryParse(
      _ageController.text.trim(),
    );

    if (age == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid age.',
          ),
        ),
      );

      return;
    }

    if (age < 0 || age > 120) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter an age between 0 and 120.',
          ),
        ),
      );

      return;
    }

    if (_gender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select your gender.',
          ),
        ),
      );

      return;
    }

    if (_selectedSymptoms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select at least one symptom.',
          ),
        ),
      );

      return;
    }

    setState(() {
      _analyzing = true;
    });

    try {
      final Map<String, dynamic> result =
          await _apiService.analyzeSymptoms(
        age: age,
        gender: _gender!,
        symptoms: _selectedSymptoms.toList(),
        duration: _duration,
        severity: _severity.round(),
        historyNotes:
            _historyController.text.trim(),
        profileId: int.tryParse(
          context.read<ProfileProvider>().activeProfileId ?? '',
        ),
        language: context.read<LanguageProvider>().currentCode,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _analyzing = false;
      });

      Navigator.of(context).pushNamed(
        AppRoutes.symptomResult,
        arguments: result,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _analyzing = false;
      });

      final message = e
          .toString()
          .replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // Validation
  // ------------------------------------------------------------

  bool get _canProceed {
    switch (_step) {
      case 0:
        return _gender != null &&
            _ageController.text.trim().isNotEmpty;

      case 1:
        return _selectedSymptoms.isNotEmpty;

      default:
        return true;
    }
  }

  // ------------------------------------------------------------
  // Dispose
  // ------------------------------------------------------------

  @override
  void dispose() {
    _ageController.dispose();
    _historyController.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary;
    final isWide = ResponsiveBreakpoints.isWide(context);

    final sidebar = _SymptomSidebar(
      currentStep: _step,
      totalSteps: _totalSteps,
      selectedSymptoms: _selectedSymptoms,
      gender: _gender,
      ageText: _ageController.text,
      duration: _duration,
      severity: _severity,
      onStepSelected: (stepIndex) {
        setState(() => _step = stepIndex);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).maybePop();
        }
      },
      onReset: () {
        setState(() {
          _step = 0;
          _selectedSymptoms.clear();
          _gender = null;
          _ageController.clear();
          _duration = '1-3 days';
          _severity = 5;
          _historyController.clear();
        });
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).maybePop();
        }
      },
    );

    final Widget flowContent = Column(
      children: [
        // --------------------------------------------------
        // Progress
        // --------------------------------------------------
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_step + 1) / _totalSteps,
                minHeight: 6,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: AppColors.lightBorder,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (_step > 0)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          onPressed: _back,
                          tooltip: 'Previous Step',
                          visualDensity: VisualDensity.compact,
                        ),
                      Text(
                        '${context.tr('step')} ${_step + 1} ${context.tr('of')} $_totalSteps',
                        style: AppTypography.labelSmall(AppColors.lightTextMuted),
                      ),
                    ],
                  ),
                  if (!isWide)
                    Builder(
                      builder: (ctx) => InkWell(
                        onTap: () => Scaffold.of(ctx).openDrawer(),
                        child: Row(
                          children: [
                            const Icon(Icons.list_alt_rounded, size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Sidebar (${_selectedSymptoms.length})',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // --------------------------------------------------
        // Step content
        // --------------------------------------------------
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/symptom_checker_banner.jpg',
                    height: 130,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _buildStep(textColor),
              ],
            ),
          ),
        ),

        // --------------------------------------------------
        // Bottom button
        // --------------------------------------------------
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: PrimaryButton(
            label: _step == _totalSteps - 1 ? context.tr('analyzeBtn') : context.tr('continueBtn'),
            onPressed: _canProceed ? _next : null,
            isLoading: _analyzing,
            icon: _step == _totalSteps - 1 ? Icons.auto_awesome : null,
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (ctx) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Symptom Sidebar',
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ],
          ),
        ),
        leadingWidth: 56,
        title: Text(context.tr('symptomAnalysisTitle')),
        actions: [
          if (!widget.embedded)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
      drawer: Drawer(child: sidebar),
      body: SafeArea(
        child: isWide
            ? Row(
                children: [
                  sidebar,
                  Expanded(
                    child: ResponsiveWrapper(
                      maxWidth: 800.0,
                      showCard: false,
                      child: flowContent,
                    ),
                  ),
                ],
              )
            : ResponsiveWrapper(
                maxWidth: 700.0,
                showCard: false,
                child: flowContent,
              ),
      ),
    );
  }

  // ------------------------------------------------------------
  // STEP BUILDER
  // ------------------------------------------------------------

  Widget _buildStep(Color textColor) {
    switch (_step) {
      case 0:
        return _StepBasicInfo(
          textColor: textColor,
          ageController: _ageController,
          gender: _gender,
          onGenderChanged: (gender) {
            setState(() {
              _gender = gender;
            });
          },
        );

      case 1:
        return _StepSymptoms(
          textColor: textColor,
          selected: _selectedSymptoms,
          onToggle: (symptom) {
            setState(() {
              if (_selectedSymptoms
                  .contains(symptom)) {
                _selectedSymptoms
                    .remove(symptom);
              } else {
                _selectedSymptoms
                    .add(symptom);
              }
            });
          },
        );

      case 2:
        return _StepDuration(
          textColor: textColor,
          value: _duration,
          onChanged: (value) {
            setState(() {
              _duration = value;
            });
          },
        );

      case 3:
        return _StepSeverity(
          textColor: textColor,
          value: _severity,
          onChanged: (value) {
            setState(() {
              _severity = value;
            });
          },
        );

      case 4:
        return _StepHistory(
          textColor: textColor,
          controller: _historyController,
        );

      default:
        return _StepReview(
          textColor: textColor,
          gender: _gender ?? '-',
          age: _ageController.text,
          symptoms:
              _selectedSymptoms.toList(),
          duration: _duration,
          severity: _severity,
          history:
              _historyController.text,
        );
    }
  }
}

// ============================================================
// STEP 1 - BASIC INFORMATION
// ============================================================

class _StepBasicInfo extends StatelessWidget {
  final Color textColor;
  final TextEditingController ageController;
  final String? gender;
  final ValueChanged<String> onGenderChanged;

  const _StepBasicInfo({
    required this.textColor,
    required this.ageController,
    required this.gender,
    required this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Basic Information',
          style:
              AppTypography.headlineSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xs,
        ),

        Text(
          'This helps the AI model tailor its assessment.',
          style:
              AppTypography.bodyMedium(
            AppColors.lightTextMuted,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xl,
        ),

        TextField(
          controller: ageController,
          keyboardType:
              TextInputType.number,
          decoration:
              const InputDecoration(
            labelText: 'Age',
            prefixIcon:
                Icon(Icons.cake_outlined),
          ),
        ),

        const SizedBox(
          height: AppSpacing.lg,
        ),

        Text(
          'Gender',
          style:
              AppTypography.titleSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.sm,
        ),

        Wrap(
          spacing: AppSpacing.sm,
          children: [
            'Male',
            'Female',
            'Other',
          ]
              .map(
                (genderValue) =>
                    SymptomChip(
                  label: genderValue,
                  selected:
                      gender == genderValue,
                  onTap: () =>
                      onGenderChanged(
                    genderValue,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

// ============================================================
// STEP 2 - SYMPTOMS (ALL 132 SYMPTOMS FROM DATASET)
// ============================================================

class _StepSymptoms extends StatefulWidget {
  final Color textColor;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const _StepSymptoms({
    required this.textColor,
    required this.selected,
    required this.onToggle,
  });

  @override
  State<_StepSymptoms> createState() => _StepSymptomsState();
}

class _StepSymptomsState extends State<_StepSymptoms> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SymptomItem> get _filteredSymptoms {
    return AllSymptomsData.items.where((item) {
      final matchesSearch = _searchQuery.isEmpty ||
          item.label.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.key.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedCategory == 'All') return true;
      if (_selectedCategory == 'Popular') return item.isPopular;
      return item.category == _selectedCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSymptoms;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What symptoms are you experiencing?',
          style: AppTypography.headlineSmall(widget.textColor),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Select all that apply from 130+ clinical symptoms.',
          style: AppTypography.bodyMedium(AppColors.lightTextMuted),
        ),

        const SizedBox(height: AppSpacing.md),

        // Search Input Bar
        TextField(
          controller: _searchController,
          onChanged: (val) => setState(() => _searchQuery = val.trim()),
          decoration: InputDecoration(
            hintText: 'Search 130+ symptoms (e.g. fever, rash, cough)...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Category Filter Chips Bar
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: AllSymptomsData.categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.xs),
            itemBuilder: (context, index) {
              final cat = AllSymptomsData.categories[index];
              final isSelected = _selectedCategory == cat;

              return FilterChip(
                label: Text(cat),
                selected: isSelected,
                selectedColor: AppColors.primary,
                backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                  ),
                ),
                onSelected: (val) {
                  setState(() => _selectedCategory = cat);
                },
              );
            },
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Active Selection Summary Bar
        if (widget.selected.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${widget.selected.length} symptom${widget.selected.length > 1 ? 's' : ''} selected',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    for (var item in widget.selected.toList()) {
                      widget.onToggle(item);
                    }
                  },
                  child: const Text(
                    'Clear All',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: AppSpacing.md),

        // Symptoms Chips Grid/Wrap
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Column(
                children: [
                  const Icon(Icons.search_off_rounded, size: 40, color: AppColors.lightTextMuted),
                  const SizedBox(height: 8),
                  Text(
                    'No symptoms found matching "$_searchQuery"',
                    style: AppTypography.bodyMedium(AppColors.lightTextMuted),
                  ),
                ],
              ),
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: filtered.map((item) {
              final isSelected = widget.selected.contains(item.label) || widget.selected.contains(item.key);

              return SymptomChip(
                label: item.label,
                selected: isSelected,
                onTap: () => widget.onToggle(item.label),
              );
            }).toList(),
          ),
      ],
    );
  }
}

// ============================================================
// STEP 3 - DURATION
// ============================================================

class _StepDuration extends StatelessWidget {
  final Color textColor;
  final String value;
  final ValueChanged<String> onChanged;

  const _StepDuration({
    required this.textColor,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const options = [
      'Less than a day',
      '1-3 days',
      '4-7 days',
      'More than a week',
    ];

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'How long have you had these symptoms?',
          style:
              AppTypography.headlineSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xl,
        ),

        ...options.map(
          (option) => Padding(
            padding:
                const EdgeInsets.only(
              bottom: AppSpacing.sm,
            ),
            child: _RadioTile(
              label: option,
              selected:
                  value == option,
              onTap: () =>
                  onChanged(option),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// STEP 4 - SEVERITY
// ============================================================

class _StepSeverity extends StatelessWidget {
  final Color textColor;
  final double value;
  final ValueChanged<double> onChanged;

  const _StepSeverity({
    required this.textColor,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'How severe is your discomfort?',
          style:
              AppTypography.headlineSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xs,
        ),

        Text(
          '1 = mild, 10 = worst possible',
          style:
              AppTypography.bodyMedium(
            AppColors.lightTextMuted,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xxl,
        ),

        Text(
          value.round().toString(),
          style:
              AppTypography.displayLarge(
            AppColors.primary,
          ),
          textAlign: TextAlign.center,
        ),

        Slider(
          value: value,
          min: 1,
          max: 10,
          divisions: 9,
          activeColor:
              AppColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ============================================================
// STEP 5 - HISTORY
// ============================================================

class _StepHistory extends StatelessWidget {
  final Color textColor;
  final TextEditingController controller;

  const _StepHistory({
    required this.textColor,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Relevant medical history',
          style:
              AppTypography.headlineSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xs,
        ),

        Text(
          'Optional — e.g. existing conditions, allergies, medications.',
          style:
              AppTypography.bodyMedium(
            AppColors.lightTextMuted,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xl,
        ),

        VoiceTextField(
          controller: controller,
          maxLines: 5,
          hintText: 'Type here or tap the mic to speak…',
        ),
      ],
    );
  }
}

// ============================================================
// STEP 6 - REVIEW
// ============================================================

class _StepReview extends StatelessWidget {
  final Color textColor;
  final String gender;
  final String age;
  final List<String> symptoms;
  final String duration;
  final double severity;
  final String history;

  const _StepReview({
    required this.textColor,
    required this.gender,
    required this.age,
    required this.symptoms,
    required this.duration,
    required this.severity,
    required this.history,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Review your information',
          style:
              AppTypography.headlineSmall(
            textColor,
          ),
        ),

        const SizedBox(
          height: AppSpacing.xl,
        ),

        _ReviewRow(
          label: 'Age / Gender',
          value: '$age • $gender',
        ),

        _ReviewRow(
          label: 'Symptoms',
          value: symptoms.isEmpty
              ? '-'
              : symptoms.join(', '),
        ),

        _ReviewRow(
          label: 'Duration',
          value: duration,
        ),

        _ReviewRow(
          label: 'Severity',
          value:
              '${severity.round()} / 10',
        ),

        _ReviewRow(
          label: 'History',
          value:
              history.trim().isEmpty
                  ? 'None provided'
                  : history,
        ),
      ],
    );
  }
}

// ============================================================
// REVIEW ROW
// ============================================================

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style:
                AppTypography.labelSmall(
              AppColors.lightTextMuted,
            ),
          ),

          const SizedBox(height: 2),

          Text(
            value,
            style:
                AppTypography.bodyLarge(
              textColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// RADIO TILE
// ============================================================

class _RadioTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RadioTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurface
              : AppColors.lightSurface,
          borderRadius:
              BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : isDark
                    ? AppColors.darkBorder
                    : AppColors.lightBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons
                      .radio_button_checked_rounded
                  : Icons
                      .radio_button_off_rounded,
              color: selected
                  ? AppColors.primary
                  : AppColors.lightTextMuted,
            ),

            const SizedBox(
              width: AppSpacing.md,
            ),

            Text(
              label,
              style:
                  AppTypography.bodyLarge(
                textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SYMPTOM FLOW SIDEBAR WIDGET
// ============================================================

class _SymptomSidebar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final Set<String> selectedSymptoms;
  final ValueChanged<int> onStepSelected;
  final VoidCallback onReset;
  final String? gender;
  final String ageText;
  final String duration;
  final double severity;

  const _SymptomSidebar({
    required this.currentStep,
    required this.totalSteps,
    required this.selectedSymptoms,
    required this.onStepSelected,
    required this.onReset,
    this.gender,
    required this.ageText,
    required this.duration,
    required this.severity,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const primaryColor = AppColors.primary;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final steps = [
      (title: 'Basic Info', subtitle: gender != null && ageText.isNotEmpty ? '$ageText yrs, $gender' : 'Age & Gender', icon: Icons.person_outline_rounded),
      (title: 'Symptoms', subtitle: selectedSymptoms.isEmpty ? 'None selected' : '${selectedSymptoms.length} selected', icon: Icons.checklist_rtl_rounded),
      (title: 'Duration', subtitle: duration, icon: Icons.schedule_rounded),
      (title: 'Severity', subtitle: 'Level ${severity.round()}/10', icon: Icons.speed_rounded),
      (title: 'Medical History', subtitle: 'Past conditions & notes', icon: Icons.history_edu_rounded),
      (title: 'Review & Analyze', subtitle: 'Confirm & run AI check', icon: Icons.auto_awesome_rounded),
    ];

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sidebar Header
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.08),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.analytics_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Symptom Assessment',
                            style: AppTypography.titleMedium(textColor).copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Step ${currentStep + 1} of $totalSteps',
                            style: AppTypography.labelSmall(AppColors.primary).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Steps list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  child: Text(
                    'ASSESSMENT STEPS',
                    style: AppTypography.labelSmall(AppColors.lightTextMuted).copyWith(
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...List.generate(steps.length, (index) {
                  final s = steps[index];
                  final isCurrent = currentStep == index;
                  final isCompleted = currentStep > index;

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? primaryColor.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      leading: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? primaryColor
                              : (isCompleted
                                  ? AppColors.success.withValues(alpha: 0.15)
                                  : (isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt)),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCompleted ? Icons.check_rounded : s.icon,
                          size: 16,
                          color: isCurrent
                              ? Colors.white
                              : (isCompleted
                                  ? AppColors.success
                                  : AppColors.lightTextMuted),
                        ),
                      ),
                      title: Text(
                        s.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent
                              ? primaryColor
                              : textColor,
                        ),
                      ),
                      subtitle: Text(
                        s.subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: isCurrent ? primaryColor.withValues(alpha: 0.8) : AppColors.lightTextMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: isCompleted
                          ? const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success)
                          : null,
                      onTap: () {
                        if (index <= currentStep) {
                          onStepSelected(index);
                        }
                      },
                    ),
                  );
                }),

                const Divider(height: 24),

                // Selected Symptoms Live Summary Panel
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SELECTED SYMPTOMS',
                        style: AppTypography.labelSmall(AppColors.lightTextMuted).copyWith(
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${selectedSymptoms.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                if (selectedSymptoms.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                    child: Text(
                      'No symptoms selected yet. Select symptoms in Step 2.',
                      style: AppTypography.bodySmall(AppColors.lightTextMuted),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: selectedSymptoms.map((symptom) {
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          labelStyle: const TextStyle(fontSize: 11),
                          label: Text(symptom),
                          backgroundColor: primaryColor.withValues(alpha: 0.12),
                          side: BorderSide.none,
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),

          // Sidebar Footer with Quick Actions
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Reset', style: TextStyle(fontSize: 12)),
                        onPressed: onReset,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.home_outlined, size: 16),
                        label: const Text('Home', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.mainNav, (route) => false);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}