import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class KitchenProfileScreen extends StatelessWidget {
  const KitchenProfileScreen({super.key});

  static const List<String> _dietOptions = [
    'Vegetarian',
    'Under 30 min',
    'Dairy-Free',
    'Gluten-Free',
    'One-Pot Meals',
  ];

  String _dietLabel(AppLocalizations loc, String key) {
    switch (key) {
      case 'Vegetarian':
        return loc.t('vegetarian');
      case 'Under 30 min':
        return loc.t('under_30');
      case 'Dairy-Free':
        return loc.t('dairy_free');
      case 'Gluten-Free':
        return loc.t('gluten_free');
      default:
        return loc.t('one_pot');
    }
  }

  void _showEditProfileSheet(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
  ) {
    final nameCtrl = TextEditingController(text: provider.profile.name);
    final userCtrl = TextEditingController(text: provider.profile.username);
    String? avatarPath = provider.profile.avatarPath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LarderColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.viewInsetsOf(ctx).bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: LarderColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(loc.t('kitchen_profile'), style: LarderTheme.serif(size: 22)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        LarderAvatar(
                          name: nameCtrl.text,
                          avatarPath: avatarPath,
                          radius: 26,
                          onTap: () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 600,
                            );
                            if (picked != null) {
                              setModalState(() => avatarPath = picked.path);
                            }
                          },
                        ),
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 600,
                            );
                            if (picked != null) {
                              setModalState(() => avatarPath = picked.path);
                            }
                          },
                          child: Text(
                            loc.t('change_photo'),
                            style: LarderTheme.sans(
                              weight: FontWeight.w700,
                              color: LarderColors.terracotta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(labelText: loc.t('your_name')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: userCtrl,
                      decoration: InputDecoration(labelText: loc.t('username')),
                    ),
                    const SizedBox(height: 18),
                    LarderPrimaryButton(
                      label: loc.t('edit'),
                      trailingIcon: Icons.check_rounded,
                      onPressed: () async {
                        await provider.updateProfile(
                          provider.profile.copyWith(
                            name: nameCtrl.text.trim().isEmpty
                                ? provider.profile.name
                                : nameCtrl.text.trim(),
                            username: userCtrl.text.trim().isEmpty
                                ? provider.profile.username
                                : userCtrl.text.trim(),
                            avatarPath: avatarPath,
                          ),
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final p = provider.profile;
    final twoCol = Responsive.isTwoColumn(context);
    final compact = Responsive.isCompactPhone(context);
    final displayName = p.name.trim().isEmpty ? 'Chef' : p.name;
    final displayHandle = p.username.trim().isEmpty ? '@kitchen' : p.username;

    final profileCard = LarderFadeSlide(
      delayMs: 30,
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 18),
        decoration: BoxDecoration(
          color: LarderColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LarderColors.border),
        ),
        child: Row(
          children: [
            LarderAvatar(
              name: displayName,
              avatarPath: p.avatarPath,
              radius: compact ? 24 : 28,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.serif(
                      size: Responsive.scaleFont(context, 20, tabletSize: 22),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$displayHandle · ${p.comfortLevel} Cook',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 12,
                      color: LarderColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${provider.savedRecipeIds.length} ${loc.t('tab_saved').toLowerCase()} · ${provider.cookbooks.length} ${loc.t('cookbooks').toLowerCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 12,
                      weight: FontWeight.w600,
                      color: LarderColors.sageDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 108),
              child: LarderPressScale(
                onTap: () => _showEditProfileSheet(context, provider, loc),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: LarderColors.background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: LarderColors.border),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      loc.t('edit'),
                      maxLines: 1,
                      style: LarderTheme.sans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: LarderColors.terracotta,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final dietarySection = LarderFadeSlide(
      delayMs: 90,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.t('dietary_taste_prefs'),
            style: LarderTheme.sans(
              size: Responsive.scaleFont(context, 14, tabletSize: 15),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 9,
            children: _dietOptions.map((option) {
              final selected = p.dietaryPreferences.contains(option);
              return LarderPressScale(
                onTap: () => provider.toggleDietaryPreference(option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? LarderColors.terracotta : LarderColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? LarderColors.terracotta : LarderColors.border,
                    ),
                  ),
                  child: Text(
                    _dietLabel(loc, option),
                    style: LarderTheme.sans(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: selected ? Colors.white : LarderColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );

    final cookModeSection = LarderFadeSlide(
      delayMs: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.t('cook_mode_units'),
            style: LarderTheme.sans(
              size: Responsive.scaleFont(context, 14, tabletSize: 15),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: LarderColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LarderColors.border),
            ),
            child: Column(
              children: [
                _toggleRow(
                  title: loc.t('hands_free_voice'),
                  subtitle: loc.t('hands_free_voice_sub'),
                  value: p.handsFreeVoice,
                  onTap: () => provider.updateProfile(
                    p.copyWith(handsFreeVoice: !p.handsFreeVoice),
                  ),
                ),
                const Divider(),
                _toggleRow(
                  title: loc.t('keep_awake'),
                  subtitle: loc.t('keep_awake_sub'),
                  value: p.keepScreenAwake,
                  onTap: () => provider.updateProfile(
                    p.copyWith(keepScreenAwake: !p.keepScreenAwake),
                  ),
                ),
                const Divider(),
                _toggleRow(
                  title: loc.t('metric_units'),
                  subtitle: loc.t('metric_units_sub'),
                  value: p.metricMeasurements,
                  onTap: () => provider.updateProfile(
                    p.copyWith(metricMeasurements: !p.metricMeasurements),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final actionsSection = LarderFadeSlide(
      delayMs: 210,
      child: Column(
        children: [
          LarderPrimaryButton(
            label: loc.t('create_share_recipe'),
            leadingIcon: Icons.playlist_add_rounded,
            backgroundColor: LarderColors.sage,
            foregroundColor: LarderColors.sageDark,
            onPressed: () => Navigator.of(context).pushNamed('/new-recipe'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () async {
              await provider.signOutAndReset();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
            },
            child: Text(
              loc.t('sign_out'),
              style: LarderTheme.sans(
                size: 13.5,
                weight: FontWeight.w700,
                color: LarderColors.danger,
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // Top Header
              Row(
                children: [
                  LarderCircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      loc.t('kitchen_profile'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LarderTheme.serif(
                        size: Responsive.scaleFont(context, 21, tabletSize: 24),
                      ),
                    ),
                  ),
                  LarderCircleButton(
                    icon: Icons.add_rounded,
                    onTap: () => Navigator.of(context).pushNamed('/new-recipe'),
                  ),
                  const SizedBox(width: 8),
                  LarderCircleButton(
                    icon: Icons.settings_outlined,
                    onTap: () => Navigator.of(context).pushNamed('/settings'),
                  ),
                ],
              ),

              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(top: 20, bottom: 24),
                      child: twoCol
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      profileCard,
                                      const SizedBox(height: 24),
                                      dietarySection,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      cookModeSection,
                                      const SizedBox(height: 24),
                                      actionsSection,
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight - 44,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      profileCard,
                                      const SizedBox(height: 24),
                                      dietarySection,
                                      const SizedBox(height: 24),
                                      cookModeSection,
                                    ],
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 28),
                                    child: actionsSection,
                                  ),
                                ],
                              ),
                            ),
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

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: LarderTheme.sans(
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: LarderTheme.sans(
                      size: 12,
                      color: LarderColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? LarderColors.terracotta : Colors.transparent,
                border: Border.all(
                  color: value ? LarderColors.terracotta : LarderColors.textMuted,
                  width: 1.6,
                ),
              ),
              child: AnimatedScale(
                scale: value ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: const Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
