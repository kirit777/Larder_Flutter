import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class GuidedCookingScreen extends StatefulWidget {
  final Recipe recipe;

  const GuidedCookingScreen({
    super.key,
    required this.recipe,
  });

  @override
  State<GuidedCookingScreen> createState() => _GuidedCookingScreenState();
}

class _GuidedCookingScreenState extends State<GuidedCookingScreen> {
  final FlutterTts _tts = FlutterTts();
  int _currentStepIndex = 0;
  bool _handsFree = true;
  bool _isForward = true;

  Timer? _timer;
  int _remainingSeconds = 0;
  bool _isTimerRunning = false;

  List<RecipeStep> get _steps => widget.recipe.steps.isNotEmpty
      ? widget.recipe.steps
      : const [
          RecipeStep(
            stepNumber: 1,
            title: 'Prepare and cook',
            instruction:
                'Gather your ingredients, follow the preparation steps gently, and serve warm.',
            durationSeconds: 300,
          ),
        ];

  RecipeStep get _currentStep => _steps[_currentStepIndex];

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppProvider>().profile;
    _handsFree = profile.handsFreeVoice;
    _remainingSeconds = _currentStep.durationSeconds > 0
        ? _currentStep.durationSeconds
        : 180;

    if (profile.keepScreenAwake) {
      WakelockPlus.enable().catchError((_) {});
    }

    _initTts();
  }

  Future<void> _initTts() async {
    try {
      final langCode = context.read<AppProvider>().locale.languageCode;
      await _tts.setLanguage(_ttsLocaleFor(langCode));
      await _tts.setSpeechRate(0.48);
      if (_handsFree && mounted) {
        _speakCurrentStep();
      }
    } catch (_) {}
  }

  String _ttsLocaleFor(String code) {
    switch (code) {
      case 'zh':
        return 'zh-CN';
      case 'hi':
        return 'hi-IN';
      case 'es':
        return 'es-ES';
      case 'ar':
        return 'ar-SA';
      case 'fr':
        return 'fr-FR';
      case 'bn':
        return 'bn-IN';
      case 'pt':
        return 'pt-BR';
      case 'ru':
        return 'ru-RU';
      case 'ur':
        return 'ur-PK';
      case 'id':
        return 'id-ID';
      case 'de':
        return 'de-DE';
      case 'ja':
        return 'ja-JP';
      case 'gu':
        return 'gu-IN';
      default:
        return 'en-US';
    }
  }

  Future<void> _speakCurrentStep() async {
    if (!_handsFree) return;
    try {
      await _tts.stop();
      await _tts.speak('${_currentStep.title}. ${_currentStep.instruction}');
    } catch (_) {}
  }

  void _toggleHandsFree() async {
    setState(() => _handsFree = !_handsFree);
    if (_handsFree) {
      await _speakCurrentStep();
    } else {
      try {
        await _tts.stop();
      } catch (_) {}
    }
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      setState(() => _isTimerRunning = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _currentStep.durationSeconds > 0
          ? _currentStep.durationSeconds
          : 180;
    }

    setState(() => _isTimerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTimerRunning = false;
        });
        if (_handsFree) {
          _tts.speak('Timer finished for ${_currentStep.title}').catchError((_) {});
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_currentStep.title} — Timer done!'),
            backgroundColor: LarderColors.sageDark,
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isTimerRunning = false;
      _remainingSeconds = _currentStep.durationSeconds > 0
          ? _currentStep.durationSeconds
          : 180;
    });
  }

  void _goToStep(int index) {
    if (index < 0 || index >= _steps.length) return;
    _timer?.cancel();
    setState(() {
      _isForward = index >= _currentStepIndex;
      _currentStepIndex = index;
      _isTimerRunning = false;
      _remainingSeconds = _steps[index].durationSeconds > 0
          ? _steps[index].durationSeconds
          : 180;
    });
    if (_handsFree) {
      _speakCurrentStep();
    }
  }

  String _formatClock(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tts.stop().catchError((_) {});
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isLastStep = _currentStepIndex == _steps.length - 1;
    final step = _currentStep;
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: isTablet ? 740 : double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Top bar: Close | STEP X OF Y | Hands-Free pill
              Row(
                children: [
                  LarderCircleButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          loc.t('step_of', {
                            'current': '${_currentStepIndex + 1}',
                            'total': '${_steps.length}',
                          }),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: LarderTheme.mono(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: LarderColors.textMuted,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 146),
                    child: LarderPressScale(
                      onTap: _toggleHandsFree,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _handsFree
                              ? LarderColors.sage
                              : LarderColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _handsFree
                                ? LarderColors.sage
                                : LarderColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _handsFree
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              size: 14,
                              color: _handsFree
                                  ? LarderColors.sageDark
                                  : LarderColors.textMuted,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  loc.t('hands_free'),
                                  maxLines: 1,
                                  style: LarderTheme.sans(
                                    size: 11.5,
                                    weight: FontWeight.w700,
                                    color: _handsFree
                                        ? LarderColors.sageDark
                                        : LarderColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Segmented progress bar
              Row(
                children: List.generate(_steps.length, (index) {
                  final filled = index <= _currentStepIndex;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      height: 4,
                      margin: EdgeInsetsDirectional.only(
                        end: index == _steps.length - 1 ? 0 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: filled
                            ? LarderColors.terracotta
                            : LarderColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // Animated step content
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    final beginOffset = Offset(_isForward ? 0.08 : -0.08, 0);
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: beginOffset,
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_currentStepIndex),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.recipe.title,
                          style: LarderTheme.sans(
                            size: 13,
                            weight: FontWeight.w600,
                            color: LarderColors.terracotta,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          step.title,
                          style: LarderTheme.serif(
                            size: isTablet ? 34 : 30,
                            weight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          step.instruction,
                          style: LarderTheme.sans(
                            size: isTablet ? 17 : 15.5,
                            color: LarderColors.textSecondary,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 26),

                        // Step Timer Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: LarderColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: LarderColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loc.t('step_timer'),
                                      style: LarderTheme.sans(
                                        size: 12,
                                        weight: FontWeight.w500,
                                        color: LarderColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Text(
                                        _formatClock(_remainingSeconds),
                                        style: LarderTheme.mono(
                                          size: 30,
                                          weight: FontWeight.w700,
                                          color: LarderColors.terracotta,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              LarderPressScale(
                                onTap: _toggleTimer,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isTimerRunning
                                        ? LarderColors.sageDark
                                        : LarderColors.terracotta,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isTimerRunning
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 88),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _isTimerRunning
                                                ? loc.t('pause')
                                                : loc.t('start'),
                                            maxLines: 1,
                                            style: LarderTheme.sans(
                                              size: 13.5,
                                              weight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              LarderCircleButton(
                                icon: Icons.refresh_rounded,
                                size: 42,
                                onTap: _resetTimer,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // In This Step Card
                        if (step.ingredientsUsed.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: LarderColors.surfaceWarm,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: LarderColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loc.t('in_this_step'),
                                  style: LarderTheme.sans(
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                    color: LarderColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: step.ingredientsUsed.map((ing) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: LarderColors.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: LarderColors.border,
                                        ),
                                      ),
                                      child: Text(
                                        ing,
                                        style: LarderTheme.sans(
                                          size: 13,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Step Controls: Previous (sage) | Next Step (terracotta)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 18),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 54, maxWidth: 146),
                      child: LarderPressScale(
                        onTap: _currentStepIndex > 0
                            ? () => _goToStep(_currentStepIndex - 1)
                            : null,
                        child: AnimatedOpacity(
                          opacity: _currentStepIndex > 0 ? 1.0 : 0.45,
                          duration: const Duration(milliseconds: 180),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 54),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: LarderColors.sage,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 17,
                                  color: LarderColors.sageDark,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      loc.t('previous'),
                                      maxLines: 1,
                                      style: LarderTheme.sans(
                                        size: 14,
                                        weight: FontWeight.w700,
                                        color: LarderColors.sageDark,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LarderPrimaryButton(
                        label: isLastStep
                            ? loc.t('finish_cooking')
                            : loc.t('next_step'),
                        trailingIcon: isLastStep
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        onPressed: () {
                          if (isLastStep) {
                            Navigator.of(context).pop();
                          } else {
                            _goToStep(_currentStepIndex + 1);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
