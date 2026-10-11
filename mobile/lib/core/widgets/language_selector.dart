import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/language_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class LanguageSelectorWidget extends StatelessWidget {
  final bool compact;

  const LanguageSelectorWidget({
    super.key,
    this.compact = false,
  });

  void _showLanguageBottomSheet(BuildContext context) {
    final languageProvider = context.read<LanguageProvider>();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.language_rounded, color: AppColors.primary, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      'Select AI Response Language',
                      style: AppTypography.titleMedium(AppColors.lightTextPrimary),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Inputs can be typed in any language. The AI output will be rendered in the selected language below.',
                  style: AppTypography.bodySmall(AppColors.lightTextMuted),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: LanguageProvider.supportedLanguages.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final lang = LanguageProvider.supportedLanguages[index];
                      final isSelected = languageProvider.currentCode == lang.code;

                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        tileColor: isSelected ? AppColors.primary.withValues(alpha: 0.08) : null,
                        leading: Text(
                          lang.flag,
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(
                          lang.nativeName,
                          style: AppTypography.bodyLarge(
                            isSelected ? AppColors.primary : AppColors.lightTextPrimary,
                          ).copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                        ),
                        subtitle: Text(
                          lang.englishName,
                          style: AppTypography.bodySmall(AppColors.lightTextMuted),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                            : null,
                        onTap: () {
                          languageProvider.setLanguage(lang);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    final currentLang = languageProvider.currentLanguage;

    if (compact) {
      return Tooltip(
        message: 'AI Output Language: ${currentLang.englishName}',
        child: InkWell(
          onTap: () => _showLanguageBottomSheet(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  currentLang.nativeName,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: 'Select AI Language (${currentLang.englishName})',
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        onPressed: () => _showLanguageBottomSheet(context),
        icon: const Icon(Icons.language_rounded, size: 18, color: AppColors.primary),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currentLang.nativeName,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down_rounded, color: AppColors.primary, size: 18),
          ],
        ),
      ),
    );
  }
}
