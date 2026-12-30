import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExistingSession();
    });
  }

  Future<void> _checkExistingSession() async {
    final provider = context.read<AppProvider>();
    if (!provider.isInitialized) {
      await provider.initialize();
    }
    if (!mounted) return;
    if (provider.profile.onboardingCompleted) {
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 18),
              LarderFadeSlide(
                delayMs: 80,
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
                delayMs: 160,
                child: const LarderLogoMark(size: 80),
              ),
              const SizedBox(height: 24),
              LarderFadeSlide(
                delayMs: 240,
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
                delayMs: 320,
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
                delayMs: 380,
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
                        widthFactor: 0.25 + (_progressController.value * 0.45),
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
              LarderFadeSlide(
                delayMs: 440,
                child: LarderPrimaryButton(
                  label: loc.t('open_kitchen'),
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: provider.isInitialized
                      ? () {
                          if (provider.profile.onboardingCompleted) {
                            Navigator.of(context).pushReplacementNamed('/home');
                          } else {
                            Navigator.of(context).pushReplacementNamed('/intro');
                          }
                        }
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              LarderFadeSlide(
                delayMs: 500,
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
