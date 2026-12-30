import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/larder_widgets.dart';

class _IntroSlideData {
  final String assetPath;
  final IconData badgeIcon;
  final String badgeKey;
  final String titleKey;
  final String descKey;
  final String ctaKey;

  const _IntroSlideData({
    required this.assetPath,
    required this.badgeIcon,
    required this.badgeKey,
    required this.titleKey,
    required this.descKey,
    required this.ctaKey,
  });
}

class IntroFlowScreen extends StatefulWidget {
  const IntroFlowScreen({super.key});

  @override
  State<IntroFlowScreen> createState() => _IntroFlowScreenState();
}

class _IntroFlowScreenState extends State<IntroFlowScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_IntroSlideData> _slides = [
    _IntroSlideData(
      assetPath: 'assets/images/intro_pantry.png',
      badgeIcon: Icons.kitchen_outlined,
      badgeKey: 'intro_1_badge',
      titleKey: 'intro_1_title',
      descKey: 'intro_1_desc',
      ctaKey: 'next',
    ),
    _IntroSlideData(
      assetPath: 'assets/images/intro_guided.png',
      badgeIcon: Icons.timer_outlined,
      badgeKey: 'intro_2_badge',
      titleKey: 'intro_2_title',
      descKey: 'intro_2_desc',
      ctaKey: 'next',
    ),
    _IntroSlideData(
      assetPath: 'assets/images/intro_planner.png',
      badgeIcon: Icons.menu_book_outlined,
      badgeKey: 'intro_3_badge',
      titleKey: 'intro_3_title',
      descKey: 'intro_3_desc',
      ctaKey: 'setup_profile',
    ),
  ];

  void _goNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pushNamed('/create-profile');
    }
  }

  void _goBack() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final currentSlide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _currentPage == 0
                        ? Text(
                            loc.t('app_name'),
                            key: const ValueKey('brand'),
                            style: LarderTheme.serif(
                              size: 20,
                              color: LarderColors.terracotta,
                            ),
                          )
                        : LarderCircleButton(
                            key: const ValueKey('back'),
                            icon: Icons.arrow_back_rounded,
                            onTap: _goBack,
                          ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/create-profile'),
                    child: Text(
                      loc.t('skip_intro'),
                      style: LarderTheme.sans(
                        size: 13,
                        weight: FontWeight.w600,
                        color: LarderColors.terracotta,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final imageHeight =
                            (constraints.maxHeight * 0.44).clamp(180.0, 310.0);
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 22),
                              Container(
                                width: double.infinity,
                                height: imageHeight,
                                decoration: BoxDecoration(
                                  color: LarderColors.surfaceWarm,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: LarderColors.border),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(23),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        slide.assetPath,
                                        fit: BoxFit.cover,
                                      ),
                                      // Subtle decorative watermark until user swaps custom artwork
                                      Center(
                                        child: Icon(
                                          slide.badgeIcon,
                                          size: 54,
                                          color: LarderColors.terracotta
                                              .withValues(alpha: 0.22),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: LarderColors.sage,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      slide.badgeIcon,
                                      size: 14,
                                      color: LarderColors.sageDark,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      loc.t(slide.badgeKey),
                                      style: LarderTheme.sans(
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: LarderColors.sageDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                loc.t(slide.titleKey),
                                style: LarderTheme.serif(
                                  size: Responsive.isCompactPhone(context) ? 26 : 30,
                                  weight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                loc.t(slide.descKey),
                                style: LarderTheme.sans(
                                  size: 14,
                                  color: LarderColors.textSecondary,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LarderPageDots(total: 4, currentIndex: _currentPage),
                  Text(
                    '0${_currentPage + 1} / 04',
                    style: LarderTheme.mono(
                      size: 12,
                      color: LarderColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LarderPrimaryButton(
                label: loc.t(currentSlide.ctaKey),
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: _goNext,
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}
