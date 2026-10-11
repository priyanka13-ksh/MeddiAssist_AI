import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_buttons.dart';
import 'app_logo.dart';

/// First-Time Guided User Tour modal explaining how to use MedVision AI.
class GuidedTourDialog extends StatefulWidget {
  const GuidedTourDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const GuidedTourDialog(),
    );
  }

  @override
  State<GuidedTourDialog> createState() => _GuidedTourDialogState();
}

class _GuidedTourDialogState extends State<GuidedTourDialog> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_TourSlideData> _slides = const [
    _TourSlideData(
      icon: Icons.checklist_rtl_rounded,
      title: 'AI Symptom Checker',
      description: 'Select your symptoms, duration, and severity. Our AI model analyzes probabilities and calculates your risk level instantly.',
      bannerPath: 'assets/images/ai_doctor_banner.png',
    ),
    _TourSlideData(
      icon: Icons.image_search_rounded,
      title: 'Medical Image & X-Ray AI',
      description: 'Upload chest X-ray scans to receive diagnostic classification along with Grad-CAM heatmaps highlighting affected areas.',
      bannerPath: 'assets/images/xray_analysis_banner.png',
    ),
    _TourSlideData(
      icon: Icons.healing_rounded,
      title: 'Skin Lesion Screening',
      description: 'Snap or upload a photo of skin anomalies for automated AI dermatological screening insights.',
      bannerPath: 'assets/images/skin_screening_banner.png',
    ),
    _TourSlideData(
      icon: Icons.support_agent_rounded,
      title: '24/7 AI Health Assistant',
      description: 'Chat anytime with Gemini AI for instant medical explanations, appointment reminders, and health guidance.',
      bannerPath: 'assets/images/ai_doctor_banner.png',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previous() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      AppLogo(size: 32.0, animate: false),
                      SizedBox(width: 8),
                      Text('MedVision Tour', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemCount: _slides.length,
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            slide.bannerPath,
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 170,
                              color: AppColors.primaryLight,
                              child: Icon(slide.icon, size: 64, color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(slide.title, style: AppTypography.titleLarge(AppColors.lightTextPrimary), textAlign: TextAlign.center),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          slide.description,
                          style: AppTypography.bodyMedium(AppColors.lightTextSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? AppColors.primary : AppColors.lightBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  if (_currentPage > 0)
                    Expanded(
                      child: SecondaryButton(
                        label: 'Previous',
                        onPressed: _previous,
                      ),
                    ),
                  if (_currentPage > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      label: _currentPage == _slides.length - 1 ? 'Get Started' : 'Next',
                      onPressed: _next,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TourSlideData {
  final IconData icon;
  final String title;
  final String description;
  final String bannerPath;

  const _TourSlideData({
    required this.icon,
    required this.title,
    required this.description,
    required this.bannerPath,
  });
}
