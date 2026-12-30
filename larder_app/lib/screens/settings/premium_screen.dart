import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  bool _yearlySelected = true;

  Future<void> _activateDemo() async {
    final loc = AppLocalizations.of(context);
    await context.read<AppProvider>().activatePremiumDemo();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(loc.t('demo_activated')),
        backgroundColor: LarderColors.sageDark,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final twoCol = Responsive.isTwoColumn(context);
    final perks = [
      loc.t('perk_1'),
      loc.t('perk_2'),
      loc.t('perk_3'),
      loc.t('perk_4'),
    ];

    final heroBlock = Column(
      crossAxisAlignment: twoCol ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        LarderFadeSlide(
          delayMs: 30,
          child: LarderPulse(
            minScale: 0.96,
            maxScale: 1.05,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: LarderColors.terracotta,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: LarderColors.terracotta.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        LarderFadeSlide(
          delayMs: 80,
          child: Text(
            loc.t('cook_without_limits'),
            textAlign: twoCol ? TextAlign.start : TextAlign.center,
            style: LarderTheme.serif(
              size: Responsive.scaleFont(context, 30, tabletSize: 36),
            ),
          ),
        ),
        const SizedBox(height: 10),
        LarderFadeSlide(
          delayMs: 120,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: twoCol ? 420 : 340),
            child: Text(
              loc.t('premium_hero_desc'),
              textAlign: twoCol ? TextAlign.start : TextAlign.center,
              style: LarderTheme.sans(
                size: Responsive.scaleFont(context, 13.5, tabletSize: 15),
                color: LarderColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );

    final perksCard = LarderFadeSlide(
      delayMs: 200,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: LarderColors.surfaceWarm,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LarderColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.t('included_larder_plus'),
              style: LarderTheme.sans(
                size: 14,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...perks.map((perk) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 17,
                        color: LarderColors.sageDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        perk,
                        style: LarderTheme.sans(
                          size: 13,
                          color: LarderColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );

    final plansAndCta = Column(
      children: [
        LarderFadeSlide(
          delayMs: 140,
          child: _planCard(
            selected: _yearlySelected,
            title: loc.t('yearly_plan'),
            badge: loc.t('save_33'),
            subtitle: loc.t('yearly_sub'),
            price: '\$39.99',
            onTap: () => setState(() => _yearlySelected = true),
          ),
        ),
        const SizedBox(height: 12),
        LarderFadeSlide(
          delayMs: 175,
          child: _planCard(
            selected: !_yearlySelected,
            title: loc.t('monthly_plan'),
            subtitle: loc.t('monthly_sub'),
            price: '\$4.99',
            onTap: () => setState(() => _yearlySelected = false),
          ),
        ),
        if (twoCol) ...[
          const SizedBox(height: 22),
          _ctaBlock(loc),
        ],
      ],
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
                      loc.t('larder_plus_premium'),
                      textAlign: TextAlign.center,
                      style: LarderTheme.serif(
                        size: Responsive.scaleFont(context, 20, tabletSize: 23),
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 22, bottom: 20),
                  child: twoCol
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  heroBlock,
                                  const SizedBox(height: 24),
                                  perksCard,
                                ],
                              ),
                            ),
                            const SizedBox(width: 28),
                            Expanded(
                              flex: 5,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: plansAndCta,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            heroBlock,
                            const SizedBox(height: 24),
                            plansAndCta,
                            const SizedBox(height: 18),
                            perksCard,
                          ],
                        ),
                ),
              ),
              if (!twoCol)
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 12),
                  child: _ctaBlock(loc),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ctaBlock(AppLocalizations loc) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: LarderPrimaryButton(
            key: ValueKey(_yearlySelected),
            label: _yearlySelected
                ? loc.t('start_trial_yearly')
                : loc.t('start_trial_monthly'),
            onPressed: _activateDemo,
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _activateDemo,
          child: Text(
            loc.t('restore_purchase'),
            style: LarderTheme.sans(
              size: 12.5,
              weight: FontWeight.w600,
              color: LarderColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _planCard({
    required bool selected,
    required String title,
    String? badge,
    required String subtitle,
    required String price,
    required VoidCallback onTap,
  }) {
    return LarderPressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? LarderColors.surface : LarderColors.surfaceWarm,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? LarderColors.terracotta : LarderColors.border,
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: LarderColors.terracotta.withValues(alpha: 0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: LarderTheme.sans(
                          size: 15.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: LarderColors.sage,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badge,
                            style: LarderTheme.sans(
                              size: 11,
                              weight: FontWeight.w700,
                              color: LarderColors.sageDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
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
            const SizedBox(width: 10),
            Text(
              price,
              style: LarderTheme.mono(
                size: 16,
                weight: FontWeight.w700,
                color: selected ? LarderColors.terracotta : LarderColors.textPrimary,
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? LarderColors.terracotta : Colors.transparent,
                border: Border.all(
                  color: selected ? LarderColors.terracotta : LarderColors.textPrimary,
                  width: 1.6,
                ),
              ),
              child: AnimatedScale(
                scale: selected ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: const Icon(
                  Icons.check_rounded,
                  size: 14,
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
