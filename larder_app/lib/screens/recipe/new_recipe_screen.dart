import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class NewRecipeScreen extends StatefulWidget {
  const NewRecipeScreen({super.key});

  @override
  State<NewRecipeScreen> createState() => _NewRecipeScreenState();
}

class _NewRecipeScreenState extends State<NewRecipeScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _timeController = TextEditingController(text: '30 min');
  final TextEditingController _servingsController = TextEditingController(text: '4');

  final List<TextEditingController> _ingredientControllers = [
    TextEditingController(),
    TextEditingController(),
  ];
  final List<TextEditingController> _stepControllers = [
    TextEditingController(),
  ];

  String? _photoPath;
  bool _shareToCookbook = true;
  bool _isSaving = false;

  Future<void> _pickDishPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _photoPath = picked.path);
    }
  }

  void _addIngredientRow() {
    setState(() => _ingredientControllers.add(TextEditingController()));
  }

  void _removeIngredientRow(int index) {
    if (_ingredientControllers.length <= 1) return;
    setState(() {
      _ingredientControllers[index].dispose();
      _ingredientControllers.removeAt(index);
    });
  }

  void _addStepRow() {
    setState(() => _stepControllers.add(TextEditingController()));
  }

  void _removeStepRow(int index) {
    if (_stepControllers.length <= 1) return;
    setState(() {
      _stepControllers[index].dispose();
      _stepControllers.removeAt(index);
    });
  }

  RecipeIngredient _parseIngredientLine(String raw) {
    final trimmed = raw.trim();
    final regex = RegExp(
      r'^(\d+(?:[\./]\d+)?\s*(?:cups?|tbsp|tsp|oz|g|kg|ml|l|cloves?|sprigs?|slices?|packs?|pinch(?:es)?|whole)?)\s+(.+)$',
      caseSensitive: false,
    );
    final match = regex.firstMatch(trimmed);
    if (match != null) {
      return RecipeIngredient(
        measure: match.group(1)!.trim(),
        name: match.group(2)!.trim(),
      );
    }
    return RecipeIngredient(name: trimmed, measure: '');
  }

  Future<void> _publishRecipe() async {
    final loc = AppLocalizations.of(context);
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.t('recipe_title')),
          backgroundColor: LarderColors.terracotta,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final provider = context.read<AppProvider>();
      final timeMatch = RegExp(r'(\d+)').firstMatch(_timeController.text);
      final prepMinutes = int.tryParse(timeMatch?.group(1) ?? '30') ?? 30;
      final servings = int.tryParse(_servingsController.text.trim()) ?? 4;

      final ingredients = _ingredientControllers
          .map((c) => c.text.trim())
          .where((s) => s.isNotEmpty)
          .map(_parseIngredientLine)
          .toList();

      final stepTexts = _stepControllers
          .map((c) => c.text.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final steps = <RecipeStep>[];
      for (int i = 0; i < stepTexts.length; i++) {
        final txt = stepTexts[i];
        steps.add(RecipeStep(
          stepNumber: i + 1,
          title: 'Step ${i + 1}',
          instruction: txt,
          durationSeconds: 180,
          ingredientsUsed: i == 0
              ? ingredients.take(2).map((e) => '${e.measure} ${e.name}'.trim()).toList()
              : const [],
        ));
      }

      String? cookbookId;
      if (_shareToCookbook && provider.cookbooks.isNotEmpty) {
        final sharedBook = provider.cookbooks.firstWhere(
          (c) => !c.isPrivate,
          orElse: () => provider.cookbooks.first,
        );
        cookbookId = sharedBook.id;
      }

      await provider.createUserRecipe(
        title: title,
        prepMinutes: prepMinutes,
        servings: servings.clamp(1, 24),
        ingredients: ingredients.isEmpty
            ? const [RecipeIngredient(name: 'Fresh seasonal ingredients', measure: '1 batch')]
            : ingredients,
        steps: steps,
        localImagePath: _photoPath,
        shareCookbookId: cookbookId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.t('saved_on_device')),
          backgroundColor: LarderColors.sageDark,
        ),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    _servingsController.dispose();
    for (final c in _ingredientControllers) {
      c.dispose();
    }
    for (final c in _stepControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final twoCol = Responsive.isTwoColumn(context);
    final targetCookbook = provider.cookbooks.isNotEmpty
        ? provider.cookbooks.firstWhere(
            (c) => !c.isPrivate,
            orElse: () => provider.cookbooks.first,
          )
        : null;

    final hasPhoto = !kIsWeb &&
        _photoPath != null &&
        _photoPath!.isNotEmpty &&
        File(_photoPath!).existsSync();

    final photoAndMetaSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dashed Dish Photo Picker
        LarderFadeSlide(
          delayMs: 30,
          child: LarderPressScale(
            onTap: _pickDishPhoto,
            child: CustomPaint(
              painter: const _DashedRoundedRectPainter(
                color: LarderColors.border,
                radius: 22,
              ),
              child: Container(
                width: double.infinity,
                height: twoCol ? 220 : 164,
                decoration: BoxDecoration(
                  color: LarderColors.surfaceWarm.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(22),
                ),
                clipBehavior: Clip.antiAlias,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: hasPhoto
                      ? Stack(
                          key: ValueKey(_photoPath),
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(_photoPath!),
                              fit: BoxFit.cover,
                            ),
                            PositionedDirectional(
                              top: 10,
                              end: 10,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          key: const ValueKey('empty_photo'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_a_photo_outlined,
                              size: 30,
                              color: LarderColors.terracotta,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              loc.t('add_dish_photo'),
                              style: LarderTheme.sans(
                                size: 15,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              loc.t('tap_upload_photo'),
                              style: LarderTheme.sans(
                                size: 12,
                                color: LarderColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        LarderFadeSlide(
          delayMs: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(loc.t('recipe_title')),
              const SizedBox(height: 7),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'Crispy Rosemary Polenta Fries',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(loc.t('prep_cook_time')),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _timeController,
                          decoration: const InputDecoration(hintText: '30 min'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(loc.t('servings')),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _servingsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: '4'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (targetCookbook != null) ...[
          const SizedBox(height: 18),
          LarderFadeSlide(
            delayMs: 130,
            child: LarderPressScale(
              onTap: () => setState(() => _shareToCookbook = !_shareToCookbook),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: LarderColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: LarderColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.t('share_to_cookbook', {
                              'name': targetCookbook.title,
                            }),
                            style: LarderTheme.sans(
                              size: 14,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            loc.t('visible_friends', {
                              'count':
                                  '${targetCookbook.sharedFriendsCount > 0 ? targetCookbook.sharedFriendsCount : 4}',
                            }),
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
                        color: _shareToCookbook
                            ? LarderColors.sageDark
                            : Colors.transparent,
                        border: Border.all(
                          color: _shareToCookbook
                              ? LarderColors.sageDark
                              : LarderColors.textMuted,
                          width: 1.6,
                        ),
                      ),
                      child: AnimatedScale(
                        scale: _shareToCookbook ? 1.0 : 0.0,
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
            ),
          ),
        ],
      ],
    );

    final ingredientsAndStepsSection = LarderFadeSlide(
      delayMs: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _label(loc.t('ingredients'))),
              const SizedBox(width: 8),
              LarderPressScale(
                onTap: _addIngredientRow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    loc.t('add_row'),
                    style: LarderTheme.sans(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: LarderColors.terracotta,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Column(
              children: List.generate(_ingredientControllers.length, (i) {
                final hints = [
                  '1 cup coarse cornmeal',
                  '2 sprigs fresh rosemary, minced',
                ];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ingredientControllers[i],
                          decoration: InputDecoration(
                            hintText: i < hints.length
                                ? hints[i]
                                : 'Ingredient & quantity',
                          ),
                        ),
                      ),
                      if (_ingredientControllers.length > 1) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                            size: 20,
                            color: LarderColors.textMuted,
                          ),
                          onPressed: () => _removeIngredientRow(i),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _label(loc.t('steps_label'))),
              const SizedBox(width: 8),
              LarderPressScale(
                onTap: _addStepRow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    loc.t('add_step'),
                    style: LarderTheme.sans(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: LarderColors.terracotta,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Column(
              children: List.generate(_stepControllers.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _stepControllers[i],
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: 'Step ${i + 1} instructions...',
                          ),
                        ),
                      ),
                      if (_stepControllers.length > 1) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                            size: 20,
                            color: LarderColors.textMuted,
                          ),
                          onPressed: () => _removeStepRow(i),
                        ),
                      ],
                    ],
                  ),
                );
              }),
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
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      loc.t('new_recipe'),
                      textAlign: TextAlign.center,
                      style: LarderTheme.serif(
                        size: Responsive.scaleFont(context, 21, tabletSize: 24),
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 40, maxWidth: 88),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          loc.t('draft'),
                          maxLines: 1,
                          style: LarderTheme.sans(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: LarderColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 18, bottom: 24),
                  child: twoCol
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: photoAndMetaSection),
                            const SizedBox(width: 26),
                            Expanded(flex: 5, child: ingredientsAndStepsSection),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            photoAndMetaSection,
                            const SizedBox(height: 20),
                            ingredientsAndStepsSection,
                          ],
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: twoCol ? 420 : double.infinity,
                  ),
                  child: LarderPrimaryButton(
                    label: loc.t('publish_recipe'),
                    leadingIcon: Icons.upload_rounded,
                    onPressed: _isSaving ? null : _publishRecipe,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: LarderTheme.sans(
        size: 12.5,
        weight: FontWeight.w600,
        color: LarderColors.textSecondary,
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedRectPainter({
    required this.color,
    this.radius = 20,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 5.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
