import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showLanguageSheet(
    BuildContext context,
    AppProvider provider,
    AppLocalizations loc,
  ) {
    final isWide = Responsive.isTwoColumn(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: LarderColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isWide ? 680 : double.infinity,
              ),
              child: DraggableScrollableSheet(
                initialChildSize: 0.72,
                minChildSize: 0.45,
                maxChildSize: 0.9,
                expand: false,
                builder: (ctx, scrollController) {
                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: LarderColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              loc.t('app_language'),
                              style: LarderTheme.serif(size: 22),
                            ),
                            Text(
                              '${AppLocalizations.supportedLanguages.length}',
                              style: LarderTheme.mono(
                                size: 12,
                                color: LarderColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: GridView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                          itemCount: AppLocalizations.supportedLanguages.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isWide ? 2 : 1,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 8,
                            mainAxisExtent: 68,
                          ),
                          itemBuilder: (_, index) {
                            final lang = AppLocalizations.supportedLanguages[index];
                            final active = provider.locale.languageCode == lang.code;
                            return LarderPressScale(
                              onTap: () async {
                                await provider.setLanguage(lang.code);
                                if (ctx.mounted) Navigator.of(ctx).pop();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? LarderColors.terracottaSoft
                                      : LarderColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: active
                                        ? LarderColors.terracotta
                                        : LarderColors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lang.nativeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: LarderTheme.sans(
                                              size: 14.5,
                                              weight: FontWeight.w700,
                                              color: active
                                                  ? LarderColors.terracotta
                                                  : LarderColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            lang.englishName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: LarderTheme.sans(
                                              size: 12,
                                              color: LarderColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (active)
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: LarderColors.terracotta,
                                        size: 22,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _launchEmail(BuildContext context, {String subject = 'Larder App'}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'hello@sakiwebdevelopment.in',
      query: 'subject=${Uri.encodeComponent(subject)}',
    );
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('hello@sakiwebdevelopment.in'),
            backgroundColor: LarderColors.terracotta,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('hello@sakiwebdevelopment.in'),
            backgroundColor: LarderColors.terracotta,
          ),
        );
      }
    }
  }

  void _showPrivacyDialog(BuildContext context, AppLocalizations loc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LarderColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(loc.t('privacy_policy'), style: LarderTheme.serif(size: 22)),
        content: Text(
          'Your pantry items, meal plans, cookbooks, and custom recipes are stored privately on your device. Recipe discovery uses public recipe data without selling or sharing your personal kitchen information.',
          style: LarderTheme.sans(
            size: 13.5,
            color: LarderColors.textSecondary,
            height: 1.55,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'OK',
              style: LarderTheme.sans(
                weight: FontWeight.w700,
                color: LarderColors.terracotta,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final activeLang = AppLocalizations.languageForCode(
      provider.locale.languageCode,
    );
    final twoCol = Responsive.isTwoColumn(context);

    final promoBanner = LarderFadeSlide(
      delayMs: 30,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(Responsive.isCompactPhone(context) ? 16 : 20),
        decoration: BoxDecoration(
          color: LarderColors.terracotta,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: LarderColors.terracotta.withValues(alpha: 0.2),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.workspace_premium_outlined,
                  size: 14,
                  color: Colors.white70,
                ),
                const SizedBox(width: 6),
                Text(
                  provider.isPremiumDemo ? 'LARDER+ · DEMO ACTIVE' : 'LARDER+',
                  style: LarderTheme.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: Colors.white70,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              loc.t('get_premium_kitchen'),
              style: LarderTheme.serif(
                size: Responsive.scaleFont(context, 23, tabletSize: 25),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              loc.t('premium_banner_desc'),
              style: LarderTheme.sans(
                size: 13,
                color: Colors.white.withValues(alpha: 0.88),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: LarderPressScale(
                onTap: () => Navigator.of(context).pushNamed('/premium'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    loc.t('upgrade_larder_plus'),
                    style: LarderTheme.sans(
                      size: 13,
                      weight: FontWeight.w700,
                      color: LarderColors.terracotta,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final languageSection = LarderFadeSlide(
      delayMs: 90,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.t('language_localisation'),
            style: LarderTheme.sans(
              size: Responsive.scaleFont(context, 14, tabletSize: 15),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          LarderPressScale(
            onTap: () => _showLanguageSheet(context, provider, loc),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: LarderColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: LarderColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: LarderColors.terracottaSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.translate_rounded,
                      size: 19,
                      color: LarderColors.terracotta,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.t('app_language'),
                          style: LarderTheme.sans(
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          activeLang.nativeName,
                          style: LarderTheme.sans(
                            size: 12,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: LarderColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final supportSection = LarderFadeSlide(
      delayMs: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.t('support_legal'),
            style: LarderTheme.sans(
              size: Responsive.scaleFont(context, 14, tabletSize: 15),
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: LarderColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LarderColors.border),
            ),
            child: Column(
              children: [
                _supportRow(
                  icon: Icons.star_outline_rounded,
                  iconBg: LarderColors.terracottaSoft,
                  iconColor: LarderColors.terracotta,
                  title: loc.t('give_rating'),
                  subtitle: loc.t('give_rating_sub'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(loc.t('give_rating_sub')),
                      backgroundColor: LarderColors.sageDark,
                    ),
                  ),
                ),
                const Divider(),
                _supportRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  iconBg: LarderColors.sageSoft,
                  iconColor: LarderColors.sageDark,
                  title: loc.t('feedback'),
                  subtitle: loc.t('feedback_sub'),
                  onTap: () => _launchEmail(
                    context,
                    subject: 'Larder App Feedback',
                  ),
                ),
                const Divider(),
                _supportRow(
                  icon: Icons.mail_outline_rounded,
                  iconBg: const Color(0xFFE5F0F5),
                  iconColor: const Color(0xFF1F6B8C),
                  title: loc.t('contact_us'),
                  subtitle: 'hello@sakiwebdevelopment.in',
                  onTap: () => _launchEmail(context),
                ),
                const Divider(),
                _supportRow(
                  icon: Icons.shield_outlined,
                  iconBg: LarderColors.surfaceWarm,
                  iconColor: LarderColors.textSecondary,
                  title: loc.t('privacy_policy'),
                  subtitle: loc.t('privacy_policy_sub'),
                  onTap: () => _showPrivacyDialog(context, loc),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final footerSection = LarderFadeSlide(
      delayMs: 200,
      child: Column(
        children: [
          const Divider(),
          const SizedBox(height: 18),
          Center(
            child: Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      loc.t('built_with'),
                      style: LarderTheme.sans(
                        size: 13,
                        color: LarderColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.favorite_rounded,
                      size: 14,
                      color: LarderColors.terracotta,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  loc.t('by'),
                  style: LarderTheme.sans(
                    size: 12,
                    color: LarderColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'saki web development',
                  style: LarderTheme.sans(
                    size: 14.5,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'India',
                  style: LarderTheme.sans(
                    size: 12.5,
                    color: LarderColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'v2.4.0',
                  style: LarderTheme.mono(
                    size: 11.5,
                    color: LarderColors.textMuted,
                  ),
                ),
              ],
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
              Row(
                children: [
                  LarderCircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      loc.t('settings'),
                      textAlign: TextAlign.center,
                      style: LarderTheme.serif(
                        size: Responsive.scaleFont(context, 21, tabletSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 20, bottom: 28),
                  child: twoCol
                      ? Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      promoBanner,
                                      const SizedBox(height: 22),
                                      languageSection,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 5,
                                  child: supportSection,
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            footerSection,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            promoBanner,
                            const SizedBox(height: 24),
                            languageSection,
                            const SizedBox(height: 24),
                            supportSection,
                            const SizedBox(height: 28),
                            footerSection,
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _supportRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: LarderTheme.sans(size: 14, weight: FontWeight.w600),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LarderTheme.sans(
                      size: 12,
                      color: LarderColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: LarderColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
