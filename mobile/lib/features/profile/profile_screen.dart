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
import '../../providers/theme_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../core/config/api_config.dart';
import 'package:dio/dio.dart';
import '../history/history_screen.dart';
import '../medications/manage_medications_screen.dart';
import '../reports/reports_screen.dart';
import '../security/security_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Safe to call every time this screen builds — only actually hits the
    // network once per app session (see ProfileProvider.loadIfNeeded).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().loadIfNeeded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.headlineSmall?.color ?? AppColors.lightTextPrimary;
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();

    // Firebase Auth only carries name/email — richer profile fields (phone,
    // DOB, etc.) will come from the FastAPI/SQLite `profiles` table once
    // Phase 3 exists. Fall back to DummyData only for a display name if the
    // Firebase user somehow has none set.
    final activeProfileName = profileProvider.activeProfile?.name;
    final displayName = (activeProfileName != null && activeProfileName.trim().isNotEmpty && activeProfileName != 'Self')
        ? activeProfileName
        : ((authProvider.user?.displayName?.trim().isNotEmpty ?? false)
            ? authProvider.user!.displayName!
            : (profileProvider.profiles.isNotEmpty && profileProvider.profiles.first.name != 'Self'
                ? profileProvider.profiles.first.name
                : DummyData.currentUser.name));
    final email = authProvider.user?.email ?? DummyData.currentUser.email;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_profile'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U', style: AppTypography.headlineMedium(AppColors.primary)),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: AppTypography.headlineSmall(textColor)),
                      const SizedBox(height: 2),
                      Text(email, style: AppTypography.bodySmall(AppColors.lightTextMuted)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit Profile Name',
                  onPressed: () => _openEditProfileDialog(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(
              title: context.tr('family_profiles'),
              actionLabel: context.tr('add'),
              onActionTap: () => _openAddProfileDialog(context),
            ),
            _FamilyProfilesRow(provider: profileProvider, onAddTap: () => _openAddProfileDialog(context)),
            const SizedBox(height: AppSpacing.xl),
            Text(context.tr('health_section'), style: AppTypography.titleLarge(textColor)),
            const SizedBox(height: AppSpacing.sm),
            _ProfileTile(
              icon: Icons.history_rounded,
              label: context.tr('health_history'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen())),
            ),
            _ProfileTile(
              icon: Icons.description_outlined,
              label: context.tr('my_reports'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReportsScreen())),
            ),
            _ProfileTile(
              icon: Icons.medication_outlined,
              label: context.tr('medication_reminders'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManageMedicationsScreen())),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(context.tr('preferences'), style: AppTypography.titleLarge(textColor)),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: Row(
                children: [
                  const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(context.tr('dark_mode'), style: AppTypography.bodyLarge(textColor))),
                  Switch(
                    value: themeProvider.isDarkMode,
                    activeThumbColor: AppColors.primary,
                    onChanged: (_) => themeProvider.toggleTheme(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Consumer<LanguageProvider>(
              builder: (context, langProvider, _) {
                return AppCard(
                  onTap: () => _showLanguagePicker(context, langProvider),
                  child: Row(
                    children: [
                      const Icon(Icons.language_rounded, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: Text(context.tr('language_setting'), style: AppTypography.bodyLarge(textColor))),
                      Text(langProvider.currentLanguage.nativeName, style: AppTypography.bodyMedium(AppColors.lightTextMuted)),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.lightTextMuted),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProfileTile(
              icon: Icons.notifications_outlined,
              label: context.tr('notification_settings'),
              onTap: () {},
            ),
            _ProfileTile(
              icon: Icons.privacy_tip_outlined,
              label: context.tr('privacy_security'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SecurityScreen())),
            ),
            _ProfileTile(
              icon: Icons.help_outline_rounded,
              label: context.tr('help_support'),
              onTap: () {},
            ),
            _ProfileTile(
              icon: Icons.dns_rounded,
              label: 'Server Configuration',
              onTap: () => _openServerConfigDialog(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProfileTile(
              icon: Icons.logout_rounded,
              label: context.tr('logout'),
              color: AppColors.error,
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditProfileDialog(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();

    if (profileProvider.profiles.isEmpty) {
      await profileProvider.load();
    }

    final activeProfileName = profileProvider.activeProfile?.name;
    final currentName = (activeProfileName != null && activeProfileName.trim().isNotEmpty && activeProfileName != 'Self')
        ? activeProfileName
        : ((authProvider.user?.displayName?.trim().isNotEmpty ?? false)
            ? authProvider.user!.displayName!
            : (profileProvider.profiles.isNotEmpty && profileProvider.profiles.first.name != 'Self'
                ? profileProvider.profiles.first.name
                : ''));

    final nameController = TextEditingController(text: currentName);
    bool saving = false;

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.edit_outlined, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Edit Profile'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Update your profile display name below:',
                style: TextStyle(fontSize: 13, color: AppColors.lightTextMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(dialogContext).pop(),
              child: Text(context.tr('cancel')),
            ),
            PrimaryButton(
              label: 'Save Changes',
              isLoading: saving,
              fullWidth: false,
              onPressed: () async {
                final newName = nameController.text.trim();
                if (newName.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid name.')),
                  );
                  return;
                }

                setState(() => saving = true);

                // 1. Update Firebase Auth display name if user is logged in
                try {
                  await authProvider.updateProfileName(newName);
                } catch (_) {}

                // 2. Update backend profile table so reports immediately use the updated name
                final selfProfiles = profileProvider.profiles.where((p) => p.relation == 'Self').toList();
                final targetProfileId = selfProfiles.isNotEmpty
                    ? selfProfiles.first.id
                    : (profileProvider.activeProfileId ?? '0');

                final backendSuccess = await profileProvider.updateProfileName(
                  profileId: targetProfileId,
                  newName: newName,
                );

                await profileProvider.load();

                if (!dialogContext.mounted) return;

                if (backendSuccess) {
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Profile name updated to $newName!')),
                  );
                } else {
                  setState(() => saving = false);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text(profileProvider.errorMessage ?? 'Unable to update profile name.')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddProfileDialog(BuildContext context) async {
    final provider = context.read<ProfileProvider>();
    final nameController = TextEditingController();
    String relation = 'Spouse';
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(context.tr('addFamilyMember')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: context.tr('nameLabel'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: relation,
                decoration: InputDecoration(labelText: context.tr('relationLabel')),
                items: const [
                  DropdownMenuItem(value: 'Spouse', child: Text('Spouse')),
                  DropdownMenuItem(value: 'Parent', child: Text('Parent')),
                  DropdownMenuItem(value: 'Child', child: Text('Child')),
                  DropdownMenuItem(value: 'Sibling', child: Text('Sibling')),
                  DropdownMenuItem(value: 'Grandparent', child: Text('Grandparent')),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (value) => setState(() => relation = value ?? relation),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(dialogContext).pop(),
              child: Text(context.tr('cancel')),
            ),
            PrimaryButton(
              label: context.tr('add'),
              isLoading: saving,
              fullWidth: false,
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;

                setState(() => saving = true);
                final success = await provider.addProfile(name: name, relation: relation);

                if (!dialogContext.mounted) return;

                if (success) {
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Family profile for $name ($relation) created successfully!')),
                  );
                } else {
                  setState(() => saving = false);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text(provider.errorMessage ?? 'Unable to add profile.')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out of MedVision AI?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log Out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  void _showLanguagePicker(BuildContext context, LanguageProvider provider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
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
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: LanguageProvider.supportedLanguages.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, index) {
                    final lang = LanguageProvider.supportedLanguages[index];
                    final isSelected = provider.currentCode == lang.code;

                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      tileColor: isSelected ? AppColors.primary.withValues(alpha: 0.08) : null,
                      leading: Text(lang.flag, style: const TextStyle(fontSize: 22)),
                      title: Text(
                        lang.nativeName,
                        style: AppTypography.bodyLarge(
                          isSelected ? AppColors.primary : AppColors.lightTextPrimary,
                        ).copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                      ),
                      subtitle: Text(lang.englishName, style: AppTypography.bodySmall(AppColors.lightTextMuted)),
                      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                      onTap: () {
                        provider.setLanguage(lang);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openServerConfigDialog(BuildContext context) async {
    final currentUrl = ApiConfig.baseUrl;
    final controller = TextEditingController(text: ApiConfig.overrideUrl ?? currentUrl);
    String? statusMessage;
    bool isTesting = false;
    bool testSuccess = false;

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.dns_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Server Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set the backend URL for MediAssist AI. When deployed online (e.g. Render, Railway, Hugging Face), paste the HTTPS link below to use the app without your laptop.',
                  style: TextStyle(fontSize: 13, color: AppColors.lightTextMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Backend Base URL',
                    hintText: 'https://your-service.onrender.com',
                    prefixIcon: Icon(Icons.link_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                if (statusMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: testSuccess ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: testSuccess ? Colors.green : Colors.red),
                    ),
                    child: Row(
                      children: [
                        Icon(testSuccess ? Icons.check_circle : Icons.error_outline,
                            size: 18, color: testSuccess ? Colors.green : Colors.red),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            statusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: testSuccess ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    OutlinedButton.icon(
                      icon: isTesting
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.network_check_rounded, size: 16),
                      label: const Text('Test Connection', style: TextStyle(fontSize: 12)),
                      onPressed: isTesting
                          ? null
                          : () async {
                              final testUrl = controller.text.trim().replaceAll(RegExp(r'/+$'), '');
                              if (testUrl.isEmpty) {
                                setDialogState(() {
                                  statusMessage = 'Please enter a URL first.';
                                  testSuccess = false;
                                });
                                return;
                              }
                              setDialogState(() {
                                isTesting = true;
                                statusMessage = null;
                              });
                              try {
                                final dio = Dio(BaseOptions(
                                  connectTimeout: const Duration(seconds: 5),
                                  receiveTimeout: const Duration(seconds: 5),
                                ));
                                final resp = await dio.get('$testUrl/health');
                                setDialogState(() {
                                  isTesting = false;
                                  if (resp.statusCode == 200) {
                                    testSuccess = true;
                                    statusMessage = 'Connected! Backend is healthy (200 OK)';
                                  } else {
                                    testSuccess = false;
                                    statusMessage = 'HTTP ${resp.statusCode}: ${resp.statusMessage}';
                                  }
                                });
                              } catch (e) {
                                setDialogState(() {
                                  isTesting = false;
                                  testSuccess = false;
                                  statusMessage = 'Connection failed: $e';
                                });
                              }
                            },
                    ),
                    const Spacer(),
                    TextButton(
                      child: const Text('Reset', style: TextStyle(fontSize: 12)),
                      onPressed: () async {
                        await ApiConfig.setOverrideUrl('');
                        controller.text = ApiConfig.baseUrl;
                        setDialogState(() {
                          statusMessage = 'Reset to default URL: ${ApiConfig.baseUrl}';
                          testSuccess = true;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () async {
                final newUrl = controller.text.trim();
                await ApiConfig.setOverrideUrl(newUrl);
                if (!dialogCtx.mounted) return;
                Navigator.of(dialogCtx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Server URL updated to: ${ApiConfig.baseUrl}')),
                );
              },
              child: const Text('Save URL', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _FamilyProfilesRow extends StatelessWidget {
  final ProfileProvider provider;
  final VoidCallback onAddTap;
  const _FamilyProfilesRow({required this.provider, required this.onAddTap});

  Future<void> _confirmDelete(BuildContext context, FamilyProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Remove ${profile.name}?'),
        content: Text(
          "This permanently deletes ${profile.name}'s entire health history — "
          'symptom checks, image analyses, appointments, medications, and reports. '
          'This can\'t be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await provider.deleteProfile(profile.id);
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Unable to remove profile.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (provider.isLoading && provider.profiles.isEmpty) {
      return const SizedBox(
        height: 96,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.errorMessage != null && provider.profiles.isEmpty) {
      return SizedBox(
        height: 96,
        child: Center(
          child: TextButton.icon(
            onPressed: () => provider.load(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry loading profiles'),
          ),
        ),
      );
    }

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: provider.profiles.length + 1, // +1 for the trailing "Add" tile
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) {
          if (i == provider.profiles.length) {
            return GestureDetector(
              onTap: onAddTap,
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.lightSurfaceAlt,
                    child: Icon(Icons.add_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  Text('Add', style: AppTypography.labelSmall(AppColors.lightTextMuted)),
                ],
              ),
            );
          }

          final p = provider.profiles[i];
          final isActive = provider.activeProfileId == p.id;

          return GestureDetector(
            onTap: () => provider.switchActiveProfile(p.id),
            onLongPress: p.relation == 'Self' ? null : () => _confirmDelete(context, p),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: isActive ? Border.all(color: AppColors.primary, width: 2.5) : null,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.secondary.withOpacity(0.15),
                    child: Text(p.name[0], style: AppTypography.titleMedium(AppColors.secondaryDark)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(p.relation, style: AppTypography.labelSmall(isActive ? AppColors.primary : AppColors.lightTextMuted)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ProfileTile({required this.icon, required this.label, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.lightTextPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: color ?? AppColors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTypography.bodyLarge(textColor))),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lightTextMuted),
          ],
        ),
      ),
    );
  }
}
