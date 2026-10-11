import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_cards.dart';
import '../../core/widgets/medical_disclaimer.dart';
import '../../core/widgets/risk_badge.dart';

class SymptomResultScreen extends StatelessWidget {
  final Map<String, dynamic>? result;

  const SymptomResultScreen({
    super.key,
    this.result,
  });

  String get prediction {
    final value =
        result?['prediction'] ??
        result?['predicted_condition'] ??
        result?['condition'] ??
        'Unknown';

    return value.toString();
  }

  double get confidence {
    final value =
        result?['confidence'] ??
        result?['probability'] ??
        0;

    if (value is num) {
      return value
          .toDouble()
          .clamp(0.0, 1.0);
    }

    return double.tryParse(
          value.toString(),
        )?.clamp(0.0, 1.0) ??
        0.0;
  }

  String get riskLevel {
    final value =
        result?['risk_level'] ??
        result?['risk'] ??
        'UNKNOWN';

    return value.toString().toUpperCase();
  }

  List<String> get symptoms {
    final value = result?['symptoms'];

    if (value is List) {
      return value
          .map(
            (item) => item.toString(),
          )
          .toList();
    }

    return [];
  }

  Future<void> _call108(BuildContext context) async {
    final uri = Uri(
      scheme: 'tel',
      path: '108',
    );

    try {
      final canCall = await canLaunchUrl(uri);

      if (canCall) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open the phone dialer.'),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to start the call to 108.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context)
                .textTheme
                .headlineSmall
                ?.color ??
            AppColors.lightTextPrimary;

    final isEmergencyOrHigh =
        riskLevel == 'EMERGENCY' || riskLevel == 'HIGH';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Analysis Result',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding:
              const EdgeInsets.all(
            AppSpacing.lg,
          ),
          children: [
            // ------------------------------------------------
            // Emergency section (EMERGENCY or HIGH risk)
            // ------------------------------------------------

            if (isEmergencyOrHigh) ...[
              EmergencyCard(
                message: riskLevel == 'EMERGENCY'
                    ? 'Your reported symptoms indicate an urgent medical emergency. Please seek emergency medical care immediately.'
                    : 'Your reported symptoms indicate high clinical risk. Immediate professional evaluation is advised.',
                onCallPressed: () => _call108(context),
                onFindCarePressed: () {
                  Navigator.of(context)
                      .pushNamed(
                    AppRoutes.emergency,
                  );
                },
              ),

              const SizedBox(
                height: AppSpacing.lg,
              ),
            ],

            // ------------------------------------------------
            // Main result
            // ------------------------------------------------

            Container(
              padding:
                  const EdgeInsets.all(
                AppSpacing.xl,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .cardTheme
                    .color,
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
                border: Border.all(
                  color:
                      AppColors.lightBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons
                            .check_circle_rounded,
                        color:
                            AppColors.success,
                        size: 20,
                      ),

                      const SizedBox(
                        width: AppSpacing.sm,
                      ),

                      Text(
                        'AI Analysis Complete',
                        style:
                            AppTypography
                                .titleMedium(
                          AppColors.success,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: AppSpacing.lg,
                  ),

                  Text(
                    'Prediction',
                    style:
                        AppTypography
                            .labelSmall(
                      AppColors
                          .lightTextMuted,
                    ),
                  ),

                  const SizedBox(
                    height: 4,
                  ),

                  Text(
                    prediction,
                    style:
                        AppTypography
                            .headlineMedium(
                      textColor,
                    ),
                  ),

                  const SizedBox(
                    height: AppSpacing.lg,
                  ),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Confidence',
                              style:
                                  AppTypography
                                      .labelSmall(
                                AppColors
                                    .lightTextMuted,
                              ),
                            ),

                            const SizedBox(
                              height: 4,
                            ),

                            Text(
                              '${(confidence * 100).toStringAsFixed(2)}%',
                              style:
                                  AppTypography
                                      .titleLarge(
                                textColor,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            'Risk',
                            style:
                                AppTypography
                                    .labelSmall(
                              AppColors
                                  .lightTextMuted,
                            ),
                          ),

                          const SizedBox(
                            height: 4,
                          ),

                          RiskBadge(
                            level: riskLevel,
                            large: true,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 16,
                  ),

                  LinearProgressIndicator(
                    value: confidence,
                    minHeight: 7,
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            // ------------------------------------------------
            // Symptoms
            // ------------------------------------------------

            const SectionHeader(
              title: 'Reported Symptoms',
            ),

            const SizedBox(
              height: AppSpacing.sm,
            ),

            if (symptoms.isEmpty)
              Text(
                'No symptoms available.',
                style:
                    AppTypography.bodyMedium(
                  textColor,
                ),
              )
            else
              Wrap(
                spacing:
                    AppSpacing.sm,
                runSpacing:
                    AppSpacing.sm,
                children: symptoms
                    .map(
                      (symptom) => Chip(
                        label:
                            Text(symptom),
                        backgroundColor:
                            AppColors
                                .primaryLight,
                      ),
                    )
                    .toList(),
              ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            // ------------------------------------------------
            // Recommended next step
            // ------------------------------------------------

            const SectionHeader(
              title: 'Recommended Next Step',
            ),

            AppCard(
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  const Icon(
                    Icons
                        .medical_information_outlined,
                    color:
                        AppColors.primary,
                  ),

                  const SizedBox(
                    width: AppSpacing.md,
                  ),

                  Expanded(
                    child: Text(
                      'Consider consulting a qualified healthcare professional to confirm this AI-assisted screening result. The prediction is not a medical diagnosis.',
                      style:
                          AppTypography
                              .bodyMedium(
                        textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            // ------------------------------------------------
            // Buttons
            // ------------------------------------------------

            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label:
                        'Ask AI Assistant',
                    icon: Icons
                        .support_agent_rounded,
                    onPressed: () {
                      Navigator.of(context)
                          .pushNamed(
                        AppRoutes.chat,
                      );
                    },
                  ),
                ),

                const SizedBox(
                  width: AppSpacing.sm,
                ),

                Expanded(
                  child: PrimaryButton(
                    label:
                        'Generate Report',
                    icon: Icons
                        .description_outlined,
                    onPressed: () {
                      Navigator.of(context)
                          .pushNamed(
                        AppRoutes.reports,
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            const MedicalDisclaimer(),
          ],
        ),
      ),
    );
  }
}