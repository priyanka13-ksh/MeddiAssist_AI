import 'dart:typed_data';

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
import '../../services/image_api_service.dart';

class ImageResultScreen
    extends StatelessWidget {
  final Map<String, dynamic>? result;

  const ImageResultScreen({
    super.key,
    this.result,
  });

  // ----------------------------------------------------------
  // PREDICTION
  // ----------------------------------------------------------

  String _prediction() {
    final value =
        result?['prediction'];

    if (value == null ||
        value.toString().trim().isEmpty) {
      return 'Analysis unavailable';
    }

    final prediction =
        value.toString();

    switch (
        prediction.toLowerCase()) {
      case 'pneumonia':
        return 'Possible Pneumonia Pattern';

      case 'normal':
        return 'Normal Pattern';

      default:
        return prediction;
    }
  }

  // ----------------------------------------------------------
  // CONFIDENCE
  // ----------------------------------------------------------

  double _confidence() {
    final value =
        result?['confidence'];

    if (value == null) {
      return 0;
    }

    if (value is num) {
      final number =
          value.toDouble();

      if (number <= 1) {
        return number * 100;
      }

      return number;
    }

    return double.tryParse(
          value.toString(),
        ) ??
        0;
  }

  // ----------------------------------------------------------
  // RISK
  // ----------------------------------------------------------

  String _riskLevel() {
    final value =
        result?['risk_level'] ??
            result?['risk'];

    if (value == null ||
        value.toString().trim().isEmpty) {
      return 'UNKNOWN';
    }

    return value
        .toString()
        .toUpperCase();
  }

  // ----------------------------------------------------------
  // ORIGINAL IMAGE URL
  // ----------------------------------------------------------

  String? _imageUrl() {
    final value =
        result?['image_url'];

    if (value == null) {
      return null;
    }

    final url =
        value.toString().trim();

    if (url.isEmpty ||
        url == 'null') {
      return null;
    }

    return url;
  }

  // ----------------------------------------------------------
  // HEATMAP URL
  // ----------------------------------------------------------

  String? _heatmapUrl() {
    final value =
        result?['heatmap_url'];

    if (value == null) {
      return null;
    }

    final url =
        value.toString().trim();

    if (url.isEmpty ||
        url == 'null') {
      return null;
    }

    return url;
  }

  // ----------------------------------------------------------
  // CALL 108 HELPER
  // ----------------------------------------------------------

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

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(
    BuildContext context,
  ) {
    final prediction =
        _prediction();

    final confidence =
        _confidence();

    final riskLevel =
        _riskLevel();

    final isHighRisk =
        riskLevel == 'HIGH' || riskLevel == 'EMERGENCY';

    final imageUrl =
        _imageUrl();

    final heatmapUrl =
        _heatmapUrl();

    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Analysis Result',
        ),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(
            AppSpacing.lg,
          ),
          children: [
            // ------------------------------------------------
            // EMERGENCY CARD (ON HIGH / EMERGENCY RISK)
            // ------------------------------------------------

            if (isHighRisk) ...[
              EmergencyCard(
                message:
                    'High risk pattern detected. If experiencing acute chest pain, shortness of breath, or distress, seek immediate emergency medical attention.',
                onCallPressed: () => _call108(context),
                onFindCarePressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.emergency);
                },
              ),
              const SizedBox(
                height: AppSpacing.lg,
              ),
            ],

            // ------------------------------------------------
            // COMPLETE
            // ------------------------------------------------

            Row(
              children: [
                const Icon(
                  Icons
                      .check_circle_rounded,
                  color:
                      AppColors.success,
                  size: 22,
                ),

                const SizedBox(
                  width: AppSpacing.sm,
                ),

                Text(
                  'AI Analysis Complete',
                  style:
                      AppTypography.titleMedium(
                    AppColors.success,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            // ------------------------------------------------
            // RESULT CARD
            // ------------------------------------------------

            AppCard(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    'Prediction',
                    style:
                        AppTypography.labelMedium(
                      AppColors
                          .lightTextMuted,
                    ),
                  ),

                  const SizedBox(
                    height: AppSpacing.xs,
                  ),

                  Text(
                    prediction,
                    style:
                        AppTypography.headlineSmall(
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
                                      .labelMedium(
                                AppColors
                                    .lightTextMuted,
                              ),
                            ),

                            const SizedBox(
                              height: 4,
                            ),

                            Text(
                              '${confidence.toStringAsFixed(0)}%',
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
                                    .labelMedium(
                              AppColors
                                  .lightTextMuted,
                            ),
                          ),

                          const SizedBox(
                            height: 6,
                          ),

                          RiskBadge(
                            level:
                                riskLevel,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: AppSpacing.md,
                  ),

                  ClipRRect(
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                    child:
                        LinearProgressIndicator(
                      value:
                          (confidence /
                                  100)
                              .clamp(
                        0.0,
                        1.0,
                      ),
                      minHeight: 7,
                      backgroundColor:
                          AppColors
                              .lightBorder,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: AppSpacing.lg,
            ),

            // ------------------------------------------------
            // IMAGE ANALYSIS
            // ------------------------------------------------

            Text(
              'Image Analysis',
              style:
                  AppTypography.titleLarge(
                textColor,
              ),
            ),

            const SizedBox(
              height: AppSpacing.md,
            ),

            Row(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Expanded(
                  child: _ImagePanel(
                    title:
                        'Original Image',
                    icon: Icons
                        .image_outlined,
                    imageUrl:
                        imageUrl,
                    emptyMessage:
                        'Original image unavailable',
                  ),
                ),

                const SizedBox(
                  width:
                      AppSpacing.md,
                ),

                Expanded(
                  child: _ImagePanel(
                    title:
                        'Grad-CAM Heatmap',
                    icon: Icons
                        .local_fire_department_outlined,
                    imageUrl:
                        heatmapUrl,
                    emptyMessage:
                        'Grad-CAM will appear here',
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: AppSpacing.md,
            ),

            // ------------------------------------------------
            // EXPLANATION
            // ------------------------------------------------

            Container(
              padding:
                  const EdgeInsets.all(
                AppSpacing.md,
              ),
              decoration:
                  BoxDecoration(
                color:
                    AppColors
                        .primaryLight,
                borderRadius:
                    BorderRadius
                        .circular(
                  12,
                ),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  const Icon(
                    Icons
                        .info_outline_rounded,
                    color:
                        AppColors.primary,
                    size: 20,
                  ),

                  const SizedBox(
                    width:
                        AppSpacing.sm,
                  ),

                  Expanded(
                    child: Text(
                      heatmapUrl == null
                          ? 'The AI prediction is based on the uploaded chest X-ray. Grad-CAM explainability will appear here after the explainability module is enabled.'
                          : 'Highlighted regions show areas that influenced the AI model prediction. They do not prove that disease is present.',
                      style:
                          AppTypography
                              .bodySmall(
                        AppColors
                            .primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height:
                  AppSpacing.xl,
            ),

            // ------------------------------------------------
            // NEXT STEP
            // ------------------------------------------------

            Text(
              'Recommended Next Step',
              style:
                  AppTypography.titleLarge(
                textColor,
              ),
            ),

            const SizedBox(
              height:
                  AppSpacing.md,
            ),

            AppCard(
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  const Icon(
                    Icons
                        .medical_services_outlined,
                    color:
                        AppColors.primary,
                    size: 24,
                  ),

                  const SizedBox(
                    width:
                        AppSpacing.md,
                  ),

                  Expanded(
                    child: Text(
                      'Share this result with a radiologist or qualified healthcare professional for a confirmed clinical diagnosis.',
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
              height:
                  AppSpacing.md,
            ),

            // ------------------------------------------------
            // BUTTONS
            // ------------------------------------------------

            Row(
              children: [
                Expanded(
                  child:
                      SecondaryButton(
                    label:
                        'Ask AI Assistant',
                    icon: Icons
                        .support_agent_rounded,
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pushNamed(
                        AppRoutes.chat,
                      );
                    },
                  ),
                ),

                const SizedBox(
                  width:
                      AppSpacing.sm,
                ),

                Expanded(
                  child:
                      PrimaryButton(
                    label:
                        'Generate Report',
                    icon: Icons
                        .description_outlined,
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pushNamed(
                        AppRoutes.reports,
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(
              height:
                  AppSpacing.xl,
            ),

            const MedicalDisclaimer(),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// IMAGE PANEL
// ============================================================

class _ImagePanel
    extends StatelessWidget {
  final String title;

  final IconData icon;

  final String? imageUrl;

  final String emptyMessage;

  const _ImagePanel({
    required this.title,
    required this.icon,
    required this.imageUrl,
    required this.emptyMessage,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style:
              AppTypography.labelLarge(
            AppColors
                .lightTextMuted,
          ),
        ),

        const SizedBox(
          height: AppSpacing.sm,
        ),

        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(
              12,
            ),
            child: imageUrl != null
                ? _ProtectedImage(
                    imageUrl:
                        imageUrl!,
                    fallbackIcon:
                        icon,
                  )
                : _EmptyImage(
                    icon: icon,
                    message:
                        emptyMessage,
                  ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PROTECTED IMAGE
// ============================================================

class _ProtectedImage
    extends StatefulWidget {
  final String imageUrl;

  final IconData fallbackIcon;

  const _ProtectedImage({
    required this.imageUrl,
    required this.fallbackIcon,
  });

  @override
  State<_ProtectedImage>
      createState() =>
          _ProtectedImageState();
}

class _ProtectedImageState
    extends State<_ProtectedImage> {
  late Future<Uint8List>
      _imageFuture;

  final ImageApiService
      _apiService =
      ImageApiService();

  @override
  void initState() {
    super.initState();

    _imageFuture =
        _apiService.loadProtectedImage(
      widget.imageUrl,
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return FutureBuilder<
        Uint8List>(
      future: _imageFuture,

      builder: (
        context,
        snapshot,
      ) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError ||
            !snapshot.hasData) {
          return _EmptyImage(
            icon:
                widget.fallbackIcon,
            message:
                'Unable to load image',
          );
        }

        return Image.memory(
          snapshot.data!,
          fit: BoxFit.cover,
          errorBuilder:
              (
            context,
            error,
            stackTrace,
          ) {
            return _EmptyImage(
              icon:
                  widget.fallbackIcon,
              message:
                  'Unable to display image',
            );
          },
        );
      },
    );
  }
}

// ============================================================
// EMPTY IMAGE
// ============================================================

class _EmptyImage
    extends StatelessWidget {
  final IconData icon;

  final String message;

  const _EmptyImage({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      width: double.infinity,
      height: double.infinity,

      decoration:
          BoxDecoration(
        color:
            AppColors
                .lightSurfaceAlt,
        border: Border.all(
          color:
              AppColors.lightBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),

      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 38,
            color:
                AppColors
                    .lightTextMuted,
          ),

          const SizedBox(
            height:
                AppSpacing.sm,
          ),

          Padding(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 12,
            ),
            child: Text(
              message,
              textAlign:
                  TextAlign.center,
              style:
                  AppTypography
                      .bodySmall(
                AppColors
                    .lightTextMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}