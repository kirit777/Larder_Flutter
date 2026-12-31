import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../services/meal_reminder_service.dart';
import '../../widgets/larder_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  Timer? _autoNavTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareAndRoute();
    });
  }

  Future<void> _prepareAndRoute() async {
    final provider = context.read<AppProvider>();
    await provider.initialize();
    if (!mounted) return;

    if (provider.profile.onboardingCompleted) {
      _autoNavTimer = Timer(const Duration(milliseconds: 1150), () {
        if (!mounted || _hasNavigated) return;
        _hasNavigated = true;
        final pendingReminder = MealReminderService.instance.consumePendingPayload();
        Navigator.of(context).pushReplacementNamed('/home');
        if (pendingReminder != null) {
          Navigator.of(context).pushNamed('/meal-reminder', arguments: pendingReminder);
        }
      });
    }
  }

  @override
  void dispose() {
    _autoNavTimer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final showFirstRunCta =
        provider.isInitialized && !provider.profile.onboardingCompleted;

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 18),
              LarderFadeSlide(
                delayMs: 60,
                child: Text(
                  loc.t('tagline_caps'),
                  textAlign: TextAlign.center,
                  style: LarderTheme.sans(
                    size: 11,
                    weight: FontWeight.w600,
                    color: LarderColors.textMuted,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              const Spacer(),
              LarderFadeSlide(
                delayMs: 120,
                child: const LarderLogoMark(size: 80),
              ),
              const SizedBox(height: 24),
              LarderFadeSlide(
                delayMs: 180,
                child: Text(
                  loc.t('app_name'),
                  style: LarderTheme.serif(
                    size: 34,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              LarderFadeSlide(
                delayMs: 240,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: Text(
                    loc.t('splash_subtitle'),
                    textAlign: TextAlign.center,
                    style: LarderTheme.sans(
                      size: 14,
                      color: LarderColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              LarderFadeSlide(
                delayMs: 280,
                child: AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, _) {
                    return Container(
                      width: 116,
                      height: 4,
                      decoration: BoxDecoration(
                        color: LarderColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: 0.15 + (_progressController.value * 0.85),
                        child: Container(
                          decoration: BoxDecoration(
                            color: LarderColors.sageDark,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Spacer(),
              if (showFirstRunCta) ...[
                LarderFadeSlide(
                  delayMs: 320,
                  child: LarderPrimaryButton(
                    label: loc.t('open_kitchen'),
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      if (_hasNavigated) return;
                      _hasNavigated = true;
                      Navigator.of(context).pushReplacementNamed('/intro');
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],
              LarderFadeSlide(
                delayMs: 360,
                child: Text(
                  loc.t('splash_footer'),
                  textAlign: TextAlign.center,
                  style: LarderTheme.sans(
                    size: 12,
                    color: LarderColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}
